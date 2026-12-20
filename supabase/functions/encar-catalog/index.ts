import { createClient, SupabaseClient } from "jsr:@supabase/supabase-js@2";
import {
  buildWhatsAppInquiry,
  calculateSaudiImportCost,
  CarDetail,
  CarSearchQuery,
  CarSummary,
  EncarApiProvider,
  ICarDataProvider,
  ImportCostRules,
  translateBrandAr,
} from "./providers.ts";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

// In-flight deduplication prevents concurrent identical requests from burning the 100/day ENCAR quota
const inFlightSearches = new Map<string, Promise<unknown>>();
const inFlightDetails = new Map<string, Promise<unknown>>();

const POPULAR_BRANDS = [
  { name: "Hyundai", displayNameAr: "هيونداي", count: 0 },
  { name: "Kia", displayNameAr: "كيا", count: 0 },
  { name: "Genesis", displayNameAr: "جينيسيس", count: 0 },
  { name: "Toyota", displayNameAr: "تويوتا", count: 0 },
  { name: "Lexus", displayNameAr: "لكزس", count: 0 },
  { name: "Mercedes-Benz", displayNameAr: "مرسيدس بنز", count: 0 },
  { name: "BMW", displayNameAr: "بي إم دبليو", count: 0 },
  { name: "Audi", displayNameAr: "أودي", count: 0 },
  { name: "Land Rover", displayNameAr: "لاند روفر", count: 0 },
  { name: "Porsche", displayNameAr: "بورش", count: 0 },
  { name: "Volkswagen", displayNameAr: "فولكس واجن", count: 0 },
  { name: "KG Mobility", displayNameAr: "كي جي موبيليتي", count: 0 },
];

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const supabaseServiceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const encarApiKey = (Deno.env.get("ENCAR_API_KEY") ?? "").trim();

    const adminDb = createClient(supabaseUrl, supabaseServiceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // Resolve optional authenticated caller via Authorization JWT
    let callerId: string | null = null;
    let callerRole = "customer";
    const authHeader = req.headers.get("Authorization");
    if (authHeader && authHeader.startsWith("Bearer ")) {
      const userClient = createClient(supabaseUrl, supabaseAnonKey, {
        global: { headers: { Authorization: authHeader } },
        auth: { persistSession: false, autoRefreshToken: false },
      });
      const { data: authData } = await userClient.auth.getUser();
      if (authData?.user) {
        callerId = authData.user.id;
        const { data: roleRow } = await adminDb
          .from("user_roles")
          .select("role")
          .eq("user_id", callerId)
          .maybeSingle();
        callerRole = roleRow?.role ?? "customer";
      }
    }

    const url = new URL(req.url);
    let body: Record<string, unknown> = {};
    if (req.method === "POST") {
      try {
        body = (await req.json()) as Record<string, unknown>;
      } catch {
        body = {};
      }
    }

    const action = String(body.action ?? url.searchParams.get("action") ?? "search").toLowerCase();
    const settingsMap = await loadSettingsMap(adminDb);
    const rules = parseRules(settingsMap);

    const provider: ICarDataProvider = new EncarApiProvider(
      encarApiKey,
      settingsMap["encar_api_base_url"] || "https://api.encar-api.com/api",
      async (log) => {
        await adminDb.from("provider_quota_logs").insert(log);
      },
    );

    switch (action) {
      case "home": {
        const lang = String(body.lang ?? url.searchParams.get("lang") ?? "ar");
        const feed = await handleHomeFeed(adminDb, provider, settingsMap, rules, callerId, lang);
        return jsonResponse({ success: true, data: feed }, 200);
      }

      case "search": {
        const q = extractSearchQuery(url, body);
        const includeHidden = Boolean(q.includeHidden) && (callerRole === "admin" || callerRole === "staff");
        const res = await handleSearch(
          adminDb,
          provider,
          settingsMap,
          rules,
          { ...q, includeHidden },
          callerId,
          supabaseUrl,
          supabaseServiceRoleKey,
        );
        return jsonResponse(res, res.httpStatus ?? 200);
      }

      case "detail": {
        const id = String(body.id ?? url.searchParams.get("id") ?? "").trim();
        if (!id) {
          return jsonResponse({ success: false, errorCode: "VALIDATION_ERROR", message: "Vehicle id is required." }, 400);
        }
        const res = await handleDetail(adminDb, provider, settingsMap, rules, id, callerId);
        return jsonResponse(res, res.httpStatus ?? 200);
      }

      case "count": {
        const q = extractSearchQuery(url, body);
        const res = await handleCount(adminDb, provider, settingsMap, rules, q);
        return jsonResponse(res, res.httpStatus ?? 200);
      }

      case "calculate-import": {
        const priceKrw = body.priceKrw !== undefined ? Number(body.priceKrw) : (url.searchParams.get("priceKrw") ? Number(url.searchParams.get("priceKrw")) : null);
        const priceSar = body.priceSar !== undefined ? Number(body.priceSar) : (url.searchParams.get("priceSar") ? Number(url.searchParams.get("priceSar")) : null);
        const bodyType = String(body.bodyType ?? url.searchParams.get("bodyType") ?? "");
        const breakdown = calculateSaudiImportCost(
          Number.isFinite(priceKrw) ? priceKrw : null,
          Number.isFinite(priceSar) ? priceSar : null,
          bodyType,
          rules,
        );
        return jsonResponse({ success: true, data: breakdown }, 200);
      }

      case "diagnostics": {
        if (callerRole !== "admin" && callerRole !== "staff") {
          return jsonResponse({ success: false, errorCode: "FORBIDDEN", message: "Admin or staff authorization required." }, 403);
        }
        const diag = await handleDiagnostics(adminDb, provider, rules);
        return jsonResponse({ success: true, data: diag }, 200);
      }

      case "test-connection": {
        if (callerRole !== "admin" && callerRole !== "staff") {
          return jsonResponse({ success: false, errorCode: "FORBIDDEN", message: "Admin or staff authorization required." }, 403);
        }
        const live = await provider.countCars({}, rules);
        if (!live.success) {
          return jsonResponse(live, live.httpStatus);
        }
        return jsonResponse({
          success: true,
          data: {
            message: `Connected to encar-api.com successfully. Live catalogue: ${live.data!.total.toLocaleString()} vehicles.`,
            total: live.data!.total,
            remainingQuota: live.remainingQuota,
          },
        }, 200);
      }

      case "clear-cache": {
        if (callerRole !== "admin" && callerRole !== "staff") {
          return jsonResponse({ success: false, errorCode: "FORBIDDEN", message: "Admin or staff authorization required." }, 403);
        }
        const { count } = await adminDb
          .from("api_cache_entries")
          .delete({ count: "exact" })
          .neq("cache_key", "");
        await adminDb.from("audit_logs").insert({
          user_id: callerId,
          action: "ClearApiCache",
          entity_type: "api_cache_entries",
          details: `Cleared ${count ?? 0} cached ENCAR responses`,
        });
        return jsonResponse({ success: true, data: { cleared: count ?? 0 } }, 200);
      }

      case "sync-fx": {
        if (callerRole !== "admin" && callerRole !== "staff") {
          return jsonResponse({ success: false, errorCode: "FORBIDDEN", message: "Admin or staff authorization required." }, 403);
        }
        const fx = await handleSyncExchangeRate(adminDb, callerId);
        return jsonResponse(fx, fx.success ? 200 : 502);
      }

      default:
        return jsonResponse({ success: false, errorCode: "UNKNOWN_ACTION", message: `Unsupported action: ${action}` }, 400);
    }
  } catch (err) {
    const message = err instanceof Error ? err.message : "Internal server error";
    return jsonResponse({ success: false, errorCode: "INTERNAL_ERROR", message }, 500);
  }
});

async function handleHomeFeed(
  db: SupabaseClient,
  provider: ICarDataProvider,
  settings: Record<string, string>,
  rules: ImportCostRules,
  userId: string | null,
  lang: string,
) {
  const { data: showroomRows } = await db
    .from("showroom_cars")
    .select("*")
    .neq("availability", "sold")
    .order("is_featured", { ascending: false })
    .order("created_at", { ascending: false })
    .limit(10);

  const waNumber = settings["whatsapp_number"] ?? "";
  const countryAr = settings["target_country_name_ar"] ?? "المملكة العربية السعودية";

  const localShowroom = (showroomRows ?? []).map((s) => {
    const wa = buildWhatsAppInquiry({
      carName: s.title_ar,
      brand: s.brand,
      model: s.model,
      year: s.year,
      priceDisplay: `${Number(s.price_sar).toLocaleString()} SAR`,
      listingId: `SHOWROOM-${String(s.id).slice(0, 8)}`,
      whatsAppNumber: waNumber,
      countryNameAr: countryAr,
    });
    return {
      ...s,
      sourceBadge: "LocalShowroom",
      brandAr: translateBrandAr(s.brand),
      whatsAppUrl: wa.url,
    };
  });

  const brands = POPULAR_BRANDS.map((b) => ({ ...b }));

  if (!provider.isConfigured()) {
    return {
      activeProvider: provider.providerName,
      isProviderConfigured: false,
      providerErrorCode: "API_KEY_NOT_CONFIGURED",
      providerNotice: lang === "en"
        ? "ENCAR_API_KEY secret is not configured in Supabase Edge Functions yet."
        : "لم يتم ضبط مفتاح ENCAR_API_KEY في Supabase Edge Function Secrets بعد.",
      brands,
      localShowroom,
      heroCars: [],
      featured: [],
      latest: [],
      specialOffers: [],
      recommended: [],
      mostViewed: [],
      exchangeRateKrwToSar: rules.krwToSarRate,
      exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
    };
  }

  const batch = await handleSearch(
    db,
    provider,
    settings,
    rules,
    { page: 0, count: 100, sort: "newest", lang },
    userId,
  );

  if (!batch.success || !batch.data) {
    return {
      activeProvider: provider.providerName,
      isProviderConfigured: true,
      providerErrorCode: batch.errorCode ?? "PROVIDER_ERROR",
      providerNotice: batch.message,
      brands,
      localShowroom,
      heroCars: [],
      featured: [],
      latest: [],
      specialOffers: [],
      recommended: [],
      mostViewed: [],
      exchangeRateKrwToSar: rules.krwToSarRate,
      exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
    };
  }

  const all = batch.data.results;
  const withPhoto = all.filter((c) => Boolean(c.thumbnailUrl));
  const heroCars = uniqueById([
    ...withPhoto.filter((c) => c.isFeatured),
    ...withPhoto,
  ]).slice(0, 5);

  const latest = all.slice(0, 12);
  let featured = all.filter((c) => c.isFeatured).slice(0, 10);
  if (featured.length === 0) featured = withPhoto.slice(0, 8);

  let recommended = all.filter((c) => c.isSuggested).slice(0, 10);
  if (recommended.length === 0) recommended = all.filter((c) => (c.year ?? 0) >= 2021).slice(0, 8);

  const mostViewed = [...all].sort((a, b) => b.viewCount - a.viewCount).slice(0, 10);
  const specialOffers = uniqueById([
    ...all.filter((c) => c.priceDrop !== null),
    ...[...all.filter((c) => c.priceSar !== null)].sort((a, b) => (a.priceSar ?? 0) - (b.priceSar ?? 0)),
  ]).slice(0, 10);

  for (const b of brands) {
    b.count = all.filter((c) => c.brand.toLowerCase() === b.name.toLowerCase()).length;
  }

  return {
    activeProvider: provider.providerName,
    isProviderConfigured: true,
    fromCache: batch.data.fromCache,
    isStale: batch.data.isStale,
    lastUpdatedAt: batch.data.lastUpdatedAt,
    providerNotice: batch.data.notice,
    brands,
    localShowroom,
    heroCars,
    featured,
    latest,
    specialOffers,
    recommended,
    mostViewed,
    exchangeRateKrwToSar: rules.krwToSarRate,
    exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
  };
}

async function handleSearch(
  db: SupabaseClient,
  provider: ICarDataProvider,
  settings: Record<string, string>,
  rules: ImportCostRules,
  query: CarSearchQuery,
  userId: string | null,
  supabaseUrl?: string,
  serviceRoleKey?: string,
): Promise<{
  success: boolean;
  httpStatus: number;
  errorCode?: string;
  message?: string;
  data?: {
    total: number;
    page: number;
    count: number;
    results: CarSummary[];
    provider: string;
    fromCache: boolean;
    isStale: boolean;
    lastUpdatedAt: string;
    remainingDailyQuota: number | null;
    exchangeRateKrwToSar: number;
    exchangeRateUpdatedAt: string;
    notice: string | null;
    attribution: string;
  };
}> {
  const cacheMinutes = clamp(parseInt(settings["cache_search_minutes"] ?? "10", 10) || 10, 1, 10);
  const cacheKey = await buildCacheKey("search_v3", provider.providerName, query);

  let payload: {
    total: number;
    page: number;
    count: number;
    results: CarSummary[];
    lastUpdatedAt: string;
    remainingQuota: number | null;
  } | null = null;
  let fromCache = false;
  let isStale = false;
  let notice: string | null = null;

  const { data: cached } = await db
    .from("api_cache_entries")
    .select("*")
    .eq("cache_key", cacheKey)
    .maybeSingle();

  if (cached && new Date(cached.expires_at).getTime() > Date.now()) {
    payload = cached.response_json as typeof payload;
    fromCache = true;
    await db
      .from("api_cache_entries")
      .update({ hit_count: (cached.hit_count ?? 0) + 1 })
      .eq("cache_key", cacheKey);
  }

  if (!payload) {
    let inflight = inFlightSearches.get(cacheKey) as Promise<Awaited<ReturnType<ICarDataProvider["searchCars"]>>> | undefined;
    if (!inflight) {
      inflight = provider.searchCars(query, rules);
      inFlightSearches.set(cacheKey, inflight);
    }
    let live: Awaited<ReturnType<ICarDataProvider["searchCars"]>>;
    try {
      live = await inflight;
    } finally {
      inFlightSearches.delete(cacheKey);
    }

    if (live.success && live.data) {
      payload = {
        ...live.data,
        lastUpdatedAt: new Date().toISOString(),
        remainingQuota: live.remainingQuota ?? null,
      };
      await db.from("api_cache_entries").upsert({
        cache_key: cacheKey,
        provider: provider.providerName,
        response_json: payload,
        created_at: new Date().toISOString(),
        expires_at: new Date(Date.now() + cacheMinutes * 60000).toISOString(),
      });

      // Evaluate passive zero-extra-quota smart alerts in background
      evaluatePassiveAlerts(db, payload.results, supabaseUrl, serviceRoleKey).catch(() => {});
    } else if (cached?.response_json) {
      payload = cached.response_json as typeof payload;
      fromCache = true;
      isStale = true;
      notice = live.message ?? "Showing cached listings while upstream provider is temporarily unavailable.";
    } else {
      return {
        success: false,
        httpStatus: live.httpStatus,
        errorCode: live.errorCode,
        message: live.message,
      };
    }
  }

  // Recompute live SAR prices & Saudi landed estimate against latest Admin rules
  const refreshed = payload.results.map((c) => {
    if (c.priceKrw !== null) {
      const priceSar = Math.round(c.priceKrw * rules.krwToSarRate);
      const calc = calculateSaudiImportCost(c.priceKrw, priceSar, c.bodyType, rules);
      return {
        ...c,
        priceSar,
        estimatedLandedSar: calc.totalEstimatedLandedSar,
        exchangeRateKrwToSar: rules.krwToSarRate,
        exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
      };
    }
    return c;
  });

  const filtered = applyLocalFiltersAndSort(refreshed, query);
  const ids = filtered.map((c) => c.id);

  const curationMap = new Map<string, Record<string, unknown>>();
  if (ids.length > 0) {
    const { data: curations } = await db
      .from("car_curations")
      .select("*")
      .eq("provider", provider.providerName)
      .in("external_car_id", ids);
    for (const c of curations ?? []) {
      curationMap.set(String(c.external_car_id), c);
    }
  }

  const favSet = new Set<string>();
  if (userId && ids.length > 0) {
    const { data: favs } = await db
      .from("favorites")
      .select("external_car_id")
      .eq("user_id", userId)
      .eq("provider", provider.providerName)
      .in("external_car_id", ids);
    for (const f of favs ?? []) {
      favSet.add(String(f.external_car_id));
    }
  }

  const enriched: CarSummary[] = [];
  for (const car of filtered) {
    const cur = curationMap.get(car.id);
    if (cur) {
      if (cur.is_hidden && !query.includeHidden) continue;
      car.isFeatured = Boolean(cur.is_featured);
      car.isSuggested = Boolean(cur.is_suggested);
      car.isHidden = Boolean(cur.is_hidden);
      car.viewCount = Number(cur.view_count ?? 0);
    }
    car.isFavorite = favSet.has(car.id);
    enriched.push(car);
  }

  if (userId && (query.q || query.manufacturer)) {
    db.from("search_history").insert({
      user_id: userId,
      query_text: (query.q || `${query.manufacturer ?? ""} ${query.model ?? ""}`).trim(),
      filters: query,
      result_count: enriched.length,
    }).then(() => {});
  }

  return {
    success: true,
    httpStatus: 200,
    data: {
      total: payload.total,
      page: payload.page,
      count: payload.count,
      results: enriched,
      provider: provider.providerName,
      fromCache,
      isStale,
      lastUpdatedAt: payload.lastUpdatedAt,
      remainingDailyQuota: payload.remainingQuota,
      exchangeRateKrwToSar: rules.krwToSarRate,
      exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
      notice,
      attribution: "Live Korean vehicle data via encar-api.com",
    },
  };
}

async function handleDetail(
  db: SupabaseClient,
  provider: ICarDataProvider,
  settings: Record<string, string>,
  rules: ImportCostRules,
  externalId: string,
  userId: string | null,
) {
  const cacheMinutes = clamp(parseInt(settings["cache_detail_minutes"] ?? "10", 10) || 10, 1, 10);
  const cacheKey = `detail_v3:${provider.providerName}:${externalId}`;

  let detail: CarDetail | null = null;
  let isStale = false;

  const { data: cached } = await db
    .from("api_cache_entries")
    .select("*")
    .eq("cache_key", cacheKey)
    .maybeSingle();

  if (cached && new Date(cached.expires_at).getTime() > Date.now()) {
    detail = cached.response_json as CarDetail;
    await db
      .from("api_cache_entries")
      .update({ hit_count: (cached.hit_count ?? 0) + 1 })
      .eq("cache_key", cacheKey);
  }

  if (!detail) {
    let inflight = inFlightDetails.get(cacheKey) as Promise<Awaited<ReturnType<ICarDataProvider["getCarById"]>>> | undefined;
    if (!inflight) {
      inflight = provider.getCarById(externalId, rules);
      inFlightDetails.set(cacheKey, inflight);
    }
    let live: Awaited<ReturnType<ICarDataProvider["getCarById"]>>;
    try {
      live = await inflight;
    } finally {
      inFlightDetails.delete(cacheKey);
    }

    if (live.httpStatus === 404) {
      if (cached) {
        await db.from("api_cache_entries").delete().eq("cache_key", cacheKey);
      }
      return {
        success: false,
        httpStatus: 404,
        errorCode: "SOLD_OR_REMOVED",
        message: live.message ?? "This vehicle has been sold or removed from ENCAR.",
      };
    }

    if (live.success && live.data) {
      detail = live.data;
      await db.from("api_cache_entries").upsert({
        cache_key: cacheKey,
        provider: provider.providerName,
        response_json: detail,
        created_at: new Date().toISOString(),
        expires_at: new Date(Date.now() + cacheMinutes * 60000).toISOString(),
      });
    } else if (cached?.response_json) {
      detail = cached.response_json as CarDetail;
      isStale = true;
    } else {
      return {
        success: false,
        httpStatus: live.httpStatus,
        errorCode: live.errorCode,
        message: live.message,
      };
    }
  }

  // Recompute live Saudi SAR pricing & Import Cost Breakdown
  if (detail.priceKrw !== null) {
    detail.priceSar = Math.round(detail.priceKrw * rules.krwToSarRate);
    detail.exchangeRateKrwToSar = rules.krwToSarRate;
    detail.exchangeRateUpdatedAt = rules.exchangeRateUpdatedAt;
    detail.importCost = calculateSaudiImportCost(detail.priceKrw, detail.priceSar, detail.bodyType, rules);
    detail.estimatedLandedSar = detail.importCost.totalEstimatedLandedSar;
  }

  // Increment view counter & record telemetry
  const { data: existingCur } = await db
    .from("car_curations")
    .select("*")
    .eq("provider", provider.providerName)
    .eq("external_car_id", externalId)
    .maybeSingle();

  const nextViews = (existingCur?.view_count ?? 0) + 1;
  await db.from("car_curations").upsert({
    external_car_id: externalId,
    provider: provider.providerName,
    view_count: nextViews,
    is_featured: existingCur?.is_featured ?? false,
    is_suggested: existingCur?.is_suggested ?? false,
    is_hidden: existingCur?.is_hidden ?? false,
    cached_title: detail.title,
    cached_brand: detail.brand,
    cached_year: detail.year,
    cached_price_krw: detail.priceKrw,
    cached_thumbnail_url: detail.thumbnailUrl,
    updated_at: new Date().toISOString(),
  }, { onConflict: "provider,external_car_id" });

  await db.from("car_view_events").insert({
    external_car_id: externalId,
    provider: provider.providerName,
    user_id: userId,
    title: detail.title,
    brand: detail.brand,
    year: detail.year,
    price_krw: detail.priceKrw,
    thumbnail_url: detail.thumbnailUrl,
  });

  detail.viewCount = nextViews;
  detail.isFeatured = Boolean(existingCur?.is_featured);
  detail.isSuggested = Boolean(existingCur?.is_suggested);
  detail.isHidden = Boolean(existingCur?.is_hidden);
  detail.isStale = isStale;

  if (userId) {
    const { data: fav } = await db
      .from("favorites")
      .select("id")
      .eq("user_id", userId)
      .eq("provider", provider.providerName)
      .eq("external_car_id", externalId)
      .maybeSingle();
    detail.isFavorite = Boolean(fav);
  }

  const priceDisplay = detail.priceSar !== null
    ? `${detail.priceSar.toLocaleString()} SAR (₩${(detail.priceKrw ?? 0).toLocaleString()})`
    : "Contact for price";

  const wa = buildWhatsAppInquiry({
    carName: detail.title,
    brand: detail.brand,
    model: detail.model,
    year: detail.year,
    priceDisplay,
    listingId: detail.id,
    listingUrl: detail.listingUrl,
    whatsAppNumber: settings["whatsapp_number"] ?? "",
    countryNameAr: settings["target_country_name_ar"] ?? "المملكة العربية السعودية",
  });
  detail.whatsAppMessage = wa.message;
  detail.whatsAppUrl = wa.url;

  return { success: true, httpStatus: 200, data: detail };
}

async function handleCount(
  db: SupabaseClient,
  provider: ICarDataProvider,
  settings: Record<string, string>,
  rules: ImportCostRules,
  query: CarSearchQuery,
) {
  const cacheMinutes = clamp(parseInt(settings["cache_count_minutes"] ?? "10", 10) || 10, 1, 10);
  const cacheKey = await buildCacheKey("count_v3", provider.providerName, query);

  const { data: cached } = await db
    .from("api_cache_entries")
    .select("*")
    .eq("cache_key", cacheKey)
    .maybeSingle();

  if (cached && new Date(cached.expires_at).getTime() > Date.now()) {
    await db
      .from("api_cache_entries")
      .update({ hit_count: (cached.hit_count ?? 0) + 1 })
      .eq("cache_key", cacheKey);
    return {
      success: true,
      httpStatus: 200,
      data: { ...(cached.response_json as Record<string, unknown>), fromCache: true },
    };
  }

  const live = await provider.countCars(query, rules);
  if (!live.success || !live.data) {
    return {
      success: false,
      httpStatus: live.httpStatus,
      errorCode: live.errorCode,
      message: live.message,
    };
  }

  const result = {
    total: live.data.total,
    provider: provider.providerName,
    fromCache: false,
    lastUpdatedAt: new Date().toISOString(),
  };

  await db.from("api_cache_entries").upsert({
    cache_key: cacheKey,
    provider: provider.providerName,
    response_json: result,
    created_at: new Date().toISOString(),
    expires_at: new Date(Date.now() + cacheMinutes * 60000).toISOString(),
  });

  return { success: true, httpStatus: 200, data: result };
}

async function handleDiagnostics(
  db: SupabaseClient,
  provider: ICarDataProvider,
  rules: ImportCostRules,
) {
  const todayStart = new Date();
  todayStart.setUTCHours(0, 0, 0, 0);

  const { count: reqToday } = await db
    .from("provider_quota_logs")
    .select("*", { count: "exact", head: true })
    .eq("provider", provider.providerName)
    .gte("created_at", todayStart.toISOString());

  const { data: lastLog } = await db
    .from("provider_quota_logs")
    .select("*")
    .eq("provider", provider.providerName)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  const { data: lastOk } = await db
    .from("provider_quota_logs")
    .select("*")
    .eq("provider", provider.providerName)
    .gte("http_status", 200)
    .lt("http_status", 300)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  const { data: cacheRows } = await db
    .from("api_cache_entries")
    .select("hit_count")
    .eq("provider", provider.providerName);

  const cacheEntriesCount = cacheRows?.length ?? 0;
  const cacheTotalHits = (cacheRows ?? []).reduce((sum, r) => sum + Number(r.hit_count ?? 0), 0);

  let connectivity = "ReadyUntested";
  if (!provider.isConfigured()) connectivity = "NotConfigured";
  else if (lastLog?.http_status >= 200 && lastLog?.http_status < 300) connectivity = "Connected";
  else if (lastLog?.http_status === 429) connectivity = "RateLimited";
  else if (lastLog?.http_status === 401) connectivity = "AuthError";
  else if (lastOk) connectivity = "Connected";

  const fcmJson = (Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "").trim();

  return {
    backendStatus: "Online (Supabase Edge Runtime)",
    serverTimeUtc: new Date().toISOString(),
    activeProvider: provider.providerName,
    encarBaseUrl: provider.baseUrl,
    encarConnectivity: connectivity,
    apiKeyConfigured: provider.isConfigured(),
    apiKeySource: provider.isConfigured() ? "SupabaseEdgeSecret" : "None",
    fcmPushConfigured: fcmJson.length > 20,
    lastHttpStatus: lastLog?.http_status ?? null,
    lastResponseTimeMs: lastLog?.duration_ms ?? null,
    lastSuccessfulRequestAt: lastOk?.created_at ?? null,
    rateLimitLimit: lastLog?.rate_limit_limit ?? 100,
    rateLimitRemaining: lastLog?.rate_limit_remaining ?? null,
    rateLimitReset: lastLog?.rate_limit_reset ?? "midnight UTC",
    requestsToday: reqToday ?? 0,
    cacheEntriesCount,
    cacheTotalHits,
    lastError: lastLog?.error_message ?? null,
    exchangeRateKrwToSar: rules.krwToSarRate,
    exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
    exchangeRateSource: rules.exchangeRateSource,
  };
}

async function handleSyncExchangeRate(db: SupabaseClient, adminId: string | null) {
  const resp = await fetch("https://open.er-api.com/v6/latest/KRW");
  if (!resp.ok) {
    return { success: false, errorCode: "FX_UPSTREAM_ERROR", message: `FX provider returned HTTP ${resp.status}` };
  }
  const json = (await resp.json()) as Record<string, unknown>;
  const rates = (json.rates ?? {}) as Record<string, number>;
  const sar = rates["SAR"];
  const usd = rates["USD"];
  const eur = rates["EUR"];
  if (!sar || sar <= 0) {
    return { success: false, errorCode: "FX_PARSE_ERROR", message: "Could not read KRW->SAR rate from upstream." };
  }

  const nowIso = new Date().toISOString();
  const updates = [
    { key: "krw_to_sar_rate", value: sar.toFixed(6), description: "Live synced KRW -> SAR rate", updated_at: nowIso, updated_by: adminId },
    { key: "exchange_rate_updated_at", value: nowIso, description: "Exchange rate timestamp", updated_at: nowIso, updated_by: adminId },
    { key: "exchange_rate_source", value: "open.er-api.com (Live Mid-market KRW/SAR)", description: "Exchange rate source", updated_at: nowIso, updated_by: adminId },
  ];
  if (usd && usd > 0) {
    updates.push({ key: "krw_to_usd_rate", value: usd.toFixed(6), description: "Live synced KRW -> USD rate", updated_at: nowIso, updated_by: adminId });
  }
  if (eur && eur > 0) {
    updates.push({ key: "krw_to_eur_rate", value: eur.toFixed(6), description: "Live synced KRW -> EUR rate", updated_at: nowIso, updated_by: adminId });
  }

  await db.from("app_settings").upsert(updates, { onConflict: "key" });
  await db.from("audit_logs").insert({
    user_id: adminId,
    action: "SyncExchangeRate",
    entity_type: "app_settings",
    details: `Synced KRW->SAR=${sar.toFixed(6)} at ${nowIso}`,
  });

  return {
    success: true,
    data: {
      krwToSarRate: sar,
      krwToUsdRate: usd ?? null,
      krwToEurRate: eur ?? null,
      updatedAt: nowIso,
      source: "open.er-api.com (Live Mid-market KRW/SAR)",
    },
  };
}

// Passive zero-extra-quota smart alerts for Saved Searches & Favorite Price Drops
async function evaluatePassiveAlerts(
  db: SupabaseClient,
  freshCars: CarSummary[],
  supabaseUrl?: string,
  serviceRoleKey?: string,
) {
  if (!freshCars.length) return;

  const { data: savedSearches } = await db
    .from("saved_searches")
    .select("*")
    .eq("notify_push", true);

  for (const ss of savedSearches ?? []) {
    const alerted: string[] = Array.isArray(ss.alerted_car_ids) ? ss.alerted_car_ids.map(String) : [];
    const match = freshCars.find((c) =>
      !alerted.includes(c.id) &&
      (!ss.manufacturer || c.brand.toLowerCase() === String(ss.manufacturer).toLowerCase()) &&
      (!ss.model || c.model.toLowerCase().includes(String(ss.model).toLowerCase()) || c.title.toLowerCase().includes(String(ss.model).toLowerCase())) &&
      (!ss.year_from || (c.year !== null && c.year >= Number(ss.year_from))) &&
      (!ss.year_to || (c.year !== null && c.year <= Number(ss.year_to))) &&
      (!ss.min_price_sar || (c.priceSar !== null && c.priceSar >= Number(ss.min_price_sar))) &&
      (!ss.max_price_sar || (c.priceSar !== null && c.priceSar <= Number(ss.max_price_sar))) &&
      (!ss.max_mileage_km || (c.mileageKm !== null && c.mileageKm <= Number(ss.max_mileage_km))) &&
      (!ss.fuel_type || (c.fuelType ?? "").toLowerCase() === String(ss.fuel_type).toLowerCase())
    );

    if (match) {
      const updatedIds = [...alerted, match.id].slice(-100);
      await db
        .from("saved_searches")
        .update({ alerted_car_ids: updatedIds, last_matched_at: new Date().toISOString() })
        .eq("id", ss.id);

      await dispatchInternalNotification(db, supabaseUrl, serviceRoleKey, {
        userId: ss.user_id,
        category: "NewCars",
        titleAr: `سيارة جديدة تطابق بحثك: ${ss.title}`,
        titleEn: `New car matching your search: ${ss.title}`,
        bodyAr: `${match.title} — ${(match.priceSar ?? 0).toLocaleString()} ر.س`,
        bodyEn: `${match.title} — ${(match.priceSar ?? 0).toLocaleString()} SAR`,
        targetType: "car",
        targetId: match.id,
      });
    }
  }

  const pricedIds = freshCars.filter((c) => c.priceKrw !== null).map((c) => c.id);
  if (pricedIds.length > 0) {
    const { data: favs } = await db
      .from("favorites")
      .select("*")
      .in("external_car_id", pricedIds)
      .not("price_krw", "is", null);

    for (const fav of favs ?? []) {
      const live = freshCars.find((c) => c.id === String(fav.external_car_id));
      if (live?.priceKrw && fav.price_krw && live.priceKrw < Number(fav.price_krw)) {
        const oldSar = fav.price_sar ? Number(fav.price_sar) : null;
        await db
          .from("favorites")
          .update({ price_krw: live.priceKrw, price_sar: live.priceSar })
          .eq("id", fav.id);

        await dispatchInternalNotification(db, supabaseUrl, serviceRoleKey, {
          userId: fav.user_id,
          category: "PriceDrop",
          titleAr: "انخفاض سعر سيارة في مفضلتك!",
          titleEn: "Price drop on your favorite car!",
          bodyAr: `انخفض سعر ${live.title} إلى ${(live.priceSar ?? 0).toLocaleString()} ر.س` +
            (oldSar ? ` (كان ${oldSar.toLocaleString()} ر.س)` : ""),
          bodyEn: `${live.title} dropped to ${(live.priceSar ?? 0).toLocaleString()} SAR`,
          targetType: "car",
          targetId: live.id,
        });
      }
    }
  }
}

async function dispatchInternalNotification(
  db: SupabaseClient,
  supabaseUrl: string | undefined,
  serviceRoleKey: string | undefined,
  payload: {
    userId: string;
    category: string;
    titleAr: string;
    titleEn: string;
    bodyAr: string;
    bodyEn: string;
    targetType: string;
    targetId: string;
  },
) {
  if (supabaseUrl && serviceRoleKey) {
    try {
      await fetch(`${supabaseUrl}/functions/v1/push-dispatch`, {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${serviceRoleKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ action: "notify-user", ...payload }),
      });
      return;
    } catch {
      // Fallback to inbox insert if push-dispatch is unreachable
    }
  }

  await db.from("user_notifications").insert({
    user_id: payload.userId,
    category: payload.category,
    title_ar: payload.titleAr,
    title_en: payload.titleEn,
    body_ar: payload.bodyAr,
    body_en: payload.bodyEn,
    target_type: payload.targetType,
    target_id: payload.targetId,
  });
}

function applyLocalFiltersAndSort(items: CarSummary[], q: CarSearchQuery): CarSummary[] {
  let seq = [...items];

  if (q.bodyType) {
    const bt = q.bodyType.toLowerCase();
    seq = seq.filter((c) => (c.bodyType ?? "").toLowerCase() === bt);
  }
  if (q.interiorColor) {
    const ic = q.interiorColor.toLowerCase();
    seq = seq.filter((c) => (c.interiorColor ?? "").toLowerCase().includes(ic));
  }
  if (q.drivetrain) {
    const dt = q.drivetrain.toLowerCase();
    seq = seq.filter((c) => (c.drivetrain ?? "").toLowerCase() === dt);
  }
  if (q.engineCcFrom !== undefined) {
    seq = seq.filter((c) => c.engineCc !== null && c.engineCc >= q.engineCcFrom!);
  }
  if (q.engineCcTo !== undefined) {
    seq = seq.filter((c) => c.engineCc !== null && c.engineCc <= q.engineCcTo!);
  }
  if (q.priceFromSar !== undefined) {
    seq = seq.filter((c) => c.priceSar !== null && c.priceSar >= q.priceFromSar!);
  }
  if (q.priceToSar !== undefined) {
    seq = seq.filter((c) => c.priceSar !== null && c.priceSar <= q.priceToSar!);
  }
  if (q.condition?.toLowerCase() === "accident_free") {
    seq = seq.filter((c) => c.accidentFree === true);
  }

  switch ((q.sort ?? "newest").toLowerCase()) {
    case "priceasc":
      seq.sort((a, b) => (a.priceKrw ?? Number.MAX_SAFE_INTEGER) - (b.priceKrw ?? Number.MAX_SAFE_INTEGER));
      break;
    case "pricedesc":
      seq.sort((a, b) => (b.priceKrw ?? 0) - (a.priceKrw ?? 0));
      break;
    case "mileageasc":
      seq.sort((a, b) => (a.mileageKm ?? Number.MAX_SAFE_INTEGER) - (b.mileageKm ?? Number.MAX_SAFE_INTEGER));
      break;
    case "yeardesc":
      seq.sort((a, b) => (b.year ?? 0) - (a.year ?? 0));
      break;
    case "yearasc":
      seq.sort((a, b) => (a.year ?? Number.MAX_SAFE_INTEGER) - (b.year ?? Number.MAX_SAFE_INTEGER));
      break;
    case "oldest":
      seq.reverse();
      break;
  }

  return seq;
}

async function loadSettingsMap(db: SupabaseClient): Promise<Record<string, string>> {
  const { data } = await db.from("app_settings").select("key, value");
  const map: Record<string, string> = {};
  for (const row of data ?? []) {
    map[String(row.key)] = String(row.value ?? "");
  }
  return map;
}

function parseRules(s: Record<string, string>): ImportCostRules {
  const num = (k: string, def: number) => {
    const v = parseFloat(s[k] ?? "");
    return Number.isFinite(v) ? v : def;
  };
  return {
    krwToSarRate: num("krw_to_sar_rate", 0.00279),
    krwToUsdRate: num("krw_to_usd_rate", 0.000744),
    krwToEurRate: num("krw_to_eur_rate", 0.000695),
    exchangeRateUpdatedAt: s["exchange_rate_updated_at"] || "2026-12-19T12:00:00Z",
    exchangeRateSource: s["exchange_rate_source"] || "open.er-api.com (Mid-market KRW/SAR)",
    shippingSedanSar: num("import_shipping_sedan_sar", 4500),
    shippingSuvSar: num("import_shipping_suv_sar", 5200),
    customsDutyPercent: num("import_customs_duty_percent", 5),
    vatPercent: num("import_vat_percent", 15),
    clearanceFeeSar: num("import_clearance_fee_sar", 1800),
    additionalFeesSar: num("import_additional_fees_sar", 1200),
    serviceMarginEnabled: (s["import_service_margin_enabled"] ?? "true").toLowerCase() === "true",
    serviceFeeFixedSar: num("import_service_fee_fixed_sar", 1500),
    serviceFeePercent: num("import_service_fee_percent", 0),
  };
}

function extractSearchQuery(url: URL, body: Record<string, unknown>): CarSearchQuery {
  const str = (k: string) => {
    const v = body[k] ?? url.searchParams.get(k);
    return v !== undefined && v !== null && String(v).trim() !== "" ? String(v).trim() : undefined;
  };
  const num = (k: string) => {
    const v = str(k);
    if (!v) return undefined;
    const n = Number(v);
    return Number.isFinite(n) ? n : undefined;
  };

  return {
    q: str("q"),
    manufacturer: str("manufacturer"),
    model: str("model"),
    yearFrom: num("yearFrom"),
    yearTo: num("yearTo"),
    priceFromSar: num("priceFromSar"),
    priceToSar: num("priceToSar"),
    priceFromEur: num("priceFromEur"),
    priceToEur: num("priceToEur"),
    mileageFrom: num("mileageFrom"),
    mileageTo: num("mileageTo"),
    fuel: str("fuel"),
    transmission: str("transmission"),
    color: str("color"),
    interiorColor: str("interiorColor"),
    bodyType: str("bodyType"),
    drivetrain: str("drivetrain"),
    engineCcFrom: num("engineCcFrom"),
    engineCcTo: num("engineCcTo"),
    seats: num("seats"),
    condition: str("condition"),
    sort: str("sort") ?? "newest",
    page: num("page") ?? 0,
    count: num("count") ?? 24,
    includeHidden: Boolean(body.includeHidden ?? url.searchParams.get("includeHidden") === "true"),
    lang: str("lang") ?? "ar",
  };
}

async function buildCacheKey(prefix: string, provider: string, q: CarSearchQuery): Promise<string> {
  const raw = [
    prefix,
    provider,
    q.q ?? "",
    q.manufacturer ?? "",
    q.model ?? "",
    q.yearFrom ?? "",
    q.yearTo ?? "",
    q.priceFromSar ?? "",
    q.priceToSar ?? "",
    q.priceFromEur ?? "",
    q.priceToEur ?? "",
    q.mileageFrom ?? "",
    q.mileageTo ?? "",
    q.fuel ?? "",
    q.transmission ?? "",
    q.color ?? "",
    q.interiorColor ?? "",
    q.seats ?? "",
    q.sort ?? "newest",
    q.page ?? 0,
    q.count ?? 24,
  ].join("|");
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(raw));
  const hex = Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
  return `${prefix}:${provider}:${hex.slice(0, 24)}`;
}

function uniqueById<T extends { id: string }>(items: T[]): T[] {
  const seen = new Set<string>();
  const out: T[] = [];
  for (const item of items) {
    if (!seen.has(item.id)) {
      seen.add(item.id);
      out.push(item);
    }
  }
  return out;
}

function clamp(n: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, n));
}

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}
