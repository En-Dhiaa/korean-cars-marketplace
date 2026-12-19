using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Infrastructure.Persistence;
using KoreaAuto.Infrastructure.Providers;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace KoreaAuto.Infrastructure.Services;

public class CarCatalogService : ICarCatalogService
{
    private static readonly JsonSerializerOptions JsonOpts = new() { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };

    private static readonly List<(string En, string Ar)> PopularBrands = new()
    {
        ("Hyundai", "هيونداي"),
        ("Kia", "كيا"),
        ("Genesis", "جينيسيس"),
        ("Mercedes-Benz", "مرسيدس بنز"),
        ("BMW", "بي إم دبليو"),
        ("Audi", "أودي"),
        ("Toyota", "تويوتا"),
        ("Lexus", "لكزس"),
        ("Land Rover", "لاند روفر"),
        ("Porsche", "بورش"),
        ("Volkswagen", "فولكس واجن"),
        ("KG Mobility", "كي جي موبيليتي")
    };

    private readonly CarProviderFactory _providerFactory;
    private readonly KoreaAutoDbContext _db;
    private readonly ISettingsService _settings;
    private readonly ILogger<CarCatalogService> _logger;

    public CarCatalogService(
        CarProviderFactory providerFactory,
        KoreaAutoDbContext db,
        ISettingsService settings,
        ILogger<CarCatalogService> logger)
    {
        _providerFactory = providerFactory;
        _db = db;
        _settings = settings;
        _logger = logger;
    }

    public async Task<ApiResult<HomeFeedDto>> GetHomeFeedAsync(Guid? userId, string lang = "ar", CancellationToken ct = default)
    {
        var provider = await _providerFactory.GetActiveProviderAsync(ct);
        var configured = await provider.IsConfiguredAsync(ct);
        var brands = await GetAvailableBrandsAsync(ct);

        var feed = new HomeFeedDto
        {
            ActiveProvider = provider.ProviderName,
            IsProviderConfigured = configured,
            Brands = brands
        };

        if (!configured)
        {
            feed.ProviderErrorCode = "API_KEY_NOT_CONFIGURED";
            feed.ProviderNotice = lang == "en"
                ? "Live ENCAR API key is not configured yet. Obtain a free key at https://www.encar-api.com/#contact and configure it in Admin Settings or server environment variables."
                : "لم يتم تفعيل مفتاح ENCAR API بعد. يمكنك الحصول على مفتاح مجاني من https://www.encar-api.com/#contact وإدخاله في إعدادات لوحة التحكم أو متغيرات الخادم لعرض السيارات الحية.";
            return ApiResult<HomeFeedDto>.Ok(feed);
        }

        // Fetch one generous batch (100 cars) to conserve free tier quota (100 req/day)!
        var batchRes = await SearchAsync(new CarSearchQuery { Page = 0, Count = 100, Sort = "newest", Lang = lang }, userId, ct);
        if (!batchRes.Success || batchRes.Data == null)
        {
            feed.ProviderErrorCode = batchRes.ErrorCode ?? "PROVIDER_ERROR";
            feed.ProviderNotice = batchRes.Message;
            return ApiResult<HomeFeedDto>.Ok(feed);
        }

        var all = batchRes.Data.Results;
        feed.FromCache = batchRes.Data.FromCache;
        feed.IsStale = batchRes.Data.IsStale;
        feed.LastUpdatedAt = batchRes.Data.LastUpdatedAt;
        feed.ProviderNotice = batchRes.Data.Notice;

        feed.Latest = all.Take(12).ToList();
        feed.Featured = all.Where(c => c.IsFeatured).Take(10).ToList();
        if (feed.Featured.Count == 0)
            feed.Featured = all.Where(c => !string.IsNullOrWhiteSpace(c.ThumbnailUrl)).Take(8).ToList();

        feed.Suggested = all.Where(c => c.IsSuggested).Take(10).ToList();
        feed.MostViewed = all.OrderByDescending(c => c.ViewCount).Take(10).ToList();
        feed.SpecialOffers = all
            .Where(c => c.PriceDrop != null)
            .Concat(all.Where(c => c.PriceKrw.HasValue && c.PriceDrop == null).OrderBy(c => c.PriceKrw))
            .DistinctBy(c => c.Id)
            .Take(10)
            .ToList();

        // Update brand counts observed in live batch
        var brandCounts = all
            .Where(c => !string.IsNullOrWhiteSpace(c.Brand))
            .GroupBy(c => c.Brand, StringComparer.OrdinalIgnoreCase)
            .ToDictionary(g => g.Key, g => g.Count(), StringComparer.OrdinalIgnoreCase);

        foreach (var b in feed.Brands)
        {
            if (brandCounts.TryGetValue(b.Name, out var cnt))
                b.Count = cnt;
        }

        return ApiResult<HomeFeedDto>.Ok(feed);
    }

    public async Task<ApiResult<CarSearchResultDto>> SearchAsync(CarSearchQuery query, Guid? userId, CancellationToken ct = default)
    {
        var provider = await _providerFactory.GetActiveProviderAsync(ct);
        var cacheMinutes = await _settings.GetIntAsync(SettingKeys.SearchCacheMinutes, 45, ct);
        var cacheKey = BuildCacheKey("search", provider.ProviderName, query);

        CarSearchResultDto? result = null;
        bool fromCache = false;
        bool isStale = false;
        string? notice = null;

        var cachedEntry = await _db.ApiCacheEntries.FirstOrDefaultAsync(c => c.CacheKey == cacheKey, ct);
        if (cachedEntry != null && cachedEntry.ExpiresAt > DateTime.UtcNow)
        {
            try
            {
                result = JsonSerializer.Deserialize<CarSearchResultDto>(cachedEntry.ResponseJson, JsonOpts);
                if (result != null)
                {
                    cachedEntry.HitCount++;
                    await _db.SaveChangesAsync(ct);
                    fromCache = true;
                }
            }
            catch { }
        }

        if (result == null)
        {
            var live = await provider.SearchCarsAsync(query, ct);
            if (live.Success && live.Data != null)
            {
                result = live.Data;
                await SaveCacheEntryAsync(cacheKey, provider.ProviderName, JsonSerializer.Serialize(result, JsonOpts), TimeSpan.FromMinutes(Math.Max(1, cacheMinutes)), ct);
            }
            else if (cachedEntry != null)
            {
                // Stale-while-error fallback: show last known real data with explicit stale indicator!
                try
                {
                    result = JsonSerializer.Deserialize<CarSearchResultDto>(cachedEntry.ResponseJson, JsonOpts);
                    if (result != null)
                    {
                        fromCache = true;
                        isStale = true;
                        notice = live.Message ?? "Showing cached listings while provider is unavailable.";
                    }
                }
                catch { }
            }

            if (result == null)
            {
                return live;
            }
        }

        // Apply local filters for fields the upstream query string doesn't directly expose (e.g. engineCc, drivetrain, bodyType, condition)
        var filtered = ApplyLocalFiltersAndSort(result.Results, query);

        // Apply admin curations (hidden/featured/suggested/viewCount)
        var ids = filtered.Select(c => c.Id).ToList();
        var curations = await _db.CarCurations.AsNoTracking()
            .Where(c => c.Provider == provider.ProviderName && ids.Contains(c.ExternalCarId))
            .ToDictionaryAsync(c => c.ExternalCarId, ct);

        HashSet<string> favIds = new();
        if (userId.HasValue && ids.Count > 0)
        {
            favIds = (await _db.Favorites.AsNoTracking()
                .Where(f => f.UserId == userId.Value && f.Provider == provider.ProviderName && ids.Contains(f.ExternalCarId))
                .Select(f => f.ExternalCarId)
                .ToListAsync(ct)).ToHashSet();
        }

        var enriched = new List<CarSummaryDto>();
        foreach (var car in filtered)
        {
            if (curations.TryGetValue(car.Id, out var cur))
            {
                if (cur.IsHidden && !query.IncludeHidden) continue;
                car.IsFeatured = cur.IsFeatured;
                car.IsSuggested = cur.IsSuggested;
                car.IsHidden = cur.IsHidden;
                car.ViewCount = cur.ViewCount;
            }
            car.IsFavorite = favIds.Contains(car.Id);
            enriched.Add(car);
        }

        // Record search history for signed-in users on non-empty searches
        if (userId.HasValue && (!string.IsNullOrWhiteSpace(query.Q) || !string.IsNullOrWhiteSpace(query.Manufacturer)))
        {
            try
            {
                _db.SearchHistory.Add(new SearchHistoryItem
                {
                    UserId = userId.Value,
                    QueryText = !string.IsNullOrWhiteSpace(query.Q) ? query.Q.Trim() : $"{query.Manufacturer} {query.Model}".Trim(),
                    FiltersJson = JsonSerializer.Serialize(query, JsonOpts),
                    ResultCount = enriched.Count,
                    CreatedAt = DateTime.UtcNow
                });
                await _db.SaveChangesAsync(ct);
            }
            catch { }
        }

        return ApiResult<CarSearchResultDto>.Ok(new CarSearchResultDto
        {
            Total = result.Total,
            Page = result.Page,
            Count = result.Count,
            Results = enriched,
            Provider = result.Provider,
            FromCache = fromCache,
            IsStale = isStale,
            LastUpdatedAt = result.LastUpdatedAt,
            RemainingDailyQuota = result.RemainingDailyQuota,
            Notice = notice ?? result.Notice,
            Attribution = result.Attribution
        });
    }

    public async Task<ApiResult<CarDetailDto>> GetDetailsAsync(string externalId, Guid? userId, string lang = "ar", CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(externalId))
            return ApiResult<CarDetailDto>.Fail("VALIDATION_ERROR", "Car ID is required.", 400);

        var provider = await _providerFactory.GetActiveProviderAsync(ct);
        var cacheMinutes = await _settings.GetIntAsync(SettingKeys.DetailCacheMinutes, 20, ct);
        var cacheKey = $"detail:{provider.ProviderName}:{externalId}";

        CarDetailDto? detail = null;
        bool isStale = false;
        var cachedEntry = await _db.ApiCacheEntries.FirstOrDefaultAsync(c => c.CacheKey == cacheKey, ct);
        if (cachedEntry != null && cachedEntry.ExpiresAt > DateTime.UtcNow)
        {
            try
            {
                detail = JsonSerializer.Deserialize<CarDetailDto>(cachedEntry.ResponseJson, JsonOpts);
                if (detail != null)
                {
                    cachedEntry.HitCount++;
                    await _db.SaveChangesAsync(ct);
                }
            }
            catch { }
        }

        if (detail == null)
        {
            var live = await provider.GetCarByIdAsync(externalId, lang, ct);
            if (live.HttpStatus == 404)
            {
                // Sold or removed from source: purge stale cache entry!
                if (cachedEntry != null)
                {
                    _db.ApiCacheEntries.Remove(cachedEntry);
                    await _db.SaveChangesAsync(ct);
                }
                return live;
            }

            if (live.Success && live.Data != null)
            {
                detail = live.Data;
                await SaveCacheEntryAsync(cacheKey, provider.ProviderName, JsonSerializer.Serialize(detail, JsonOpts), TimeSpan.FromMinutes(Math.Max(1, cacheMinutes)), ct);
            }
            else if (cachedEntry != null)
            {
                try
                {
                    detail = JsonSerializer.Deserialize<CarDetailDto>(cachedEntry.ResponseJson, JsonOpts);
                    isStale = detail != null;
                }
                catch { }
            }

            if (detail == null) return live;
        }

        // Track view event and curation metadata
        try
        {
            var curation = await _db.CarCurations.FirstOrDefaultAsync(c => c.ExternalCarId == externalId && c.Provider == provider.ProviderName, ct);
            if (curation == null)
            {
                curation = new CarCuration
                {
                    ExternalCarId = externalId,
                    Provider = provider.ProviderName,
                    ViewCount = 1,
                    CachedTitle = detail.Title,
                    CachedBrand = detail.Brand,
                    CachedYear = detail.Year,
                    CachedPriceKrw = detail.PriceKrw,
                    CachedThumbnailUrl = detail.ThumbnailUrl,
                    UpdatedAt = DateTime.UtcNow
                };
                _db.CarCurations.Add(curation);
            }
            else
            {
                curation.ViewCount++;
                curation.CachedTitle = detail.Title;
                curation.CachedBrand = detail.Brand;
                curation.CachedYear = detail.Year;
                curation.CachedPriceKrw = detail.PriceKrw;
                curation.CachedThumbnailUrl = detail.ThumbnailUrl;
                curation.UpdatedAt = DateTime.UtcNow;
            }

            _db.CarViewEvents.Add(new CarViewEvent
            {
                ExternalCarId = externalId,
                Provider = provider.ProviderName,
                UserId = userId,
                Title = detail.Title,
                Brand = detail.Brand,
                Year = detail.Year,
                PriceKrw = detail.PriceKrw,
                ThumbnailUrl = detail.ThumbnailUrl,
                ViewedAt = DateTime.UtcNow
            });
            await _db.SaveChangesAsync(ct);

            detail.ViewCount = curation.ViewCount;
            detail.IsFeatured = curation.IsFeatured;
            detail.IsSuggested = curation.IsSuggested;
            detail.IsHidden = curation.IsHidden;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Could not update view telemetry for {Id}", externalId);
        }

        if (userId.HasValue)
        {
            detail.IsFavorite = await _db.Favorites.AsNoTracking()
                .AnyAsync(f => f.UserId == userId.Value && f.ExternalCarId == externalId && f.Provider == provider.ProviderName, ct);
        }

        // Dynamic WhatsApp message & link using Admin-configured phone number
        var waNumber = await _settings.GetValueAsync(SettingKeys.WhatsAppNumber, "", ct);
        var priceDisplay = detail.PriceUsd.HasValue
            ? $"${detail.PriceUsd:N0} (₩{detail.PriceKrw:N0} approx.)"
            : detail.PriceKrw.HasValue ? $"₩{detail.PriceKrw:N0}" : "Contact for price";

        detail.WhatsAppMessage = WhatsAppMessageBuilder.BuildCarInquiryMessage(
            detail.Title, detail.Brand, detail.Model, detail.Year, priceDisplay, detail.Id, detail.ListingUrl);
        detail.WhatsAppUrl = string.IsNullOrWhiteSpace(waNumber)
            ? null
            : WhatsAppMessageBuilder.BuildWhatsAppUrl(waNumber, detail.WhatsAppMessage);
        detail.IsStale = isStale;

        return ApiResult<CarDetailDto>.Ok(detail);
    }

    public async Task<ApiResult<CarCountResultDto>> CountAsync(CarSearchQuery query, CancellationToken ct = default)
    {
        var provider = await _providerFactory.GetActiveProviderAsync(ct);
        var cacheMinutes = await _settings.GetIntAsync(SettingKeys.CountCacheMinutes, 120, ct);
        var cacheKey = BuildCacheKey("count", provider.ProviderName, query);

        var cached = await _db.ApiCacheEntries.FirstOrDefaultAsync(c => c.CacheKey == cacheKey, ct);
        if (cached != null && cached.ExpiresAt > DateTime.UtcNow)
        {
            var data = JsonSerializer.Deserialize<CarCountResultDto>(cached.ResponseJson, JsonOpts);
            if (data != null)
            {
                cached.HitCount++;
                await _db.SaveChangesAsync(ct);
                data.FromCache = true;
                return ApiResult<CarCountResultDto>.Ok(data);
            }
        }

        var live = await provider.CountCarsAsync(query, ct);
        if (live.Success && live.Data != null)
            await SaveCacheEntryAsync(cacheKey, provider.ProviderName, JsonSerializer.Serialize(live.Data, JsonOpts), TimeSpan.FromMinutes(Math.Max(5, cacheMinutes)), ct);
        return live;
    }

    public Task<List<BrandSummaryDto>> GetAvailableBrandsAsync(CancellationToken ct = default)
    {
        var list = PopularBrands.Select(b => new BrandSummaryDto { Name = b.En, DisplayNameAr = b.Ar, Count = 0 }).ToList();
        return Task.FromResult(list);
    }

    public async Task<ProviderStatusDto> GetProviderStatusAsync(CancellationToken ct = default)
    {
        var provider = await _providerFactory.GetActiveProviderAsync(ct);
        var configured = await provider.IsConfiguredAsync(ct);
        var today = DateTime.UtcNow.Date;

        var reqToday = await _db.ProviderQuotaLogs.CountAsync(l => l.Provider == provider.ProviderName && l.CreatedAt >= today, ct);
        var lastLog = await _db.ProviderQuotaLogs.AsNoTracking()
            .Where(l => l.Provider == provider.ProviderName)
            .OrderByDescending(l => l.CreatedAt)
            .FirstOrDefaultAsync(ct);
        var lastOk = await _db.ProviderQuotaLogs.AsNoTracking()
            .Where(l => l.Provider == provider.ProviderName && l.HttpStatus >= 200 && l.HttpStatus < 300)
            .OrderByDescending(l => l.CreatedAt)
            .FirstOrDefaultAsync(ct);
        var cacheEntries = await _db.ApiCacheEntries.CountAsync(c => c.Provider == provider.ProviderName, ct);

        var baseUrl = provider.ProviderName == EncarDataProvider.Name
            ? await _settings.GetValueAsync(SettingKeys.EncarDataBaseUrl, "https://api.encardata.com/v1", ct)
            : await _settings.GetValueAsync(SettingKeys.EncarApiBaseUrl, "https://api.encar-api.com/api", ct);

        return new ProviderStatusDto
        {
            ActiveProvider = provider.ProviderName,
            IsApiKeyConfigured = configured,
            BaseUrl = baseUrl,
            RequestsToday = reqToday,
            RemainingQuota = lastLog?.RateLimitRemaining,
            QuotaLimit = lastLog?.RateLimitLimit,
            QuotaReset = lastLog?.RateLimitReset,
            LastError = lastLog?.ErrorMessage,
            LastSuccessAt = lastOk?.CreatedAt,
            CacheEntries = cacheEntries
        };
    }

    public async Task<ApiResult<string>> TestActiveProviderAsync(CancellationToken ct = default)
    {
        var provider = await _providerFactory.GetActiveProviderAsync(ct);
        return await provider.TestConnectionAsync(ct);
    }

    public async Task<int> ClearCacheAsync(CancellationToken ct = default)
    {
        var all = await _db.ApiCacheEntries.ToListAsync(ct);
        var count = all.Count;
        _db.ApiCacheEntries.RemoveRange(all);
        await _db.SaveChangesAsync(ct);
        return count;
    }

    private async Task SaveCacheEntryAsync(string key, string provider, string json, TimeSpan ttl, CancellationToken ct)
    {
        try
        {
            var existing = await _db.ApiCacheEntries.FirstOrDefaultAsync(c => c.CacheKey == key, ct);
            if (existing == null)
            {
                _db.ApiCacheEntries.Add(new ApiCacheEntry
                {
                    CacheKey = key,
                    Provider = provider,
                    ResponseJson = json,
                    CreatedAt = DateTime.UtcNow,
                    ExpiresAt = DateTime.UtcNow.Add(ttl)
                });
            }
            else
            {
                existing.ResponseJson = json;
                existing.CreatedAt = DateTime.UtcNow;
                existing.ExpiresAt = DateTime.UtcNow.Add(ttl);
            }
            await _db.SaveChangesAsync(ct);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Cache save failed for key {Key}", key);
        }
    }

    private static List<CarSummaryDto> ApplyLocalFiltersAndSort(List<CarSummaryDto> items, CarSearchQuery q)
    {
        IEnumerable<CarSummaryDto> seq = items;

        if (!string.IsNullOrWhiteSpace(q.BodyType))
            seq = seq.Where(c => string.Equals(c.BodyType, q.BodyType, StringComparison.OrdinalIgnoreCase));
        if (!string.IsNullOrWhiteSpace(q.Drivetrain))
            seq = seq.Where(c => string.Equals(c.Drivetrain, q.Drivetrain, StringComparison.OrdinalIgnoreCase));
        if (q.EngineCcFrom.HasValue)
            seq = seq.Where(c => c.EngineCc.HasValue && c.EngineCc.Value >= q.EngineCcFrom.Value);
        if (q.EngineCcTo.HasValue)
            seq = seq.Where(c => c.EngineCc.HasValue && c.EngineCc.Value <= q.EngineCcTo.Value);
        if (q.PriceFromKrw.HasValue)
            seq = seq.Where(c => c.PriceKrw.HasValue && c.PriceKrw.Value >= q.PriceFromKrw.Value);
        if (q.PriceToKrw.HasValue)
            seq = seq.Where(c => c.PriceKrw.HasValue && c.PriceKrw.Value <= q.PriceToKrw.Value);
        if (string.Equals(q.Condition, "accident_free", StringComparison.OrdinalIgnoreCase))
            seq = seq.Where(c => c.AccidentFree == true);

        return q.Sort?.ToLowerInvariant() switch
        {
            "priceasc" => seq.OrderBy(c => c.PriceKrw ?? long.MaxValue).ToList(),
            "pricedesc" => seq.OrderByDescending(c => c.PriceKrw ?? 0).ToList(),
            "mileageasc" => seq.OrderBy(c => c.MileageKm ?? int.MaxValue).ToList(),
            "yeardesc" => seq.OrderByDescending(c => c.Year ?? 0).ToList(),
            "yearasc" => seq.OrderBy(c => c.Year ?? int.MaxValue).ToList(),
            "oldest" => seq.Reverse().ToList(),
            _ => seq.ToList()
        };
    }

    private static string BuildCacheKey(string prefix, string provider, CarSearchQuery q)
    {
        var raw = $"{prefix}|{provider}|{q.Q}|{q.Manufacturer}|{q.Model}|{q.YearFrom}|{q.YearTo}|{q.PriceFromEur}|{q.PriceToEur}|{q.MileageFrom}|{q.MileageTo}|{q.Fuel}|{q.Transmission}|{q.Color}|{q.Seats}|{q.Sort}|{q.Page}|{q.Count}";
        var hash = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(raw)));
        return $"{prefix}:{provider}:{hash[..24]}";
    }
}
