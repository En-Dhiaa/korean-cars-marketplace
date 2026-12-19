using System.Diagnostics;
using System.Net;
using System.Net.Http.Headers;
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
/// Backup pluggable adapter for https://encardata.com/ (OpenAPI 3.1: https://api.encardata.com/v1).
/// Auth: Authorization: Bearer <key>.
/// Free tier: 500 req/day, listings >= 7 days old, attribution required.
/// </summary>
public class EncarDataProvider : ICarDataProvider
{
    public const string Name = "EncarData";
    private const string DefaultBaseUrl = "https://api.encardata.com/v1";

    private readonly HttpClient _http;
    private readonly ISettingsService _settings;
    private readonly IConfiguration _config;
    private readonly KoreaAutoDbContext _db;
    private readonly ILogger<EncarDataProvider> _logger;

    public string ProviderName => Name;

    public EncarDataProvider(
        HttpClient http,
        ISettingsService settings,
        IConfiguration config,
        KoreaAutoDbContext db,
        ILogger<EncarDataProvider> logger)
    {
        _http = http;
        _settings = settings;
        _config = config;
        _db = db;
        _logger = logger;
    }

    private async Task<string> GetApiKeyAsync(CancellationToken ct)
    {
        var envKey = _config["CarProvider:EncarDataApiKey"];
        if (!string.IsNullOrWhiteSpace(envKey)) return envKey.Trim();
        return (await _settings.GetValueAsync(SettingKeys.EncarDataApiKey, "", ct)).Trim();
    }

    private async Task<string> GetBaseUrlAsync(CancellationToken ct)
    {
        var configured = await _settings.GetValueAsync(SettingKeys.EncarDataBaseUrl, DefaultBaseUrl, ct);
        return string.IsNullOrWhiteSpace(configured) ? DefaultBaseUrl : configured.TrimEnd('/');
    }

    public async Task<bool> IsConfiguredAsync(CancellationToken ct = default)
        => !string.IsNullOrWhiteSpace(await GetApiKeyAsync(ct));

    public async Task<ApiResult<CarSearchResultDto>> SearchCarsAsync(CarSearchQuery query, CancellationToken ct = default)
    {
        var apiKey = await GetApiKeyAsync(ct);
        if (string.IsNullOrWhiteSpace(apiKey))
            return ApiResult<CarSearchResultDto>.Fail("API_KEY_NOT_CONFIGURED", "encardata.com API key is not configured.", 503);

        var baseUrl = await GetBaseUrlAsync(ct);
        var qs = BuildQueryString(query);
        var url = $"{baseUrl}/cars?{qs}";
        var (status, body, quotaRemaining, error) = await SendWithTelemetryAsync(url, "/cars", apiKey, ct);
        if (error != null)
            return ApiResult<CarSearchResultDto>.Fail(status == 429 ? "RATE_LIMITED" : "PROVIDER_ERROR", error, status == 0 ? 503 : status);

        try
        {
            var krwToUsd = await _settings.GetDecimalAsync(SettingKeys.KrwToUsdRate, 0.00072m, ct);
            var krwToEur = await _settings.GetDecimalAsync(SettingKeys.KrwToEurRate, 0.00067m, ct);
            var usdToYer = await _settings.GetDecimalAsync(SettingKeys.UsdToYerRate, 530m, ct);

            using var doc = JsonDocument.Parse(body!);
            var root = doc.RootElement;
            var results = new List<CarSummaryDto>();
            if (root.TryGetProperty("data", out var data) && data.ValueKind == JsonValueKind.Array)
            {
                foreach (var el in data.EnumerateArray())
                    results.Add(MapSummary(el, krwToUsd, krwToEur, usdToYer));
            }
            var total = results.Count;
            if (root.TryGetProperty("meta", out var meta) && meta.TryGetProperty("total", out var totEl) && totEl.TryGetInt32(out var t))
                total = t;

            return ApiResult<CarSearchResultDto>.Ok(new CarSearchResultDto
            {
                Total = total,
                Page = query.Page,
                Count = query.Count,
                Results = results,
                Provider = Name,
                FromCache = false,
                LastUpdatedAt = DateTime.UtcNow,
                RemainingDailyQuota = quotaRemaining,
                Attribution = "Data provided by encardata.com"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed parsing encardata /cars");
            return ApiResult<CarSearchResultDto>.Fail("PARSE_ERROR", "Unable to parse encardata.com response.", 502);
        }
    }

    public async Task<ApiResult<CarDetailDto>> GetCarByIdAsync(string externalId, string lang = "ar", CancellationToken ct = default)
    {
        var apiKey = await GetApiKeyAsync(ct);
        if (string.IsNullOrWhiteSpace(apiKey))
            return ApiResult<CarDetailDto>.Fail("API_KEY_NOT_CONFIGURED", "encardata.com API key is not configured.", 503);

        var baseUrl = await GetBaseUrlAsync(ct);
        var url = $"{baseUrl}/cars/{Uri.EscapeDataString(externalId)}";
        var (status, body, _, error) = await SendWithTelemetryAsync(url, "/cars/{id}", apiKey, ct);
        if (status == 404)
            return ApiResult<CarDetailDto>.Fail("SOLD_OR_REMOVED", "This vehicle is no longer listed.", 404);
        if (error != null)
            return ApiResult<CarDetailDto>.Fail(status == 429 ? "RATE_LIMITED" : "PROVIDER_ERROR", error, status == 0 ? 503 : status);

        try
        {
            var krwToUsd = await _settings.GetDecimalAsync(SettingKeys.KrwToUsdRate, 0.00072m, ct);
            var krwToEur = await _settings.GetDecimalAsync(SettingKeys.KrwToEurRate, 0.00067m, ct);
            var usdToYer = await _settings.GetDecimalAsync(SettingKeys.UsdToYerRate, 530m, ct);

            using var doc = JsonDocument.Parse(body!);
            var root = doc.RootElement.TryGetProperty("data", out var d) ? d : doc.RootElement;
            var s = MapSummary(root, krwToUsd, krwToEur, usdToYer);

            var detail = new CarDetailDto
            {
                Id = s.Id,
                Provider = Name,
                Title = s.Title,
                Brand = s.Brand,
                Model = s.Model,
                Year = s.Year,
                PriceKrw = s.PriceKrw,
                PriceEur = s.PriceEur,
                PriceUsd = s.PriceUsd,
                PriceYer = s.PriceYer,
                MileageKm = s.MileageKm,
                FuelType = s.FuelType,
                Transmission = s.Transmission,
                AccidentFree = s.AccidentFree,
                ThumbnailUrl = s.ThumbnailUrl,
                Photos = s.Photos,
                ListingUrl = s.ListingUrl,
                LastUpdatedAt = s.LastUpdatedAt,
                DataSourceAttribution = "Data provided by encardata.com",
                IsAvailable = true
            };

            if (root.TryGetProperty("insurance", out var ins) && ins.ValueKind == JsonValueKind.Object)
            {
                long? ownDamageCost = null;
                int? ownDamageCount = null;
                if (ins.TryGetProperty("own_damage", out var od) && od.ValueKind == JsonValueKind.Object)
                {
                    ownDamageCount = GetInt(od, "count");
                    ownDamageCost = GetLong(od, "cost_krw");
                }
                detail.Inspection = new CarInspectionDto
                {
                    AccidentFree = detail.AccidentFree,
                    OwnerChanges = GetInt(ins, "owner_changes"),
                    AccidentsCount = GetInt(ins, "accidents_count"),
                    OwnDamageCount = ownDamageCount,
                    OwnDamageCostKrw = ownDamageCost
                };
            }

            return ApiResult<CarDetailDto>.Ok(detail);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed parsing encardata /cars/{Id}", externalId);
            return ApiResult<CarDetailDto>.Fail("PARSE_ERROR", "Unable to parse encardata.com car detail response.", 502);
        }
    }

    public async Task<ApiResult<CarCountResultDto>> CountCarsAsync(CarSearchQuery query, CancellationToken ct = default)
    {
        var clone = new CarSearchQuery
        {
            Q = query.Q, Manufacturer = query.Manufacturer, YearFrom = query.YearFrom, YearTo = query.YearTo,
            Fuel = query.Fuel, Transmission = query.Transmission, PriceToEur = query.PriceToEur, MileageTo = query.MileageTo,
            Page = 0, Count = 1
        };
        var res = await SearchCarsAsync(clone, ct);
        if (!res.Success) return ApiResult<CarCountResultDto>.Fail(res.ErrorCode!, res.Message!, res.HttpStatus);
        return ApiResult<CarCountResultDto>.Ok(new CarCountResultDto
        {
            Total = res.Data!.Total,
            Provider = Name,
            FromCache = false,
            LastUpdatedAt = DateTime.UtcNow
        });
    }

    public async Task<ApiResult<string>> TestConnectionAsync(CancellationToken ct = default)
    {
        var apiKey = await GetApiKeyAsync(ct);
        if (string.IsNullOrWhiteSpace(apiKey))
            return ApiResult<string>.Fail("API_KEY_NOT_CONFIGURED", "encardata.com API key is not configured.", 503);

        var baseUrl = await GetBaseUrlAsync(ct);
        var (status, _, remaining, error) = await SendWithTelemetryAsync($"{baseUrl}/me", "/me", apiKey, ct);
        if (error != null) return ApiResult<string>.Fail("PROVIDER_ERROR", error, status == 0 ? 503 : status);
        return ApiResult<string>.Ok($"Connected to encardata.com successfully. Remaining daily quota: {remaining?.ToString() ?? "unknown"}");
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
            req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);
            req.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));

            using var resp = await _http.SendAsync(req, ct);
            statusCode = (int)resp.StatusCode;
            if (resp.Headers.TryGetValues("X-Quota-Limit", out var ql) && int.TryParse(ql.FirstOrDefault(), out var l)) limit = l;
            if (resp.Headers.TryGetValues("X-Quota-Remaining", out var qr) && int.TryParse(qr.FirstOrDefault(), out var r)) remaining = r;
            if (resp.Headers.TryGetValues("X-Quota-Reset", out var qrs)) reset = qrs.FirstOrDefault();

            var body = await resp.Content.ReadAsStringAsync(ct);
            if (resp.StatusCode == HttpStatusCode.Unauthorized) errMsg = "Invalid API key for encardata.com.";
            else if (resp.StatusCode == HttpStatusCode.TooManyRequests) errMsg = "Daily quota or burst limit exceeded on encardata.com.";
            else if (resp.StatusCode == HttpStatusCode.NotFound) errMsg = "SOLD_OR_REMOVED";
            else if (!resp.IsSuccessStatusCode) errMsg = $"encardata.com returned HTTP {statusCode}.";

            return (statusCode, body, remaining, errMsg);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "HTTP error calling encardata.com {Endpoint}", endpoint);
            errMsg = "Could not reach encardata.com.";
            return (503, null, null, errMsg);
        }
        finally
        {
            sw.Stop();
            try
            {
                _db.ProviderQuotaLogs.Add(new ProviderQuotaLog
                {
                    Provider = Name, Endpoint = endpoint, HttpStatus = statusCode,
                    RateLimitLimit = limit, RateLimitRemaining = remaining, RateLimitReset = reset,
                    DurationMs = (int)sw.ElapsedMilliseconds, ErrorMessage = errMsg, CreatedAt = DateTime.UtcNow
                });
                await _db.SaveChangesAsync(CancellationToken.None);
            }
            catch { }
        }
    }

    private static string BuildQueryString(CarSearchQuery q)
    {
        var p = new List<string>();
        void Add(string k, string? v)
        {
            if (!string.IsNullOrWhiteSpace(v)) p.Add($"{Uri.EscapeDataString(k)}={Uri.EscapeDataString(v)}");
        }
        Add("q", q.Q);
        if (q.YearFrom.HasValue) Add("year_from", q.YearFrom.Value.ToString());
        if (q.YearTo.HasValue) Add("year_to", q.YearTo.Value.ToString());
        if (q.MileageTo.HasValue) Add("mileage_to", q.MileageTo.Value.ToString());
        if (q.PriceToEur.HasValue) Add("price_eur_to", ((int)q.PriceToEur.Value).ToString());
        Add("fuel", q.Fuel);
        Add("transmission", q.Transmission);
        Add("sort", q.Sort switch { "priceAsc" => "price_asc", "priceDesc" => "price_desc", _ => "newest" });
        Add("page", (Math.Max(0, q.Page) + 1).ToString());
        Add("limit", Math.Clamp(q.Count, 1, 100).ToString());
        return string.Join("&", p);
    }

    private static CarSummaryDto MapSummary(JsonElement el, decimal krwToUsd, decimal krwToEur, decimal usdToYer)
    {
        var id = GetString(el, "id") ?? string.Empty;
        var encarId = GetString(el, "encar_id") ?? id;
        var title = GetString(el, "title") ?? $"Vehicle #{encarId}";
        var parts = title.Split(' ', StringSplitOptions.RemoveEmptyEntries);
        var brand = parts.Length > 0 ? parts[0] : "";
        var model = parts.Length > 1 ? parts[1] : title;

        long? priceKrw = null;
        decimal? priceEur = null;
        if (el.TryGetProperty("price", out var pr) && pr.ValueKind == JsonValueKind.Object)
        {
            priceKrw = GetLong(pr, "krw");
            priceEur = GetDecimal(pr, "eur");
        }
        priceEur ??= CurrencyConverter.KrwToEur(priceKrw, krwToEur);
        var priceUsd = CurrencyConverter.KrwToUsd(priceKrw, krwToUsd);
        var priceYer = CurrencyConverter.UsdToYer(priceUsd, usdToYer);

        var photos = new List<string>();
        if (el.TryGetProperty("images", out var imgs) && imgs.ValueKind == JsonValueKind.Object &&
            imgs.TryGetProperty("hd", out var hd) && hd.ValueKind == JsonValueKind.Array)
        {
            foreach (var h in hd.EnumerateArray())
            {
                if (h.ValueKind == JsonValueKind.String && !string.IsNullOrWhiteSpace(h.GetString()))
                    photos.Add(h.GetString()!);
            }
        }

        DateTime? updatedAt = null;
        if (DateTime.TryParse(GetString(el, "updated_at"), out var udt)) updatedAt = udt.ToUniversalTime();

        return new CarSummaryDto
        {
            Id = id,
            Provider = Name,
            Title = title,
            Brand = brand,
            Model = model,
            Year = GetInt(el, "year"),
            PriceKrw = priceKrw,
            PriceEur = priceEur,
            PriceUsd = priceUsd,
            PriceYer = priceYer,
            MileageKm = GetInt(el, "mileage_km"),
            FuelType = GetString(el, "fuel"),
            Transmission = GetString(el, "transmission"),
            AccidentFree = el.TryGetProperty("accident_free", out var af) && (af.ValueKind == JsonValueKind.True || af.ValueKind == JsonValueKind.False) ? af.GetBoolean() : null,
            Photos = photos,
            ThumbnailUrl = photos.FirstOrDefault(),
            ListingUrl = $"https://fem.encar.com/cars/detail/{encarId}",
            LastUpdatedAt = updatedAt ?? DateTime.UtcNow
        };
    }

    private static string? GetString(JsonElement el, string prop) =>
        el.TryGetProperty(prop, out var v) ? (v.ValueKind == JsonValueKind.String ? v.GetString() : v.ValueKind == JsonValueKind.Number ? v.ToString() : null) : null;
    private static int? GetInt(JsonElement el, string prop) =>
        el.TryGetProperty(prop, out var v) && v.ValueKind == JsonValueKind.Number && v.TryGetInt32(out var i) ? i : null;
    private static long? GetLong(JsonElement el, string prop) =>
        el.TryGetProperty(prop, out var v) && v.ValueKind == JsonValueKind.Number && v.TryGetInt64(out var l) ? l : null;
    private static decimal? GetDecimal(JsonElement el, string prop) =>
        el.TryGetProperty(prop, out var v) && v.ValueKind == JsonValueKind.Number && v.TryGetDecimal(out var d) ? d : null;
}
