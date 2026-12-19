using System.Diagnostics;
using System.Net;
using System.Text.Json;
using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;

namespace KoreaAuto.Infrastructure.Providers;

/// <summary>
/// Adapter for https://www.encar-api.com/ (Base URL: https://api.encar-api.com/api).
/// Auth: x-api-key header.
/// Free tier: 100 req/day, live Encar catalogue, up to 500 results/page.
/// </summary>
public class EncarApiProvider : ICarDataProvider
{
    public const string Name = "EncarApi";
    private const string DefaultBaseUrl = "https://api.encar-api.com/api";
    private const string ImageHost = "https://ci.encar.com";

    private readonly HttpClient _http;
    private readonly ISettingsService _settings;
    private readonly IConfiguration _config;
    private readonly KoreaAutoDbContext _db;
    private readonly ILogger<EncarApiProvider> _logger;

    public string ProviderName => Name;

    public EncarApiProvider(
        HttpClient http,
        ISettingsService settings,
        IConfiguration config,
        KoreaAutoDbContext db,
        ILogger<EncarApiProvider> logger)
    {
        _http = http;
        _settings = settings;
        _config = config;
        _db = db;
        _logger = logger;
    }

    private async Task<string> GetApiKeyAsync(CancellationToken ct)
    {
        var envKey = _config["CarProvider:EncarApiKey"] ?? _config["CarProvider:ApiKey"];
        if (!string.IsNullOrWhiteSpace(envKey)) return envKey.Trim();
        return (await _settings.GetValueAsync(SettingKeys.EncarApiKey, "", ct)).Trim();
    }

    private async Task<string> GetBaseUrlAsync(CancellationToken ct)
    {
        var configured = await _settings.GetValueAsync(SettingKeys.EncarApiBaseUrl, DefaultBaseUrl, ct);
        return string.IsNullOrWhiteSpace(configured) ? DefaultBaseUrl : configured.TrimEnd('/');
    }

    public async Task<bool> IsConfiguredAsync(CancellationToken ct = default)
    {
        var key = await GetApiKeyAsync(ct);
        return !string.IsNullOrWhiteSpace(key);
    }

    public async Task<ApiResult<CarSearchResultDto>> SearchCarsAsync(CarSearchQuery query, CancellationToken ct = default)
    {
        var apiKey = await GetApiKeyAsync(ct);
        if (string.IsNullOrWhiteSpace(apiKey))
        {
            return ApiResult<CarSearchResultDto>.Fail(
                "API_KEY_NOT_CONFIGURED",
                "Encar API key is not configured on the server. Obtain a free key at https://www.encar-api.com/#contact and set CarProvider__EncarApiKey or configure it in Admin Settings.",
                503);
        }

        var baseUrl = await GetBaseUrlAsync(ct);
        var qs = BuildSearchQueryString(query);
        var url = $"{baseUrl}/cars?{qs}";

        var (status, body, quotaRemaining, error) = await SendWithTelemetryAsync(url, "/cars", apiKey, ct);
        if (error != null)
        {
            return ApiResult<CarSearchResultDto>.Fail(status == 429 ? "RATE_LIMITED" : status == 401 ? "INVALID_API_KEY" : "PROVIDER_ERROR", error, status == 0 ? 503 : status);
        }

        try
        {
            var krwToUsd = await _settings.GetDecimalAsync(SettingKeys.KrwToUsdRate, 0.00072m, ct);
            var krwToEur = await _settings.GetDecimalAsync(SettingKeys.KrwToEurRate, 0.00067m, ct);
            var usdToYer = await _settings.GetDecimalAsync(SettingKeys.UsdToYerRate, 530m, ct);

            using var doc = JsonDocument.Parse(body!);
            var root = doc.RootElement;
            var total = GetInt(root, "total") ?? 0;
            var page = GetInt(root, "page") ?? query.Page;
            var count = GetInt(root, "count") ?? query.Count;

            var results = new List<CarSummaryDto>();
            if (root.TryGetProperty("results", out var arr) && arr.ValueKind == JsonValueKind.Array)
            {
                foreach (var item in arr.EnumerateArray())
                {
                    var mapped = MapSummary(item, krwToUsd, krwToEur, usdToYer);
                    if (mapped != null) results.Add(mapped);
                }
            }

            return ApiResult<CarSearchResultDto>.Ok(new CarSearchResultDto
            {
                Total = total,
                Page = page,
                Count = count,
                Results = results,
                Provider = Name,
                FromCache = false,
                LastUpdatedAt = DateTime.UtcNow,
                RemainingDailyQuota = quotaRemaining,
                Attribution = "Live listings via encar-api.com (independent source of Encar.com)"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed parsing EncarApi /cars response");
            return ApiResult<CarSearchResultDto>.Fail("PARSE_ERROR", "Unable to parse vehicle listing response from provider.", 502);
        }
    }

    public async Task<ApiResult<CarDetailDto>> GetCarByIdAsync(string externalId, string lang = "ar", CancellationToken ct = default)
    {
        var apiKey = await GetApiKeyAsync(ct);
        if (string.IsNullOrWhiteSpace(apiKey))
        {
            return ApiResult<CarDetailDto>.Fail(
                "API_KEY_NOT_CONFIGURED",
                "Encar API key is not configured on the server.",
                503);
        }

        var baseUrl = await GetBaseUrlAsync(ct);
        var url = $"{baseUrl}/car?id={Uri.EscapeDataString(externalId)}";

        var (status, body, _, error) = await SendWithTelemetryAsync(url, "/car", apiKey, ct);
        if (status == 404)
        {
            return ApiResult<CarDetailDto>.Fail("SOLD_OR_REMOVED", "This vehicle has been sold or removed from Encar.", 404);
        }
        if (error != null)
        {
            return ApiResult<CarDetailDto>.Fail(status == 429 ? "RATE_LIMITED" : status == 401 ? "INVALID_API_KEY" : "PROVIDER_ERROR", error, status == 0 ? 503 : status);
        }

        try
        {
            var krwToUsd = await _settings.GetDecimalAsync(SettingKeys.KrwToUsdRate, 0.00072m, ct);
            var krwToEur = await _settings.GetDecimalAsync(SettingKeys.KrwToEurRate, 0.00067m, ct);
            var usdToYer = await _settings.GetDecimalAsync(SettingKeys.UsdToYerRate, 530m, ct);

            using var doc = JsonDocument.Parse(body!);
            var root = doc.RootElement;
            if (root.TryGetProperty("car", out var carProp) && carProp.ValueKind == JsonValueKind.Object)
                root = carProp;

            var detail = MapDetail(root, krwToUsd, krwToEur, usdToYer, externalId);
            return ApiResult<CarDetailDto>.Ok(detail);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed parsing EncarApi /car response for {Id}", externalId);
            return ApiResult<CarDetailDto>.Fail("PARSE_ERROR", "Unable to parse vehicle detail response from provider.", 502);
        }
    }

    public async Task<ApiResult<CarCountResultDto>> CountCarsAsync(CarSearchQuery query, CancellationToken ct = default)
    {
        var apiKey = await GetApiKeyAsync(ct);
        if (string.IsNullOrWhiteSpace(apiKey))
        {
            return ApiResult<CarCountResultDto>.Fail("API_KEY_NOT_CONFIGURED", "Encar API key is not configured on the server.", 503);
        }

        var baseUrl = await GetBaseUrlAsync(ct);
        var qs = BuildSearchQueryString(query, includePaging: false);
        var url = string.IsNullOrWhiteSpace(qs) ? $"{baseUrl}/count" : $"{baseUrl}/count?{qs}";

        var (status, body, _, error) = await SendWithTelemetryAsync(url, "/count", apiKey, ct);
        if (error != null)
        {
            return ApiResult<CarCountResultDto>.Fail(status == 429 ? "RATE_LIMITED" : "PROVIDER_ERROR", error, status == 0 ? 503 : status);
        }

        try
        {
            using var doc = JsonDocument.Parse(body!);
            var root = doc.RootElement;
            var total = GetInt(root, "count") ?? GetInt(root, "total") ?? 0;
            return ApiResult<CarCountResultDto>.Ok(new CarCountResultDto
            {
                Total = total,
                Provider = Name,
                FromCache = false,
                LastUpdatedAt = DateTime.UtcNow
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed parsing EncarApi /count response");
            return ApiResult<CarCountResultDto>.Fail("PARSE_ERROR", "Unable to parse count response from provider.", 502);
        }
    }

    public async Task<ApiResult<string>> TestConnectionAsync(CancellationToken ct = default)
    {
        var count = await CountCarsAsync(new CarSearchQuery(), ct);
        if (!count.Success) return ApiResult<string>.Fail(count.ErrorCode ?? "PROVIDER_ERROR", count.Message ?? "Connection failed", count.HttpStatus);
        return ApiResult<string>.Ok($"Connected to encar-api.com successfully. Live listings count: {count.Data!.Total:N0}");
    }

    private async Task<(int Status, string? Body, int? Remaining, string? Error)> SendWithTelemetryAsync(
        string url, string endpoint, string apiKey, CancellationToken ct)
    {
        var sw = Stopwatch.StartNew();
        int statusCode = 0;
        int? limit = null;
        int? remaining = null;
        string? reset = null;
        string? errMsg = null;

        try
        {
            using var req = new HttpRequestMessage(HttpMethod.Get, url);
            req.Headers.TryAddWithoutValidation("x-api-key", apiKey);
            req.Headers.TryAddWithoutValidation("Accept", "application/json");

            using var resp = await _http.SendAsync(req, ct);
            statusCode = (int)resp.StatusCode;

            limit = TryParseHeaderInt(resp, "X-RateLimit-Limit");
            remaining = TryParseHeaderInt(resp, "X-RateLimit-Remaining");
            if (resp.Headers.TryGetValues("X-RateLimit-Reset", out var vals))
                reset = vals.FirstOrDefault();

            var body = await resp.Content.ReadAsStringAsync(ct);

            if (resp.StatusCode == HttpStatusCode.Unauthorized)
                errMsg = "Invalid or unauthorized API key for encar-api.com.";
            else if (resp.StatusCode == HttpStatusCode.TooManyRequests)
                errMsg = "Daily rate limit exceeded on encar-api.com (100/day on free plan).";
            else if (resp.StatusCode == HttpStatusCode.NotFound)
                errMsg = "SOLD_OR_REMOVED";
            else if (!resp.IsSuccessStatusCode)
                errMsg = $"Provider returned HTTP {statusCode}.";

            return (statusCode, body, remaining, errMsg);
        }
        catch (TaskCanceledException)
        {
            errMsg = "Request to encar-api.com timed out.";
            return (503, null, null, errMsg);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "HTTP error calling encar-api.com {Endpoint}", endpoint);
            errMsg = "Could not reach encar-api.com upstream service.";
            return (503, null, null, errMsg);
        }
        finally
        {
            sw.Stop();
            try
            {
                _db.ProviderQuotaLogs.Add(new ProviderQuotaLog
                {
                    Provider = Name,
                    Endpoint = endpoint,
                    HttpStatus = statusCode,
                    RateLimitLimit = limit,
                    RateLimitRemaining = remaining,
                    RateLimitReset = reset,
                    DurationMs = (int)sw.ElapsedMilliseconds,
                    ErrorMessage = errMsg,
                    CreatedAt = DateTime.UtcNow
                });
                await _db.SaveChangesAsync(CancellationToken.None);
            }
            catch (Exception logEx)
            {
                _logger.LogWarning(logEx, "Could not persist ProviderQuotaLog");
            }
        }
    }

    public static string BuildSearchQueryString(CarSearchQuery query, bool includePaging = true)
    {
        var pairs = new List<string>();
        void Add(string k, string? v)
        {
            if (!string.IsNullOrWhiteSpace(v))
                pairs.Add($"{Uri.EscapeDataString(k)}={Uri.EscapeDataString(v.Trim())}");
        }

        Add("manufacturer", query.Manufacturer);
        Add("model", query.Model);
        Add("q", query.Q);
        Add("fuel", NormalizeFuel(query.Fuel));
        Add("transmission", query.Transmission?.ToLowerInvariant());
        Add("color", query.Color);
        if (query.Seats.HasValue) Add("seats", query.Seats.Value.ToString());
        if (query.YearFrom.HasValue) Add("yearFrom", query.YearFrom.Value.ToString());
        if (query.YearTo.HasValue) Add("yearTo", query.YearTo.Value.ToString());
        if (query.MileageFrom.HasValue) Add("mileageFrom", query.MileageFrom.Value.ToString());
        if (query.MileageTo.HasValue) Add("mileageTo", query.MileageTo.Value.ToString());
        if (query.PriceFromEur.HasValue) Add("priceFrom", ((int)Math.Floor(query.PriceFromEur.Value)).ToString());
        if (query.PriceToEur.HasValue) Add("priceTo", ((int)Math.Ceiling(query.PriceToEur.Value)).ToString());

        if (query.Sort == "priceAsc" || query.Sort == "priceDesc")
            Add("sort", query.Sort);

        if (includePaging)
        {
            var page = Math.Max(0, query.Page);
            var count = Math.Clamp(query.Count, 1, 500);
            Add("page", page.ToString());
            Add("count", count.ToString());
        }

        return string.Join("&", pairs);
    }

    private static string? NormalizeFuel(string? fuel)
    {
        if (string.IsNullOrWhiteSpace(fuel)) return null;
        return fuel.Trim().ToLowerInvariant() switch
        {
            "petrol" or "gasoline" or "benzin" => "gasoline",
            "diesel" => "diesel",
            "hybrid" => "hybrid",
            "electric" or "ev" => "electric",
            "lpg" => "lpg",
            _ => fuel.Trim().ToLowerInvariant()
        };
    }

    public static CarSummaryDto? MapSummary(JsonElement el, decimal krwToUsd, decimal krwToEur, decimal usdToYer)
    {
        var id = GetString(el, "Id") ?? GetString(el, "id");
        if (string.IsNullOrWhiteSpace(id)) return null;

        // Read translated English block first, fall back to Korean source fields
        JsonElement? enBlock = null;
        if (el.TryGetProperty("en", out var en) && en.ValueKind == JsonValueKind.Object)
            enBlock = en;

        var brandKo = GetString(el, "Manufacturer");
        var modelKo = GetString(el, "Model");
        var badgeKo = GetString(el, "Badge");
        var fuelKo = GetString(el, "FuelType");

        var brand = (enBlock.HasValue ? GetString(enBlock.Value, "manufacturer") : null) ?? brandKo ?? string.Empty;
        var modelGroup = enBlock.HasValue ? GetString(enBlock.Value, "modelGroup") : null;
        var model = (enBlock.HasValue ? GetString(enBlock.Value, "model") : null) ?? modelKo ?? string.Empty;
        var badge = (enBlock.HasValue ? GetString(enBlock.Value, "badge") : null) ?? badgeKo;
        var badgeDetail = enBlock.HasValue ? GetString(enBlock.Value, "badgeDetail") : null;
        if (!string.IsNullOrWhiteSpace(badgeDetail))
            badge = string.IsNullOrWhiteSpace(badge) ? badgeDetail : $"{badge} {badgeDetail}";
        var fuel = (enBlock.HasValue ? GetString(enBlock.Value, "fuelType") : null) ?? fuelKo;
        var enTitle = enBlock.HasValue ? GetString(enBlock.Value, "title") : null;
        var enRegion = enBlock.HasValue ? GetString(enBlock.Value, "region") : null;
        var enColor = enBlock.HasValue ? GetString(enBlock.Value, "color") : null;
        var enTransmission = enBlock.HasValue ? GetString(enBlock.Value, "transmission") : null;
        var enBody = enBlock.HasValue ? GetString(enBlock.Value, "body") : null;

        // IMPORTANT per encar-api.com docs: Price is in units of 10,000 KRW!
        var rawPriceUnit = GetDecimal(el, "Price") ?? GetDecimal(el, "price");
        long? priceKrw = rawPriceUnit.HasValue ? (long)Math.Round(rawPriceUnit.Value * 10_000m) : null;
        var priceEur = GetDecimal(el, "priceEur") ?? CurrencyConverter.KrwToEur(priceKrw, krwToEur);
        var priceUsd = CurrencyConverter.KrwToUsd(priceKrw, krwToUsd);
        var priceYer = CurrencyConverter.UsdToYer(priceUsd, usdToYer);

        // Year is YYYYMM (e.g. 201902), FormYear holds plain "2019"
        var yearRaw = GetString(el, "Year");
        var formYear = GetString(el, "FormYear");
        int? year = ParseYear(formYear, yearRaw);

        var photos = ExtractPhotoUrls(el);
        var titleParts = new[] { brand, model, badge }.Where(s => !string.IsNullOrWhiteSpace(s));
        var title = !string.IsNullOrWhiteSpace(enTitle) ? enTitle! : string.Join(" ", titleParts).Trim();

        CarPriceDropDto? priceDrop = null;
        if (el.TryGetProperty("priceDrop", out var pd) && pd.ValueKind == JsonValueKind.Object)
        {
            var prevUnit = GetDecimal(pd, "previousPrice");
            var prevKrw = prevUnit.HasValue ? (long)Math.Round(prevUnit.Value * 10_000m) : (long?)null;
            DateTime? droppedAt = null;
            if (DateTime.TryParse(GetString(pd, "droppedAt"), out var dt)) droppedAt = dt.ToUniversalTime();
            priceDrop = new CarPriceDropDto
            {
                PreviousPriceKrw = prevKrw,
                PreviousPriceEur = CurrencyConverter.KrwToEur(prevKrw, krwToEur),
                DroppedAt = droppedAt
            };
        }

        var rawCc = GetInt(el, "displacementCc") ?? GetInt(el, "Displacement") ?? GetInt(el, "engineCc") ?? GetInt(el, "displacement");

        return new CarSummaryDto
        {
            Id = id,
            Provider = Name,
            Title = string.IsNullOrWhiteSpace(title) ? $"Vehicle #{id}" : title,
            Brand = brand,
            BrandKo = brandKo,
            ModelGroup = modelGroup,
            Model = model,
            ModelKo = modelKo,
            Badge = badge,
            BadgeKo = badgeKo,
            Year = year,
            YearMonthRaw = yearRaw,
            PriceKrw = priceKrw,
            PriceEur = priceEur,
            PriceUsd = priceUsd,
            PriceYer = priceYer,
            MileageKm = GetInt(el, "Mileage") ?? GetInt(el, "mileage"),
            FuelType = fuel,
            FuelTypeKo = fuelKo,
            Transmission = enTransmission ?? GetString(el, "Transmission") ?? GetString(el, "transmission"),
            BodyType = enBody ?? GetString(el, "BodyType") ?? GetString(el, "bodyType"),
            Color = enColor ?? GetString(el, "Color") ?? GetString(el, "color"),
            Drivetrain = GetString(el, "Drivetrain") ?? GetString(el, "drivetrain"),
            EngineCc = rawCc is > 0 ? rawCc : null,
            PowerPs = GetInt(el, "powerPs"),
            PowerKw = GetInt(el, "powerKw"),
            Region = enRegion ?? GetString(el, "OfficeCityState") ?? GetString(el, "region"),
            ThumbnailUrl = photos.FirstOrDefault(),
            Photos = photos,
            ListingUrl = $"https://fem.encar.com/cars/detail/{id}",
            PriceDrop = priceDrop,
            LastUpdatedAt = DateTime.UtcNow
        };
    }

    public static CarDetailDto MapDetail(JsonElement el, decimal krwToUsd, decimal krwToEur, decimal usdToYer, string fallbackId)
    {
        var summary = MapSummary(el, krwToUsd, krwToEur, usdToYer) ?? new CarSummaryDto { Id = fallbackId, Provider = Name };
        JsonElement? enBlock = el.TryGetProperty("en", out var en) && en.ValueKind == JsonValueKind.Object ? en : null;

        DateTime? postedAt = null;
        if (DateTime.TryParse(GetString(el, "postedAt"), out var pdt)) postedAt = pdt.ToUniversalTime();

        var detail = new CarDetailDto
        {
            Id = summary.Id,
            Provider = Name,
            Title = summary.Title,
            Brand = summary.Brand,
            BrandKo = summary.BrandKo,
            ModelGroup = summary.ModelGroup,
            Model = summary.Model,
            ModelKo = summary.ModelKo,
            Badge = summary.Badge,
            BadgeKo = summary.BadgeKo,
            Year = summary.Year,
            YearMonthRaw = summary.YearMonthRaw,
            PriceKrw = summary.PriceKrw,
            PriceEur = summary.PriceEur,
            PriceUsd = summary.PriceUsd,
            PriceYer = summary.PriceYer,
            MileageKm = summary.MileageKm,
            FuelType = summary.FuelType,
            FuelTypeKo = summary.FuelTypeKo,
            Transmission = summary.Transmission,
            BodyType = summary.BodyType,
            Color = summary.Color,
            Drivetrain = summary.Drivetrain,
            EngineCc = summary.EngineCc,
            PowerPs = summary.PowerPs,
            PowerKw = summary.PowerKw,
            Region = summary.Region,
            ThumbnailUrl = summary.ThumbnailUrl,
            Photos = summary.Photos,
            ListingUrl = summary.ListingUrl,
            PriceDrop = summary.PriceDrop,
            ListedAt = postedAt,
            LastUpdatedAt = DateTime.UtcNow,
            IsAvailable = GetBool(el, "available") ?? true,
            SellType = enBlock.HasValue ? GetString(enBlock.Value, "sellType") : GetString(el, "SellType"),
            InteriorColor = enBlock.HasValue ? GetString(enBlock.Value, "seatColor") : null,
            DataSourceAttribution = "encar-api.com (Encar.com live data)"
        };

        if (el.TryGetProperty("details", out var d) && d.ValueKind == JsonValueKind.Object)
        {
            detail.Seats = GetInt(d, "seats");
            detail.InteriorColor ??= GetString(d, "seatColor") ?? GetString(d, "interiorColor");
            var disp = GetInt(d, "displacement") ?? GetInt(d, "engineCc");
            if (detail.EngineCc == null && disp is > 0 && !string.Equals(detail.FuelType, "Electric", StringComparison.OrdinalIgnoreCase))
                detail.EngineCc = disp;
            detail.Transmission ??= GetString(d, "transmission");
            detail.Color ??= GetString(d, "color");
            detail.Drivetrain ??= GetString(d, "drive") ?? GetString(d, "drivetrain");
            detail.BodyType ??= GetString(d, "body") ?? GetString(d, "bodyType");
            detail.Vin = GetString(d, "vin");
            detail.SellType ??= GetString(d, "sellType");
            detail.DealerName = GetString(d, "dealerName");

            foreach (var prop in d.EnumerateObject())
            {
                if (prop.Value.ValueKind is JsonValueKind.String or JsonValueKind.Number or JsonValueKind.True or JsonValueKind.False)
                    detail.RawSpecs[prop.Name] = prop.Value.ToString();
            }
            if (el.TryGetProperty("warranty", out var w) && w.ValueKind == JsonValueKind.Object)
                detail.RawSpecs["warranty"] = w.ToString();
        }

        if (el.TryGetProperty("liens", out var liens) && liens.ValueKind == JsonValueKind.Object)
        {
            var seizures = GetInt(liens, "seizures");
            var pledges = GetInt(liens, "pledges");
            if (seizures.HasValue) detail.RawSpecs["liens_seizures"] = seizures.Value;
            if (pledges.HasValue) detail.RawSpecs["liens_pledges"] = pledges.Value;
        }

        // Root-level options[] array from live encar-api.com /car response: { code, name, nameDe, nameEn }
        if (el.TryGetProperty("options", out var rootOpts) && rootOpts.ValueKind == JsonValueKind.Array)
        {
            foreach (var o in rootOpts.EnumerateArray())
            {
                string? label = o.ValueKind switch
                {
                    JsonValueKind.String => o.GetString(),
                    JsonValueKind.Object => GetString(o, "nameEn") ?? GetString(o, "name"),
                    _ => null
                };
                if (!string.IsNullOrWhiteSpace(label) && !detail.Options.Contains(label!))
                    detail.Options.Add(label!);
            }
        }

        var inspDto = new CarInspectionDto();
        var hasInspData = false;

        if (el.TryGetProperty("inspection", out var insp) && insp.ValueKind == JsonValueKind.Object)
        {
            var accident = GetBool(insp, "accident");
            var simpleRepair = GetBool(insp, "simpleRepair");
            if (accident.HasValue)
            {
                inspDto.AccidentFree = !accident.Value;
                detail.AccidentFree = !accident.Value;
                hasInspData = true;
            }
            if (simpleRepair.HasValue)
            {
                inspDto.Details["simpleRepair"] = simpleRepair.Value ? "Yes" : "No";
                hasInspData = true;
            }
        }

        if (el.TryGetProperty("history", out var hist) && hist.ValueKind == JsonValueKind.Object)
        {
            hasInspData = true;
            var ownAcc = GetInt(hist, "ownAccidents");
            var otherAcc = GetInt(hist, "otherAccidents");
            inspDto.OwnDamageCount = ownAcc;
            var ownCost = GetDecimal(hist, "ownAccidentCost");
            if (ownCost.HasValue) inspDto.OwnDamageCostKrw = (long)Math.Round(ownCost.Value);
            inspDto.OwnerChanges = GetInt(hist, "ownerChanges");
            if (ownAcc.HasValue || otherAcc.HasValue)
                inspDto.AccidentsCount = (ownAcc ?? 0) + (otherAcc ?? 0);

            var notes = new List<string>();
            if (GetInt(hist, "totalLoss") is > 0) notes.Add("Total loss record");
            if (GetInt(hist, "floodTotalLoss") is > 0 || GetInt(hist, "floodPartialLoss") is > 0) notes.Add("Flood record");
            if (GetInt(hist, "theft") is > 0) notes.Add("Theft record");
            if (GetBool(hist, "usedAsRental") == true) notes.Add("Previously used as rental");
            if (GetBool(hist, "usedCommercially") == true) notes.Add("Previously used commercially");
            if (GetString(hist, "firstRegistration") is string fr && !string.IsNullOrWhiteSpace(fr))
                inspDto.Details["firstRegistration"] = fr;
            if (notes.Count > 0) inspDto.Summary = string.Join(" • ", notes);
        }

        if (hasInspData) detail.Inspection = inspDto;

        return detail;
    }

    private static List<string> ExtractPhotoUrls(JsonElement el)
    {
        var urls = new List<string>();
        if (el.TryGetProperty("Photos", out var photosArr) && photosArr.ValueKind == JsonValueKind.Array)
        {
            foreach (var p in photosArr.EnumerateArray())
            {
                string? raw = p.ValueKind == JsonValueKind.String ? p.GetString() :
                    (p.ValueKind == JsonValueKind.Object ? GetString(p, "location") ?? GetString(p, "url") : null);
                var normalized = NormalizePhotoUrl(raw, appendDefaultSuffix: false);
                if (!string.IsNullOrWhiteSpace(normalized) && !urls.Contains(normalized))
                    urls.Add(normalized);
            }
        }

        if (urls.Count == 0)
        {
            var single = GetString(el, "Photo") ?? GetString(el, "photo");
            var normalized = NormalizePhotoUrl(single, appendDefaultSuffix: true);
            if (!string.IsNullOrWhiteSpace(normalized)) urls.Add(normalized);
        }

        return urls;
    }

    private static string? NormalizePhotoUrl(string? raw, bool appendDefaultSuffix)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var path = raw.Trim();
        if (appendDefaultSuffix && !path.EndsWith(".jpg", StringComparison.OrdinalIgnoreCase) &&
            !path.EndsWith(".jpeg", StringComparison.OrdinalIgnoreCase) &&
            !path.EndsWith(".png", StringComparison.OrdinalIgnoreCase) &&
            !path.EndsWith(".webp", StringComparison.OrdinalIgnoreCase) &&
            !path.Contains('?'))
        {
            path += "001.jpg";
        }
        if (path.StartsWith("http://", StringComparison.OrdinalIgnoreCase) ||
            path.StartsWith("https://", StringComparison.OrdinalIgnoreCase))
            return path;
        if (!path.StartsWith('/')) path = "/" + path;
        return ImageHost + path;
    }

    private static int? ParseYear(string? formYear, string? rawYear)
    {
        if (!string.IsNullOrWhiteSpace(formYear) && int.TryParse(formYear.Trim()[..Math.Min(4, formYear.Trim().Length)], out var fy) && fy > 1950)
            return fy;
        if (!string.IsNullOrWhiteSpace(rawYear) && rawYear.Trim().Length >= 4 && int.TryParse(rawYear.Trim()[..4], out var ry) && ry > 1950)
            return ry;
        return null;
    }

    private static int? TryParseHeaderInt(HttpResponseMessage resp, string name)
    {
        if (resp.Headers.TryGetValues(name, out var vals) && int.TryParse(vals.FirstOrDefault(), out var n))
            return n;
        return null;
    }

    private static string? GetString(JsonElement el, string prop)
    {
        if (!el.TryGetProperty(prop, out var v)) return null;
        return v.ValueKind switch
        {
            JsonValueKind.String => v.GetString(),
            JsonValueKind.Number => v.ToString(),
            _ => null
        };
    }

    private static int? GetInt(JsonElement el, string prop)
    {
        if (!el.TryGetProperty(prop, out var v)) return null;
        if (v.ValueKind == JsonValueKind.Number && v.TryGetInt32(out var i)) return i;
        if (v.ValueKind == JsonValueKind.String && int.TryParse(v.GetString(), out var si)) return si;
        return null;
    }

    private static decimal? GetDecimal(JsonElement el, string prop)
    {
        if (!el.TryGetProperty(prop, out var v)) return null;
        if (v.ValueKind == JsonValueKind.Number && v.TryGetDecimal(out var d)) return d;
        if (v.ValueKind == JsonValueKind.String && decimal.TryParse(v.GetString(), out var sd)) return sd;
        return null;
    }

    private static bool? GetBool(JsonElement el, string prop)
    {
        if (!el.TryGetProperty(prop, out var v)) return null;
        if (v.ValueKind == JsonValueKind.True) return true;
        if (v.ValueKind == JsonValueKind.False) return false;
        return null;
    }
}
