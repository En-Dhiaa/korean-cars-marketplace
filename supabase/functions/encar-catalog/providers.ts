// Modular Car Data Provider Layer & Saudi Market Domain Helpers
// Supports swapping or adding vehicle data providers without changing client apps.

export interface ImportCostRules {
  krwToSarRate: number;
  krwToUsdRate: number;
  krwToEurRate: number;
  exchangeRateUpdatedAt: string;
  exchangeRateSource: string;
  shippingSedanSar: number;
  shippingSuvSar: number;
  customsDutyPercent: number;
  vatPercent: number;
  clearanceFeeSar: number;
  additionalFeesSar: number;
  serviceMarginEnabled: boolean;
  serviceFeeFixedSar: number;
  serviceFeePercent: number;
}

export interface ImportCostBreakdown {
  vehiclePriceKrw: number | null;
  vehiclePriceSar: number;
  exchangeRateKrwToSar: number;
  exchangeRateUpdatedAt: string;
  shippingFeeSar: number;
  customsDutyPercent: number;
  customsDutySar: number;
  vatPercent: number;
  vatSar: number;
  clearanceFeeSar: number;
  additionalFeesSar: number;
  serviceMarginApplied: boolean;
  serviceMarginSar: number;
  totalEstimatedLandedSar: number;
  disclaimerAr: string;
  disclaimerEn: string;
}

export interface CarPriceDrop {
  previousPriceKrw: number | null;
  previousPriceSar: number | null;
  droppedAt: string | null;
}

export interface CarSummary {
  id: string;
  provider: string;
  sourceBadge: string;
  title: string;
  titleAr: string;
  brand: string;
  brandAr: string;
  brandKo?: string | null;
  modelGroup?: string | null;
  model: string;
  modelKo?: string | null;
  badge?: string | null;
  badgeKo?: string | null;
  year: number | null;
  registrationMonth: string | null;
  yearMonthRaw: string | null;
  priceKrw: number | null;
  priceSar: number | null;
  estimatedLandedSar: number | null;
  priceEur: number | null;
  priceUsd: number | null;
  exchangeRateKrwToSar: number;
  exchangeRateUpdatedAt: string;
  mileageKm: number | null;
  fuelType: string | null;
  fuelTypeAr: string | null;
  transmission: string | null;
  transmissionAr: string | null;
  bodyType: string | null;
  bodyTypeAr: string | null;
  color: string | null;
  colorAr: string | null;
  interiorColor: string | null;
  interiorColorAr: string | null;
  drivetrain: string | null;
  engineCc: number | null;
  powerPs: number | null;
  region: string | null;
  thumbnailUrl: string | null;
  photos: string[];
  listingUrl: string;
  priceDrop: CarPriceDrop | null;
  accidentFree?: boolean | null;
  isFeatured: boolean;
  isSuggested: boolean;
  isHidden: boolean;
  isFavorite: boolean;
  viewCount: number;
  lastUpdatedAt: string;
}

export interface CarInspection {
  accidentFree: boolean | null;
  simpleRepair: boolean | null;
  accidentsCount: number | null;
  ownDamageCount: number | null;
  otherAccidentsCount: number | null;
  ownDamageCostKrw: number | null;
  otherDamageCostKrw: number | null;
  ownerChanges: number | null;
  firstRegistrationDate: string | null;
  summary: string | null;
  details: Record<string, string>;
}

export interface CarDetail extends CarSummary {
  seats: number | null;
  vin: string | null;
  sellType: string | null;
  dealerName: string | null;
  isAvailable: boolean;
  listingStatus: string;
  listedAt: string | null;
  options: string[];
  rawSpecs: Record<string, unknown>;
  inspection: CarInspection | null;
  importCost: ImportCostBreakdown | null;
  whatsAppMessage: string;
  whatsAppUrl: string | null;
  isStale: boolean;
  dataSourceAttribution: string;
}

export interface CarSearchQuery {
  q?: string;
  manufacturer?: string;
  model?: string;
  yearFrom?: number;
  yearTo?: number;
  priceFromSar?: number;
  priceToSar?: number;
  priceFromEur?: number;
  priceToEur?: number;
  mileageFrom?: number;
  mileageTo?: number;
  fuel?: string;
  transmission?: string;
  color?: string;
  interiorColor?: string;
  bodyType?: string;
  drivetrain?: string;
  engineCcFrom?: number;
  engineCcTo?: number;
  seats?: number;
  condition?: string;
  sort?: string;
  page?: number;
  count?: number;
  includeHidden?: boolean;
  lang?: string;
}

export interface ProviderResponse<T> {
  success: boolean;
  data?: T;
  errorCode?: string;
  message?: string;
  httpStatus: number;
  remainingQuota?: number | null;
}

export interface ICarDataProvider {
  readonly providerName: string;
  readonly baseUrl: string;
  isConfigured(): boolean;
  searchCars(query: CarSearchQuery, rules: ImportCostRules): Promise<ProviderResponse<{
    total: number;
    page: number;
    count: number;
    results: CarSummary[];
  }>>;
  getCarById(id: string, rules: ImportCostRules): Promise<ProviderResponse<CarDetail>>;
  countCars(query: CarSearchQuery, rules: ImportCostRules): Promise<ProviderResponse<{ total: number }>>;
}

const BRANDS_AR: Record<string, string> = {
  "hyundai": "هيونداي",
  "kia": "كيا",
  "genesis": "جينيسيس",
  "mercedes-benz": "مرسيدس بنز",
  "bmw": "بي إم دبليو",
  "audi": "أودي",
  "toyota": "تويوتا",
  "lexus": "لكزس",
  "land rover": "لاند روفر",
  "porsche": "بورش",
  "volkswagen": "فولكس واجن",
  "kg mobility": "كي جي موبيليتي",
  "ssangyong": "سانغ يونغ",
  "chevrolet": "شيفروليه",
  "renault korea": "رينو كوريا",
  "tesla": "تسلا",
  "volvo": "فولفو",
  "jeep": "جيب",
  "ford": "فورد",
  "mini": "ميني",
  "honda": "هوندا",
  "nissan": "نيسان",
};

const FUELS_AR: Record<string, string> = {
  "gasoline": "بنزين",
  "petrol": "بنزين",
  "diesel": "ديزل",
  "hybrid": "هايبرد",
  "gasoline hybrid": "بنزين هايبرد",
  "diesel hybrid": "ديزل هايبرد",
  "lpg hybrid": "غاز هايبرد",
  "electric": "كهربائي",
  "lpg": "غاز LPG",
  "hydrogen": "هيدروجين",
};

const TRANSMISSIONS_AR: Record<string, string> = {
  "automatic": "أوتوماتيك",
  "auto": "أوتوماتيك",
  "manual": "عادي",
  "cvt": "أوتوماتيك CVT",
  "dct": "دبل كلتش DCT",
  "semi-auto": "نصف أوتوماتيك",
};

const COLORS_AR: Record<string, string> = {
  "white": "أبيض",
  "pearl white": "أبيض لؤلؤي",
  "black": "أسود",
  "silver": "فضي",
  "gray": "رمادي",
  "grey": "رمادي",
  "blue": "أزرق",
  "navy": "كحلي",
  "red": "أحمر",
  "brown": "بني",
  "beige": "بيج",
  "green": "أخضر",
  "gold": "ذهبي",
  "yellow": "أصفر",
  "orange": "برتقالي",
};

const BODIES_AR: Record<string, string> = {
  "sedan": "سيدان",
  "suv": "دفع رباعي SUV",
  "rv": "عائلية RV",
  "compact": "مدمجة",
  "mid-size": "متوسطة الحجم",
  "full-size": "كبيرة فاخرة",
  "hatchback": "هاتشباك",
  "coupe": "كوبيه",
  "convertible": "كشف",
  "van": "فان",
  "mpv": "عائلية MPV",
  "pickup": "بيك أب",
  "wagon": "واجن",
};

export function translateBrandAr(v?: string | null): string {
  if (!v) return "";
  return BRANDS_AR[v.trim().toLowerCase()] ?? v;
}

export function translateFuelAr(v?: string | null): string | null {
  if (!v) return null;
  return FUELS_AR[v.trim().toLowerCase()] ?? v;
}

export function translateTransmissionAr(v?: string | null): string | null {
  if (!v) return null;
  return TRANSMISSIONS_AR[v.trim().toLowerCase()] ?? v;
}

export function translateColorAr(v?: string | null): string | null {
  if (!v) return null;
  return COLORS_AR[v.trim().toLowerCase()] ?? v;
}

export function translateBodyAr(v?: string | null): string | null {
  if (!v) return null;
  return BODIES_AR[v.trim().toLowerCase()] ?? v;
}

export function calculateSaudiImportCost(
  priceKrw: number | null,
  explicitVehicleSar: number | null,
  bodyType: string | null | undefined,
  rules: ImportCostRules,
): ImportCostBreakdown {
  const vehicleSar = explicitVehicleSar ??
    (priceKrw !== null && rules.krwToSarRate > 0 ? Math.round(priceKrw * rules.krwToSarRate) : 0);

  const bt = (bodyType ?? "").toUpperCase();
  const isLarge = bt.includes("SUV") || bt.includes("RV") || bt.includes("VAN") ||
    bt.includes("MPV") || bt.includes("PICKUP");

  const shipping = vehicleSar > 0 ? (isLarge ? rules.shippingSuvSar : rules.shippingSedanSar) : 0;
  const cif = vehicleSar + shipping;
  const customs = vehicleSar > 0 ? Math.round(cif * (rules.customsDutyPercent / 100)) : 0;
  const vatBase = cif + customs;
  const vat = vehicleSar > 0 ? Math.round(vatBase * (rules.vatPercent / 100)) : 0;
  const clearance = vehicleSar > 0 ? rules.clearanceFeeSar : 0;
  const additional = vehicleSar > 0 ? rules.additionalFeesSar : 0;
  const margin = vehicleSar > 0 && rules.serviceMarginEnabled
    ? Math.round(rules.serviceFeeFixedSar + vehicleSar * (rules.serviceFeePercent / 100))
    : 0;

  return {
    vehiclePriceKrw: priceKrw,
    vehiclePriceSar: vehicleSar,
    exchangeRateKrwToSar: rules.krwToSarRate,
    exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
    shippingFeeSar: shipping,
    customsDutyPercent: rules.customsDutyPercent,
    customsDutySar: customs,
    vatPercent: rules.vatPercent,
    vatSar: vat,
    clearanceFeeSar: clearance,
    additionalFeesSar: additional,
    serviceMarginApplied: rules.serviceMarginEnabled && margin > 0,
    serviceMarginSar: margin,
    totalEstimatedLandedSar: vehicleSar + shipping + customs + vat + clearance + additional + margin,
    disclaimerAr:
      "تقدير استرشادي قابل للتحديث وفق قواعد الجمارك وضريبة القيمة المضافة والشحن الحالية في المملكة العربية السعودية، ولا يُعد فاتورة رسمية حتى يصدر عرض السعر المعتمد من إدارة كوريانا.",
    disclaimerEn:
      "Indicative estimate subject to current Saudi customs, 15% VAT, and freight rules. Not an official invoice until confirmed by an official Koryana quote.",
  };
}

export function buildWhatsAppInquiry(params: {
  carName: string;
  brand: string;
  model: string;
  year: number | null;
  priceDisplay: string;
  listingId: string;
  listingUrl?: string | null;
  whatsAppNumber?: string | null;
  countryNameAr?: string;
}): { message: string; url: string | null } {
  const country = params.countryNameAr || "المملكة العربية السعودية";
  const message =
    `السلام عليكم، أرغب بالاستفسار عن السيارة التالية عبر تطبيق كوريانا:\n\n` +
    `Vehicle: ${params.carName}\n` +
    `Brand: ${params.brand}\n` +
    `Model: ${params.model}\n` +
    `Year: ${params.year ?? "N/A"}\n` +
    `Price: ${params.priceDisplay}\n` +
    `Listing ID: ${params.listingId}\n` +
    `Vehicle URL: ${params.listingUrl || "N/A"}\n\n` +
    `أرجو تزويدي بالتفاصيل وعرض السعر الشامل للاستيراد والتوصيل إلى ${country}.`;

  const digits = (params.whatsAppNumber ?? "").replace(/\D/g, "");
  const url = digits ? `https://wa.me/${digits}?text=${encodeURIComponent(message)}` : null;
  return { message, url };
}

export interface QuotaLogRecord {
  provider: string;
  endpoint: string;
  http_status: number;
  rate_limit_limit: number | null;
  rate_limit_remaining: number | null;
  rate_limit_reset: string | null;
  duration_ms: number;
  error_message: string | null;
}

const IMAGE_HOST = "https://ci.encar.com";

export class EncarApiProvider implements ICarDataProvider {
  readonly providerName = "EncarApi";
  readonly baseUrl: string;
  private readonly apiKey: string;
  private readonly onQuotaLog: (log: QuotaLogRecord) => Promise<void>;

  constructor(
    apiKey: string,
    baseUrl: string,
    onQuotaLog: (log: QuotaLogRecord) => Promise<void>,
  ) {
    this.apiKey = apiKey.trim();
    this.baseUrl = (baseUrl || "https://api.encar-api.com/api").replace(/\/+$/, "");
    this.onQuotaLog = onQuotaLog;
  }

  isConfigured(): boolean {
    return this.apiKey.length > 0;
  }

  async searchCars(query: CarSearchQuery, rules: ImportCostRules): Promise<ProviderResponse<{
    total: number;
    page: number;
    count: number;
    results: CarSummary[];
  }>> {
    if (!this.isConfigured()) {
      return {
        success: false,
        errorCode: "API_KEY_NOT_CONFIGURED",
        message: "ENCAR_API_KEY secret is not configured in Supabase Edge Functions.",
        httpStatus: 503,
      };
    }

    const qs = this.buildQueryString(query, rules, true);
    const res = await this.fetchWithSingle503Retry(`${this.baseUrl}/cars?${qs}`, "/cars");
    if (res.error) {
      return {
        success: false,
        errorCode: res.status === 429 ? "RATE_LIMITED" : res.status === 401 ? "INVALID_API_KEY" : "PROVIDER_ERROR",
        message: res.error,
        httpStatus: res.status || 503,
        remainingQuota: res.remaining,
      };
    }

    const root = res.json as Record<string, unknown>;
    const rawResults = Array.isArray(root?.results) ? root.results : [];
    const mapped: CarSummary[] = [];
    for (const item of rawResults) {
      if (item && typeof item === "object") {
        const s = this.mapSummary(item as Record<string, unknown>, rules);
        if (s) mapped.push(s);
      }
    }

    return {
      success: true,
      httpStatus: 200,
      remainingQuota: res.remaining,
      data: {
        total: asInt(root?.total) ?? mapped.length,
        page: asInt(root?.page) ?? (query.page ?? 0),
        count: asInt(root?.count) ?? (query.count ?? 24),
        results: mapped,
      },
    };
  }

  async getCarById(id: string, rules: ImportCostRules): Promise<ProviderResponse<CarDetail>> {
    if (!this.isConfigured()) {
      return {
        success: false,
        errorCode: "API_KEY_NOT_CONFIGURED",
        message: "ENCAR_API_KEY secret is not configured in Supabase Edge Functions.",
        httpStatus: 503,
      };
    }

    const res = await this.fetchWithSingle503Retry(
      `${this.baseUrl}/car?id=${encodeURIComponent(id.trim())}`,
      "/car",
    );

    if (res.status === 404) {
      return {
        success: false,
        errorCode: "SOLD_OR_REMOVED",
        message: "This vehicle has been sold or removed from ENCAR.",
        httpStatus: 404,
        remainingQuota: res.remaining,
      };
    }
    if (res.error) {
      return {
        success: false,
        errorCode: res.status === 429 ? "RATE_LIMITED" : res.status === 401 ? "INVALID_API_KEY" : "PROVIDER_ERROR",
        message: res.error,
        httpStatus: res.status || 503,
        remainingQuota: res.remaining,
      };
    }

    let root = (res.json ?? {}) as Record<string, unknown>;
    if (root.car && typeof root.car === "object") {
      root = root.car as Record<string, unknown>;
    }

    const detail = this.mapDetail(root, rules, id);
    if (!detail.isAvailable) {
      return {
        success: false,
        errorCode: "SOLD_OR_REMOVED",
        message: "This vehicle is no longer available on ENCAR.",
        httpStatus: 404,
        remainingQuota: res.remaining,
      };
    }

    return {
      success: true,
      httpStatus: 200,
      remainingQuota: res.remaining,
      data: detail,
    };
  }

  async countCars(query: CarSearchQuery, rules: ImportCostRules): Promise<ProviderResponse<{ total: number }>> {
    if (!this.isConfigured()) {
      return {
        success: false,
        errorCode: "API_KEY_NOT_CONFIGURED",
        message: "ENCAR_API_KEY secret is not configured in Supabase Edge Functions.",
        httpStatus: 503,
      };
    }

    const qs = this.buildQueryString(query, rules, false);
    const url = qs ? `${this.baseUrl}/count?${qs}` : `${this.baseUrl}/count`;
    const res = await this.fetchWithSingle503Retry(url, "/count");
    if (res.error) {
      return {
        success: false,
        errorCode: res.status === 429 ? "RATE_LIMITED" : "PROVIDER_ERROR",
        message: res.error,
        httpStatus: res.status || 503,
        remainingQuota: res.remaining,
      };
    }

    const root = (res.json ?? {}) as Record<string, unknown>;
    const total = asInt(root.total) ?? asInt(root.count) ?? 0;
    return {
      success: true,
      httpStatus: 200,
      remainingQuota: res.remaining,
      data: { total },
    };
  }

  private async fetchWithSingle503Retry(url: string, endpoint: string) {
    let res = await this.fetchOnce(url, endpoint);
    if (res.status === 503) {
      await new Promise((r) => setTimeout(r, 800));
      res = await this.fetchOnce(url, endpoint);
    }
    return res;
  }

  private async fetchOnce(url: string, endpoint: string): Promise<{
    status: number;
    json: unknown;
    remaining: number | null;
    error: string | null;
  }> {
    const start = Date.now();
    let status = 0;
    let limit: number | null = null;
    let remaining: number | null = null;
    let reset: string | null = null;
    let error: string | null = null;

    try {
      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), 14000);
      let resp: Response;
      try {
        resp = await fetch(url, {
          method: "GET",
          headers: {
            "x-api-key": this.apiKey,
            "Accept": "application/json",
          },
          signal: controller.signal,
        });
      } finally {
        clearTimeout(timer);
      }

      status = resp.status;
      limit = asInt(resp.headers.get("x-ratelimit-limit"));
      remaining = asInt(resp.headers.get("x-ratelimit-remaining"));
      reset = resp.headers.get("x-ratelimit-reset");

      const text = await resp.text();
      let parsed: unknown = null;
      try {
        parsed = text ? JSON.parse(text) : null;
      } catch {
        parsed = null;
      }

      if (status === 401) error = "Invalid or expired ENCAR API key.";
      else if (status === 429) error = "Daily rate limit reached (100 requests/day on ENCAR Free Tier).";
      else if (status === 404) error = "SOLD_OR_REMOVED";
      else if (!resp.ok) error = `Upstream ENCAR provider returned HTTP ${status}.`;

      return { status, json: parsed, remaining, error };
    } catch (e) {
      status = 503;
      error = e instanceof Error && e.name === "AbortError"
        ? "Upstream request to encar-api.com timed out."
        : "Unable to reach upstream encar-api.com service.";
      return { status, json: null, remaining: null, error };
    } finally {
      await this.onQuotaLog({
        provider: this.providerName,
        endpoint,
        http_status: status,
        rate_limit_limit: limit,
        rate_limit_remaining: remaining,
        rate_limit_reset: reset,
        duration_ms: Date.now() - start,
        error_message: error,
      });
    }
  }

  private buildQueryString(q: CarSearchQuery, rules: ImportCostRules, includePaging: boolean): string {
    const params = new URLSearchParams();
    const set = (k: string, v?: string | number | null) => {
      if (v !== undefined && v !== null && String(v).trim() !== "") {
        params.set(k, String(v).trim());
      }
    };

    set("manufacturer", q.manufacturer);
    set("model", q.model);
    set("q", q.q);
    set("fuel", normalizeFuel(q.fuel));
    if (q.transmission) set("transmission", q.transmission.toLowerCase());
    set("color", q.color);
    if (q.seats) set("seats", q.seats);
    if (q.yearFrom) set("yearFrom", q.yearFrom);
    if (q.yearTo) set("yearTo", q.yearTo);
    if (q.mileageFrom !== undefined) set("mileageFrom", q.mileageFrom);
    if (q.mileageTo !== undefined) set("mileageTo", q.mileageTo);

    const minEur = q.priceFromEur ?? sarToEur(q.priceFromSar, rules.krwToSarRate, rules.krwToEurRate);
    const maxEur = q.priceToEur ?? sarToEur(q.priceToSar, rules.krwToSarRate, rules.krwToEurRate);
    if (minEur !== null) set("priceFrom", Math.floor(minEur));
    if (maxEur !== null) set("priceTo", Math.ceil(maxEur));

    if (q.sort === "priceAsc" || q.sort === "priceDesc") {
      set("sort", q.sort);
    }

    if (includePaging) {
      set("page", Math.max(0, q.page ?? 0));
      set("count", Math.min(500, Math.max(1, q.count ?? 24)));
    }

    return params.toString();
  }

  private mapSummary(el: Record<string, unknown>, rules: ImportCostRules): CarSummary | null {
    const id = asStr(el.Id) ?? asStr(el.id);
    if (!id) return null;

    const en = asObj(el.en);
    const de = asObj(el.de);
    const tr = (prop: string) => asStr(en?.[prop]) ?? asStr(de?.[prop]);

    const brandKo = asStr(el.Manufacturer);
    const modelKo = asStr(el.Model);
    const badgeKo = asStr(el.Badge);

    const brand = tr("manufacturer") ?? brandKo ?? "";
    const modelGroup = tr("modelGroup");
    const model = tr("model") ?? modelKo ?? "";
    let badge = tr("badge") ?? badgeKo;
    const badgeDetail = tr("badgeDetail");
    if (badgeDetail) badge = badge ? `${badge} ${badgeDetail}` : badgeDetail;

    const fuel = tr("fuelType") ?? asStr(el.FuelType);
    const enTitle = tr("title");
    const region = tr("region") ?? asStr(el.OfficeCityState) ?? asStr(el.region);
    const color = tr("color") ?? asStr(el.Color) ?? asStr(el.color);
    const interiorColor = tr("seatColor");
    const transmission = tr("transmission") ?? asStr(el.Transmission) ?? asStr(el.transmission);
    const bodyType = tr("body") ?? asStr(el.BodyType) ?? asStr(el.bodyType);

    // CRITICAL per encar-api.com rules:
    // Price is in units of 10,000 KRW (e.g. 2830 => 28,300,000 KRW). Never read Price directly!
    const rawPriceUnit = asNum(el.Price) ?? asNum(el.price);
    const priceKrw = rawPriceUnit !== null && rawPriceUnit > 0 ? Math.round(rawPriceUnit * 10000) : null;
    const priceSar = priceKrw !== null && rules.krwToSarRate > 0 ? Math.round(priceKrw * rules.krwToSarRate) : null;
    const priceEur = asNum(el.priceEur) ??
      (priceKrw !== null && rules.krwToEurRate > 0 ? Math.round(priceKrw * rules.krwToEurRate) : null);
    const priceUsd = priceKrw !== null && rules.krwToUsdRate > 0 ? Math.round(priceKrw * rules.krwToUsdRate) : null;

    const importBreakdown = priceKrw !== null
      ? calculateSaudiImportCost(priceKrw, priceSar, bodyType, rules)
      : null;

    // CRITICAL per encar-api.com rules:
    // FormYear holds the plain manufacture year ("2022"); Year holds YYYYMM Korean first registration month (202108).
    const yearRaw = asStr(el.Year);
    const formYear = asStr(el.FormYear);
    const { year, registrationMonth } = parseFormYearAndReg(formYear, yearRaw);

    const photos = extractPhotos(el);
    const title = enTitle || [brand, model, badge].filter(Boolean).join(" ").trim() || `Vehicle #${id}`;
    const brandAr = translateBrandAr(brand);
    const titleAr = brand && brandAr
      ? title.replace(new RegExp(escapeRegex(brand), "i"), brandAr)
      : title;

    let priceDrop: CarPriceDrop | null = null;
    const pd = asObj(el.priceDrop);
    if (pd) {
      const prevUnit = asNum(pd.previousPrice);
      const prevKrw = prevUnit !== null ? Math.round(prevUnit * 10000) : null;
      priceDrop = {
        previousPriceKrw: prevKrw,
        previousPriceSar: prevKrw !== null ? Math.round(prevKrw * rules.krwToSarRate) : null,
        droppedAt: asStr(pd.droppedAt),
      };
    }

    const rawCc = asInt(el.displacementCc) ?? asInt(el.Displacement) ?? asInt(el.engineCc) ?? asInt(el.displacement);

    return {
      id,
      provider: this.providerName,
      sourceBadge: "ENCAR Korea",
      title,
      titleAr,
      brand,
      brandAr,
      brandKo,
      modelGroup,
      model,
      modelKo,
      badge,
      badgeKo,
      year,
      registrationMonth,
      yearMonthRaw: yearRaw,
      priceKrw,
      priceSar,
      estimatedLandedSar: importBreakdown?.totalEstimatedLandedSar ?? null,
      priceEur,
      priceUsd,
      exchangeRateKrwToSar: rules.krwToSarRate,
      exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
      mileageKm: asInt(el.Mileage) ?? asInt(el.mileage),
      fuelType: fuel,
      fuelTypeAr: translateFuelAr(fuel),
      transmission,
      transmissionAr: translateTransmissionAr(transmission),
      bodyType,
      bodyTypeAr: translateBodyAr(bodyType),
      color,
      colorAr: translateColorAr(color),
      interiorColor,
      interiorColorAr: translateColorAr(interiorColor),
      drivetrain: asStr(el.Drivetrain) ?? asStr(el.drivetrain),
      engineCc: rawCc && rawCc > 0 ? rawCc : null,
      powerPs: asInt(el.powerPs),
      region,
      thumbnailUrl: photos[0] ?? null,
      photos,
      listingUrl: `https://fem.encar.com/cars/detail/${id}`,
      priceDrop,
      isFeatured: false,
      isSuggested: false,
      isHidden: false,
      isFavorite: false,
      viewCount: 0,
      lastUpdatedAt: new Date().toISOString(),
    };
  }

  private mapDetail(el: Record<string, unknown>, rules: ImportCostRules, fallbackId: string): CarDetail {
    const summary = this.mapSummary(el, rules) ?? {
      id: fallbackId,
      provider: this.providerName,
      sourceBadge: "ENCAR Korea",
      title: `Vehicle #${fallbackId}`,
      titleAr: `سيارة #${fallbackId}`,
      brand: "",
      brandAr: "",
      model: "",
      year: null,
      registrationMonth: null,
      yearMonthRaw: null,
      priceKrw: null,
      priceSar: null,
      estimatedLandedSar: null,
      priceEur: null,
      priceUsd: null,
      exchangeRateKrwToSar: rules.krwToSarRate,
      exchangeRateUpdatedAt: rules.exchangeRateUpdatedAt,
      mileageKm: null,
      fuelType: null,
      fuelTypeAr: null,
      transmission: null,
      transmissionAr: null,
      bodyType: null,
      bodyTypeAr: null,
      color: null,
      colorAr: null,
      interiorColor: null,
      interiorColorAr: null,
      drivetrain: null,
      engineCc: null,
      powerPs: null,
      region: null,
      thumbnailUrl: null,
      photos: [],
      listingUrl: `https://fem.encar.com/cars/detail/${fallbackId}`,
      priceDrop: null,
      isFeatured: false,
      isSuggested: false,
      isHidden: false,
      isFavorite: false,
      viewCount: 0,
      lastUpdatedAt: new Date().toISOString(),
    };

    const en = asObj(el.en);
    const de = asObj(el.de);
    const isAvailable = typeof el.available === "boolean" ? el.available : true;

    const detail: CarDetail = {
      ...summary,
      seats: null,
      vin: null,
      sellType: asStr(en?.sellType) ?? asStr(de?.sellType) ?? asStr(el.SellType),
      dealerName: null,
      isAvailable,
      listingStatus: asStr(el.status) ?? (isAvailable ? "Available" : "Sold"),
      listedAt: asStr(el.postedAt),
      options: [],
      rawSpecs: {},
      inspection: null,
      importCost: summary.priceKrw !== null
        ? calculateSaudiImportCost(summary.priceKrw, summary.priceSar, summary.bodyType, rules)
        : null,
      whatsAppMessage: "",
      whatsAppUrl: null,
      isStale: false,
      dataSourceAttribution: "encar-api.com (Live Korean Vehicle Data)",
    };

    const d = asObj(el.details);
    if (d) {
      detail.seats = asInt(d.seats);
      detail.interiorColor = detail.interiorColor ?? asStr(d.seatColor) ?? asStr(d.interiorColor);
      detail.interiorColorAr = translateColorAr(detail.interiorColor);
      const disp = asInt(d.displacement) ?? asInt(d.engineCc);
      if (!detail.engineCc && disp && disp > 0 && detail.fuelType?.toLowerCase() !== "electric") {
        detail.engineCc = disp;
      }
      detail.transmission = detail.transmission ?? asStr(d.transmission);
      detail.transmissionAr = translateTransmissionAr(detail.transmission);
      detail.color = detail.color ?? asStr(d.color);
      detail.colorAr = translateColorAr(detail.color);
      detail.drivetrain = detail.drivetrain ?? asStr(d.drive) ?? asStr(d.drivetrain);
      detail.bodyType = detail.bodyType ?? asStr(d.body) ?? asStr(d.bodyType);
      detail.bodyTypeAr = translateBodyAr(detail.bodyType);
      detail.vin = asStr(d.vin);
      detail.sellType = detail.sellType ?? asStr(d.sellType);
      detail.dealerName = asStr(d.dealerName);

      for (const [k, v] of Object.entries(d)) {
        if (v !== null && v !== undefined && (typeof v === "string" || typeof v === "number" || typeof v === "boolean")) {
          detail.rawSpecs[k] = v;
        }
      }
      if (d.warranty && typeof d.warranty === "object") {
        detail.rawSpecs["warranty"] = d.warranty;
      }
    }

    const liens = asObj(el.liens);
    if (liens) {
      if (asInt(liens.seizures) !== null) detail.rawSpecs["liens_seizures"] = asInt(liens.seizures);
      if (asInt(liens.pledges) !== null) detail.rawSpecs["liens_pledges"] = asInt(liens.pledges);
    }

    if (Array.isArray(el.options)) {
      for (const o of el.options) {
        let label: string | null = null;
        if (typeof o === "string") label = o;
        else if (o && typeof o === "object") {
          const obj = o as Record<string, unknown>;
          label = asStr(obj.nameEn) ?? asStr(obj.nameDe) ?? asStr(obj.name);
        }
        if (label && !detail.options.includes(label)) {
          detail.options.push(label);
        }
      }
    }

    const insp = asObj(el.inspection);
    const hist = asObj(el.history);
    if (insp || hist) {
      const inspection: CarInspection = {
        accidentFree: null,
        simpleRepair: null,
        accidentsCount: null,
        ownDamageCount: null,
        otherAccidentsCount: null,
        ownDamageCostKrw: null,
        otherDamageCostKrw: null,
        ownerChanges: null,
        firstRegistrationDate: null,
        summary: null,
        details: {},
      };

      if (insp) {
        if (typeof insp.accident === "boolean") {
          inspection.accidentFree = !insp.accident;
          detail.accidentFree = !insp.accident;
        } else if (typeof insp.accidentFree === "boolean") {
          inspection.accidentFree = insp.accidentFree;
          detail.accidentFree = insp.accidentFree;
        }
        if (typeof insp.simpleRepair === "boolean") {
          inspection.simpleRepair = insp.simpleRepair;
          inspection.details["simpleRepair"] = insp.simpleRepair ? "Yes" : "No";
        }
      }

      if (hist) {
        const ownAcc = asInt(hist.ownAccidents);
        const otherAcc = asInt(hist.otherAccidents);
        inspection.ownDamageCount = ownAcc;
        inspection.otherAccidentsCount = otherAcc;
        if (ownAcc !== null || otherAcc !== null) {
          inspection.accidentsCount = (ownAcc ?? 0) + (otherAcc ?? 0);
        }
        inspection.ownDamageCostKrw = asInt(hist.ownAccidentCost);
        inspection.otherDamageCostKrw = asInt(hist.otherAccidentCost);
        inspection.ownerChanges = asInt(hist.ownerChanges);

        const notes: string[] = [];
        if ((asInt(hist.totalLoss) ?? 0) > 0) notes.push("Total loss record");
        if ((asInt(hist.floodTotalLoss) ?? 0) > 0 || (asInt(hist.floodPartialLoss) ?? 0) > 0) notes.push("Flood record");
        if ((asInt(hist.theft) ?? 0) > 0) notes.push("Theft record");
        if (hist.usedAsRental === true) notes.push("Previously used as rental");
        if (hist.usedCommercially === true) notes.push("Previously used commercially");
        const firstReg = asStr(hist.firstRegistration);
        if (firstReg) {
          inspection.firstRegistrationDate = firstReg;
          inspection.details["firstRegistration"] = firstReg;
        }
        if (notes.length > 0) inspection.summary = notes.join(" • ");
      }

      detail.inspection = inspection;
    }

    if (detail.priceKrw !== null) {
      detail.importCost = calculateSaudiImportCost(detail.priceKrw, detail.priceSar, detail.bodyType, rules);
      detail.estimatedLandedSar = detail.importCost.totalEstimatedLandedSar;
    }

    return detail;
  }
}

function normalizeFuel(fuel?: string): string | null {
  if (!fuel) return null;
  const f = fuel.trim().toLowerCase();
  if (["petrol", "gasoline", "benzin", "بنزين"].includes(f)) return "gasoline";
  if (["diesel", "ديزل"].includes(f)) return "diesel";
  if (["hybrid", "هايبرد"].includes(f)) return "hybrid";
  if (["electric", "ev", "كهربائي"].includes(f)) return "electric";
  if (["lpg", "غاز"].includes(f)) return "lpg";
  return f;
}

function sarToEur(sar: number | undefined, krwToSar: number, krwToEur: number): number | null {
  if (sar === undefined || sar === null || krwToSar <= 0 || krwToEur <= 0) return null;
  return (sar / krwToSar) * krwToEur;
}

function extractPhotos(el: Record<string, unknown>): string[] {
  const urls: string[] = [];
  if (Array.isArray(el.Photos)) {
    const items: Array<{ order: number; url: string }> = [];
    let idx = 0;
    for (const p of el.Photos) {
      idx++;
      let raw: string | null = null;
      let order = idx;
      if (typeof p === "string") raw = p;
      else if (p && typeof p === "object") {
        const po = p as Record<string, unknown>;
        raw = asStr(po.location) ?? asStr(po.url);
        order = asInt(po.ordering) ?? idx;
      }
      const norm = normalizePhotoUrl(raw, false);
      if (norm) items.push({ order, url: norm });
    }
    items.sort((a, b) => a.order - b.order);
    for (const item of items) {
      if (!urls.includes(item.url)) urls.push(item.url);
    }
  }

  if (urls.length === 0) {
    const single = asStr(el.Photo) ?? asStr(el.photo);
    const norm = normalizePhotoUrl(single, true);
    if (norm) urls.push(norm);
  }
  return urls;
}

function normalizePhotoUrl(raw: string | null, appendDefaultSuffix: boolean): string | null {
  if (!raw || !raw.trim()) return null;
  let path = raw.trim();
  if (
    appendDefaultSuffix &&
    !/\.(jpg|jpeg|png|webp)(\?|$)/i.test(path) &&
    !path.includes("?")
  ) {
    path += "001.jpg";
  }
  if (/^https?:\/\//i.test(path)) return path;
  if (!path.startsWith("/")) path = "/" + path;
  return IMAGE_HOST + path;
}

function parseFormYearAndReg(formYear: string | null, rawYear: string | null): {
  year: number | null;
  registrationMonth: string | null;
} {
  let year: number | null = null;
  let registrationMonth: string | null = null;

  if (rawYear) {
    const clean = rawYear.trim();
    if (clean.length >= 6) {
      const ry = parseInt(clean.slice(0, 4), 10);
      const rm = parseInt(clean.slice(4, 6), 10);
      if (ry > 1950 && ry < 2100 && rm >= 1 && rm <= 12) {
        registrationMonth = `${String(ry).padStart(4, "0")}-${String(rm).padStart(2, "0")}`;
        year = ry;
      }
    } else if (clean.length === 4) {
      const ry4 = parseInt(clean, 10);
      if (ry4 > 1950 && ry4 < 2100) year = ry4;
    }
  }

  // FormYear always overrides manufacture year per encar-api.com rules!
  if (formYear) {
    const fy = parseInt(formYear.trim().slice(0, 4), 10);
    if (fy > 1950 && fy < 2100) year = fy;
  }

  return { year, registrationMonth };
}

function escapeRegex(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function asObj(v: unknown): Record<string, unknown> | null {
  return v && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : null;
}

function asStr(v: unknown): string | null {
  if (typeof v === "string") return v.trim() || null;
  if (typeof v === "number") return String(v);
  return null;
}

function asInt(v: unknown): number | null {
  if (typeof v === "number" && Number.isFinite(v)) return Math.trunc(v);
  if (typeof v === "string" && v.trim() !== "") {
    const n = parseInt(v.trim(), 10);
    return Number.isFinite(n) ? n : null;
  }
  return null;
}

function asNum(v: unknown): number | null {
  if (typeof v === "number" && Number.isFinite(v)) return v;
  if (typeof v === "string" && v.trim() !== "") {
    const n = parseFloat(v.trim());
    return Number.isFinite(n) ? n : null;
  }
  return null;
}
