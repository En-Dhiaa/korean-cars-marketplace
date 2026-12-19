using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Api.Controllers;

[Route("api/admin")]
[Authorize(Roles = "Admin,Staff")]
public class AdminController : BaseApiController
{
    private readonly KoreaAutoDbContext _db;
    private readonly ICarCatalogService _catalog;
    private readonly ISettingsService _settings;

    public AdminController(KoreaAutoDbContext db, ICarCatalogService catalog, ISettingsService settings)
    {
        _db = db;
        _catalog = catalog;
        _settings = settings;
    }

    [HttpGet("dashboard")]
    public async Task<IActionResult> Dashboard(CancellationToken ct)
    {
        var providerStatus = await _catalog.GetProviderStatusAsync(ct);
        var today = DateTime.UtcNow.Date;
        var last7 = Enumerable.Range(0, 7).Select(i => today.AddDays(-6 + i)).ToList();

        var totalUsers = await _db.Users.CountAsync(ct);
        var totalFavorites = await _db.Favorites.CountAsync(ct);
        var totalRequests = await _db.CarRequests.CountAsync(ct);
        var newRequests = await _db.CarRequests.CountAsync(r => r.Status == CarRequestStatus.New, ct);
        var activeConvs = await _db.ChatConversations.CountAsync(c => !c.IsClosed, ct);
        var curatedTotal = await _db.CarCurations.CountAsync(ct);
        var featuredCount = await _db.CarCurations.CountAsync(c => c.IsFeatured, ct);
        var hiddenCount = await _db.CarCurations.CountAsync(c => c.IsHidden, ct);
        var cacheHits = await _db.ApiCacheEntries.SumAsync(c => (int?)c.HitCount, ct) ?? 0;

        var apiLogs = await _db.ProviderQuotaLogs.AsNoTracking().Where(l => l.CreatedAt >= last7.First()).ToListAsync(ct);
        var reqs = await _db.CarRequests.AsNoTracking().Where(r => r.CreatedAt >= last7.First()).ToListAsync(ct);
        var views = await _db.CarViewEvents.AsNoTracking().Where(v => v.ViewedAt >= last7.First()).ToListAsync(ct);

        var usage = last7.Select(d => new DailyUsageStatDto
        {
            Date = d.ToString("yyyy-MM-dd"),
            ApiCalls = apiLogs.Count(l => l.CreatedAt.Date == d),
            Requests = reqs.Count(r => r.CreatedAt.Date == d),
            CarViews = views.Count(v => v.ViewedAt.Date == d)
        }).ToList();

        var byStatus = await _db.CarRequests.AsNoTracking()
            .GroupBy(r => r.Status)
            .Select(g => new RequestStatusCountDto { Status = g.Key.ToString(), Count = g.Count() })
            .ToListAsync(ct);

        var stats = new AdminDashboardStatsDto
        {
            TotalUsers = totalUsers,
            TotalCarsViewedOrCurated = curatedTotal,
            FeaturedCarsCount = featuredCount,
            HiddenCarsCount = hiddenCount,
            TotalFavorites = totalFavorites,
            TotalRequests = totalRequests,
            NewRequests = newRequests,
            ActiveConversations = activeConvs,
            ApiRequestsToday = providerStatus.RequestsToday,
            LastKnownRemainingQuota = providerStatus.RemainingQuota,
            LastKnownQuotaLimit = providerStatus.QuotaLimit,
            ActiveProvider = providerStatus.ActiveProvider,
            IsApiKeyConfigured = providerStatus.IsApiKeyConfigured,
            LastSyncAt = providerStatus.LastSuccessAt,
            CacheEntriesCount = providerStatus.CacheEntries,
            CacheTotalHits = cacheHits,
            UsageLast7Days = usage,
            RequestsByStatus = byStatus
        };

        return Ok(ApiResult<AdminDashboardStatsDto>.Ok(stats));
    }

    [HttpGet("curations")]
    public async Task<IActionResult> Curations(CancellationToken ct)
    {
        var items = await _db.CarCurations.AsNoTracking()
            .OrderByDescending(c => c.IsFeatured)
            .ThenByDescending(c => c.IsSuggested)
            .ThenByDescending(c => c.UpdatedAt)
            .Select(c => new CarCurationDto
            {
                Id = c.Id, ExternalCarId = c.ExternalCarId, Provider = c.Provider,
                IsFeatured = c.IsFeatured, IsSuggested = c.IsSuggested, IsHidden = c.IsHidden,
                DisplayOrder = c.DisplayOrder, CustomNote = c.CustomNote, ViewCount = c.ViewCount,
                CachedTitle = c.CachedTitle, CachedBrand = c.CachedBrand, CachedYear = c.CachedYear,
                CachedPriceKrw = c.CachedPriceKrw, CachedThumbnailUrl = c.CachedThumbnailUrl,
                UpdatedAt = c.UpdatedAt
            }).ToListAsync(ct);
        return Ok(ApiResult<List<CarCurationDto>>.Ok(items));
    }

    [HttpPut("curations")]
    public async Task<IActionResult> UpsertCuration([FromBody] CarCurationUpdateDto req, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(req.ExternalCarId))
            return BadRequest(new { success = false, errorCode = "VALIDATION_ERROR", message = "ExternalCarId is required." });

        var provider = string.IsNullOrWhiteSpace(req.Provider) ? "EncarApi" : req.Provider.Trim();
        var item = await _db.CarCurations.FirstOrDefaultAsync(c => c.ExternalCarId == req.ExternalCarId && c.Provider == provider, ct);
        if (item == null)
        {
            item = new CarCuration { ExternalCarId = req.ExternalCarId.Trim(), Provider = provider };
            _db.CarCurations.Add(item);
        }

        item.IsFeatured = req.IsFeatured;
        item.IsSuggested = req.IsSuggested;
        item.IsHidden = req.IsHidden;
        item.DisplayOrder = req.DisplayOrder;
        item.CustomNote = req.CustomNote?.Trim();
        if (!string.IsNullOrWhiteSpace(req.CachedTitle)) item.CachedTitle = req.CachedTitle;
        if (!string.IsNullOrWhiteSpace(req.CachedBrand)) item.CachedBrand = req.CachedBrand;
        if (req.CachedYear.HasValue) item.CachedYear = req.CachedYear;
        if (req.CachedPriceKrw.HasValue) item.CachedPriceKrw = req.CachedPriceKrw;
        if (!string.IsNullOrWhiteSpace(req.CachedThumbnailUrl)) item.CachedThumbnailUrl = req.CachedThumbnailUrl;
        item.UpdatedAt = DateTime.UtcNow;

        _db.AuditLogs.Add(new AuditLog
        {
            UserId = GetRequiredUserId(), Action = "CarCurationUpdated", EntityType = "CarCuration",
            EntityId = item.ExternalCarId, Details = $"Featured={item.IsFeatured}, Suggested={item.IsSuggested}, Hidden={item.IsHidden}"
        });
        await _db.SaveChangesAsync(ct);

        return Ok(ApiResult<CarCurationDto>.Ok(new CarCurationDto
        {
            Id = item.Id, ExternalCarId = item.ExternalCarId, Provider = item.Provider,
            IsFeatured = item.IsFeatured, IsSuggested = item.IsSuggested, IsHidden = item.IsHidden,
            DisplayOrder = item.DisplayOrder, CustomNote = item.CustomNote, ViewCount = item.ViewCount,
            CachedTitle = item.CachedTitle, CachedBrand = item.CachedBrand, CachedYear = item.CachedYear,
            CachedPriceKrw = item.CachedPriceKrw, CachedThumbnailUrl = item.CachedThumbnailUrl,
            UpdatedAt = item.UpdatedAt
        }));
    }

    [HttpGet("users")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> Users(CancellationToken ct)
    {
        var users = await _db.Users.AsNoTracking()
            .OrderByDescending(u => u.CreatedAt)
            .Select(u => new AdminUserSummaryDto
            {
                Id = u.Id, FullName = u.FullName, Email = u.Email, PhoneNumber = u.PhoneNumber,
                Role = u.Role.ToString(), PreferredLanguage = u.PreferredLanguage, IsActive = u.IsActive,
                CreatedAt = u.CreatedAt, LastLoginAt = u.LastLoginAt,
                RequestsCount = u.Requests.Count, FavoritesCount = u.Favorites.Count
            }).ToListAsync(ct);
        return Ok(ApiResult<List<AdminUserSummaryDto>>.Ok(users));
    }

    [HttpPatch("users/{id:guid}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> UpdateUser(Guid id, [FromBody] UpdateUserAdminDto req, CancellationToken ct)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == id, ct);
        if (user == null) return NotFound(new { success = false, errorCode = "NOT_FOUND", message = "User not found." });

        if (req.Role.HasValue) user.Role = req.Role.Value;
        if (req.IsActive.HasValue) user.IsActive = req.IsActive.Value;
        _db.AuditLogs.Add(new AuditLog { UserId = GetRequiredUserId(), Action = "UserUpdatedByAdmin", EntityType = "User", EntityId = id.ToString() });
        await _db.SaveChangesAsync(ct);
        return Ok(ApiResult<UserDto>.Ok(KoreaAuto.Infrastructure.Services.AuthService.MapUser(user)));
    }

    [HttpGet("settings")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> GetSettings(CancellationToken ct)
        => Ok(ApiResult<List<AppSettingDto>>.Ok(await _settings.GetAllForAdminAsync(ct)));

    [HttpPut("settings")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> UpdateSettings([FromBody] List<UpdateSettingItemDto> items, CancellationToken ct)
        => FromResult(await _settings.UpdateSettingsAsync(items, GetRequiredUserId(), ct));

    [HttpGet("provider/status")]
    public async Task<IActionResult> ProviderStatus(CancellationToken ct)
        => Ok(ApiResult<ProviderStatusDto>.Ok(await _catalog.GetProviderStatusAsync(ct)));

    [HttpPost("provider/test")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> TestProvider(CancellationToken ct)
        => FromResult(await _catalog.TestActiveProviderAsync(ct));

    [HttpPost("provider/clear-cache")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> ClearCache(CancellationToken ct)
        => Ok(ApiResult<object>.Ok(new { removedEntries = await _catalog.ClearCacheAsync(ct) }));

    [HttpGet("audit-logs")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> AuditLogs([FromQuery] int take = 50, CancellationToken ct = default)
    {
        var logs = await _db.AuditLogs.AsNoTracking()
            .OrderByDescending(l => l.CreatedAt)
            .Take(Math.Clamp(take, 1, 200))
            .ToListAsync(ct);
        return Ok(ApiResult<List<AuditLog>>.Ok(logs));
    }
}
