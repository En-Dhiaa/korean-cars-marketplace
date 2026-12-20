import { createClient } from "jsr:@supabase/supabase-js@2";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, DELETE, OPTIONS",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(
        JSON.stringify({ success: false, errorCode: "UNAUTHORIZED", message: "Missing Authorization header." }),
        { status: 401, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } },
      );
    }

    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: userData, error: userErr } = await userClient.auth.getUser();
    if (userErr || !userData?.user) {
      return new Response(
        JSON.stringify({ success: false, errorCode: "UNAUTHORIZED", message: "Invalid or expired session." }),
        { status: 401, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } },
      );
    }

    const uid = userData.user.id;
    const adminDb = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // Clean up user's uploaded chat attachments in Storage before deleting auth.users (cascade cleans DB rows)
    const { data: files } = await adminDb.storage.from("chat-attachments").list(uid);
    if (files && files.length > 0) {
      const paths = files.map((f) => `${uid}/${f.name}`);
      await adminDb.storage.from("chat-attachments").remove(paths);
    }

    await adminDb.from("audit_logs").insert({
      user_id: null,
      action: "SelfDeleteAccount",
      entity_type: "auth.users",
      entity_id: uid,
      details: "User permanently deleted their account and personal data.",
    });

    const { error: delErr } = await adminDb.auth.admin.deleteUser(uid);
    if (delErr) {
      return new Response(
        JSON.stringify({ success: false, errorCode: "DELETE_FAILED", message: delErr.message }),
        { status: 500, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } },
      );
    }

    return new Response(
      JSON.stringify({ success: true, data: { deletedUserId: uid } }),
      { status: 200, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({
        success: false,
        errorCode: "INTERNAL_ERROR",
        message: err instanceof Error ? err.message : "Failed to delete account",
      }),
      { status: 500, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } },
    );
  }
});
