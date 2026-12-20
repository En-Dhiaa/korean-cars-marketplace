import { createClient, SupabaseClient } from "jsr:@supabase/supabase-js@2";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const GOOGLE_TOKEN_URI = "https://oauth2.googleapis.com/token";
const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";

let cachedAccessToken: string | null = null;
let tokenExpiresAtMs = 0;

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const adminDb = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const authHeader = req.headers.get("Authorization") ?? "";
    const bearer = authHeader.replace(/^Bearer\s+/i, "").trim();

    let isServiceRoleCaller = bearer === serviceRoleKey;
    let callerId: string | null = null;
    let callerRole = "customer";

    if (!isServiceRoleCaller && authHeader) {
      const userClient = createClient(supabaseUrl, supabaseAnonKey, {
        global: { headers: { Authorization: authHeader } },
        auth: { persistSession: false, autoRefreshToken: false },
      });
      const { data } = await userClient.auth.getUser();
      if (data?.user) {
        callerId = data.user.id;
        const { data: roleRow } = await adminDb
          .from("user_roles")
          .select("role")
          .eq("user_id", callerId)
          .maybeSingle();
        callerRole = roleRow?.role ?? "customer";
      }
    }

    if (!isServiceRoleCaller && callerRole !== "admin" && callerRole !== "staff") {
      return jsonResponse({ success: false, errorCode: "FORBIDDEN", message: "Staff or Admin authorization required." }, 403);
    }

    const body = (await req.json()) as Record<string, unknown>;
    const action = String(body.action ?? "notify-user");

    if (action === "notify-user") {
      const res = await notifySingleUser(adminDb, {
        userId: String(body.userId ?? ""),
        category: String(body.category ?? "Orders"),
        titleAr: String(body.titleAr ?? ""),
        titleEn: String(body.titleEn ?? body.titleAr ?? ""),
        bodyAr: String(body.bodyAr ?? ""),
        bodyEn: String(body.bodyEn ?? body.bodyAr ?? ""),
        targetType: body.targetType ? String(body.targetType) : null,
        targetId: body.targetId ? String(body.targetId) : null,
      });
      return jsonResponse({ success: true, data: res }, 200);
    }

    if (action === "broadcast-promotion") {
      if (callerRole !== "admin" && !isServiceRoleCaller) {
        return jsonResponse({ success: false, errorCode: "FORBIDDEN", message: "Only Admin can broadcast promotions." }, 403);
      }
      const titleAr = String(body.titleAr ?? "").trim();
      const titleEn = String(body.titleEn ?? titleAr).trim();
      const bodyAr = String(body.bodyAr ?? "").trim();
      const bodyEn = String(body.bodyEn ?? bodyAr).trim();
      const targetType = body.targetType ? String(body.targetType) : "promo";
      const targetId = body.targetId ? String(body.targetId) : null;

      // Strictly dispatch ONLY to users who explicitly opted in to promotions
      const { data: optedIn } = await adminDb
        .from("notification_preferences")
        .select("user_id")
        .eq("promotions", true);

      let deliveredCount = 0;
      for (const row of optedIn ?? []) {
        const r = await notifySingleUser(adminDb, {
          userId: String(row.user_id),
          category: "Promotions",
          titleAr,
          titleEn,
          bodyAr,
          bodyEn,
          targetType,
          targetId,
        });
        if (r.fcmDelivered) deliveredCount++;
      }

      await adminDb.from("audit_logs").insert({
        user_id: callerId,
        action: "PromotionBroadcast",
        entity_type: "user_notifications",
        details: `Broadcast to ${(optedIn ?? []).length} opted-in users (${deliveredCount} FCM delivered): ${titleAr}`,
      });

      return jsonResponse({
        success: true,
        data: { optedInRecipients: (optedIn ?? []).length, fcmDeliveredCount: deliveredCount },
      }, 200);
    }

    return jsonResponse({ success: false, errorCode: "UNKNOWN_ACTION", message: `Unsupported action: ${action}` }, 400);
  } catch (err) {
    return jsonResponse({
      success: false,
      errorCode: "INTERNAL_ERROR",
      message: err instanceof Error ? err.message : "Unexpected error",
    }, 500);
  }
});

async function notifySingleUser(
  db: SupabaseClient,
  input: {
    userId: string;
    category: string;
    titleAr: string;
    titleEn: string;
    bodyAr: string;
    bodyEn: string;
    targetType: string | null;
    targetId: string | null;
  },
): Promise<{ notificationId: string | null; fcmDelivered: boolean; reason?: string }> {
  const { data: profile } = await db
    .from("profiles")
    .select("id, preferred_language, is_active")
    .eq("id", input.userId)
    .maybeSingle();

  if (!profile || profile.is_active === false) {
    return { notificationId: null, fcmDelivered: false, reason: "user_inactive_or_missing" };
  }

  const { data: pref } = await db
    .from("notification_preferences")
    .select("*")
    .eq("user_id", input.userId)
    .maybeSingle();

  if (!isAllowedByPreference(input.category, pref)) {
    return { notificationId: null, fcmDelivered: false, reason: "opted_out" };
  }

  const { data: inserted } = await db
    .from("user_notifications")
    .insert({
      user_id: input.userId,
      category: input.category,
      title_ar: input.titleAr,
      title_en: input.titleEn,
      body_ar: input.bodyAr,
      body_en: input.bodyEn,
      target_type: input.targetType,
      target_id: input.targetId,
      is_read: false,
      fcm_delivered: false,
    })
    .select("id")
    .single();

  const notificationId = inserted?.id ? String(inserted.id) : null;
  const sa = loadServiceAccount();
  if (!sa || !notificationId) {
    return { notificationId, fcmDelivered: false, reason: sa ? "insert_failed" : "fcm_secret_not_configured" };
  }

  const { data: tokens } = await db
    .from("user_device_tokens")
    .select("id, token")
    .eq("user_id", input.userId);

  if (!tokens || tokens.length === 0) {
    return { notificationId, fcmDelivered: false, reason: "no_device_tokens" };
  }

  const isAr = profile.preferred_language !== "en";
  const title = isAr ? input.titleAr : input.titleEn;
  const body = isAr ? input.bodyAr : input.bodyEn;
  const channelId = getChannelId(input.category);

  let anyDelivered = false;
  for (const dt of tokens) {
    const res = await sendFcmV1(sa, {
      deviceToken: String(dt.token),
      title,
      body,
      channelId,
      category: input.category,
      notificationId,
      targetType: input.targetType ?? "",
      targetId: input.targetId ?? "",
    });
    if (res.ok) anyDelivered = true;
    if (res.unregistered) {
      await db.from("user_device_tokens").delete().eq("id", dt.id);
    }
  }

  if (anyDelivered) {
    await db.from("user_notifications").update({ fcm_delivered: true }).eq("id", notificationId);
  }

  return { notificationId, fcmDelivered: anyDelivered };
}

function isAllowedByPreference(category: string, pref: Record<string, unknown> | null): boolean {
  if (!pref) return category !== "Promotions";
  switch (category) {
    case "NewCars":
      return pref.new_cars !== false;
    case "PriceDrop":
      return pref.price_drop !== false;
    case "Favorites":
      return pref.favorites !== false;
    case "Orders":
      return pref.orders !== false;
    case "Chat":
      return pref.chat !== false;
    case "Promotions":
      return pref.promotions === true;
    default:
      return true;
  }
}

function getChannelId(category: string): string {
  if (category === "Orders") return "koryana_orders";
  if (category === "Chat") return "koryana_chat";
  if (category === "Promotions") return "koryana_promos";
  return "koryana_alerts";
}

function loadServiceAccount(): ServiceAccount | null {
  const raw = (Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "").trim();
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as ServiceAccount;
    if (parsed.project_id && parsed.client_email && parsed.private_key) return parsed;
    return null;
  } catch {
    return null;
  }
}

async function sendFcmV1(
  sa: ServiceAccount,
  msg: {
    deviceToken: string;
    title: string;
    body: string;
    channelId: string;
    category: string;
    notificationId: string;
    targetType: string;
    targetId: string;
  },
): Promise<{ ok: boolean; unregistered: boolean }> {
  const accessToken = await getFirebaseAccessToken(sa);
  if (!accessToken) return { ok: false, unregistered: false };

  const resp = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
    method: "POST",
    headers: {
      "Authorization": `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      message: {
        token: msg.deviceToken,
        notification: { title: msg.title, body: msg.body },
        data: {
          notificationId: msg.notificationId,
          category: msg.category,
          targetType: msg.targetType,
          targetId: msg.targetId,
        },
        android: {
          priority: "high",
          notification: {
            channel_id: msg.channelId,
            icon: "ic_stat_notify",
            color: "#071024",
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
        },
      },
    }),
  });

  if (resp.ok) return { ok: true, unregistered: false };
  const errText = await resp.text();
  const unregistered = /UNREGISTERED|INVALID_ARGUMENT/i.test(errText);
  return { ok: false, unregistered };
}

async function getFirebaseAccessToken(sa: ServiceAccount): Promise<string | null> {
  if (cachedAccessToken && tokenExpiresAtMs > Date.now() + 120000) {
    return cachedAccessToken;
  }

  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const claims = base64UrlEncode(
    new TextEncoder().encode(
      JSON.stringify({
        iss: sa.client_email,
        scope: FCM_SCOPE,
        aud: GOOGLE_TOKEN_URI,
        iat: now,
        exp: now + 3600,
      }),
    ),
  );
  const unsigned = `${header}.${claims}`;
  const key = await importPkcs8PrivateKey(sa.private_key);
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${base64UrlEncode(new Uint8Array(signature))}`;

  const body = new URLSearchParams({
    grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
    assertion,
  });

  const resp = await fetch(GOOGLE_TOKEN_URI, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: body.toString(),
  });
  if (!resp.ok) return null;

  const json = (await resp.json()) as { access_token?: string; expires_in?: number };
  if (!json.access_token) return null;
  cachedAccessToken = json.access_token;
  tokenExpiresAtMs = Date.now() + ((json.expires_in ?? 3500) * 1000);
  return cachedAccessToken;
}

async function importPkcs8PrivateKey(pem: string): Promise<CryptoKey> {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = Uint8Array.from(atob(clean), (c) => c.charCodeAt(0));
  return await crypto.subtle.importKey(
    "pkcs8",
    binary.buffer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

function base64UrlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}
