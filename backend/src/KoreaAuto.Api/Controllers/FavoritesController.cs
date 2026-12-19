using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Api.Controllers;

[Route("api")]
[Authorize]
public class FavoritesController : BaseApiController
{
    private readonly KoreaAutoDbContext _db;

    public FavoritesController(KoreaAutoDbContext db) => _db = db;

    [HttpGet("favorites")]
    public async Task<IActionResult> List(CancellationToken ct)
    {
        var userId = GetRequiredUserId();
        var items = await _db.Favorites.AsNoTracking()
            .Where(f => f.UserId == userId)
            .OrderByDescending(f => f.CreatedAt)
            .Select(f => new FavoriteCarDto
            {
                Id = f.Id,
                ExternalCarId = f.ExternalCarId,
                Provider = f.Provider,
                Title = f.Title,
                Brand = f.Brand,
                Model = f.Model,
                Year = f.Year,
                PriceKrw = f.PriceKrw,
                PriceEur = f.PriceEur,
                ThumbnailUrl = f.ThumbnailUrl,
                MileageKm = f.MileageKm,
                FuelType = f.FuelType,
                Transmission = f.Transmission,
                CreatedAt = f.CreatedAt
            }).ToListAsync(ct);

        return Ok(ApiResult<List<FavoriteCarDto>>.Ok(items));
    }

    [HttpPost("favorites")]
    public async Task<IActionResult> Add([FromBody] AddFavoriteRequest req, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(req.ExternalCarId))
            return BadRequest(new { success = false, errorCode = "VALIDATION_ERROR", message = "ExternalCarId is required." });

        var userId = GetRequiredUserId();
        var provider = string.IsNullOrWhiteSpace(req.Provider) ? "EncarApi" : req.Provider.Trim();
        var existing = await _db.Favorites.FirstOrDefaultAsync(f => f.UserId == userId && f.ExternalCarId == req.ExternalCarId && f.Provider == provider, ct);
        if (existing != null)
        {
            return Ok(ApiResult<FavoriteCarDto>.Ok(new FavoriteCarDto
            {
                Id = existing.Id, ExternalCarId = existing.ExternalCarId, Provider = existing.Provider,
                Title = existing.Title, Brand = existing.Brand, Model = existing.Model, Year = existing.Year,
                PriceKrw = existing.PriceKrw, PriceEur = existing.PriceEur, ThumbnailUrl = existing.ThumbnailUrl,
                MileageKm = existing.MileageKm, FuelType = existing.FuelType, Transmission = existing.Transmission,
                CreatedAt = existing.CreatedAt
            }));
        }

        var fav = new FavoriteCar
        {
            UserId = userId,
            ExternalCarId = req.ExternalCarId.Trim(),
            Provider = provider,
            Title = req.Title?.Trim() ?? "",
            Brand = req.Brand?.Trim() ?? "",
            Model = req.Model?.Trim() ?? "",
            Year = req.Year,
            PriceKrw = req.PriceKrw,
            PriceEur = req.PriceEur,
            ThumbnailUrl = req.ThumbnailUrl,
            MileageKm = req.MileageKm,
            FuelType = req.FuelType,
            Transmission = req.Transmission,
            CreatedAt = DateTime.UtcNow
        };
        _db.Favorites.Add(fav);
        await _db.SaveChangesAsync(ct);

        return Ok(ApiResult<FavoriteCarDto>.Ok(new FavoriteCarDto
        {
            Id = fav.Id, ExternalCarId = fav.ExternalCarId, Provider = fav.Provider,
            Title = fav.Title, Brand = fav.Brand, Model = fav.Model, Year = fav.Year,
            PriceKrw = fav.PriceKrw, PriceEur = fav.PriceEur, ThumbnailUrl = fav.ThumbnailUrl,
            MileageKm = fav.MileageKm, FuelType = fav.FuelType, Transmission = fav.Transmission,
            CreatedAt = fav.CreatedAt
        }));
    }

    [HttpDelete("favorites/{externalCarId}")]
    public async Task<IActionResult> Remove(string externalCarId, [FromQuery] string? provider = null, CancellationToken ct = default)
    {
        var userId = GetRequiredUserId();
        var q = _db.Favorites.Where(f => f.UserId == userId && f.ExternalCarId == externalCarId);
        if (!string.IsNullOrWhiteSpace(provider)) q = q.Where(f => f.Provider == provider);
        var items = await q.ToListAsync(ct);
        if (items.Count > 0)
        {
            _db.Favorites.RemoveRange(items);
            await _db.SaveChangesAsync(ct);
        }
        return Ok(ApiResult<bool>.Ok(true));
    }

    [HttpGet("search-history")]
    public async Task<IActionResult> GetSearchHistory(CancellationToken ct)
    {
        var userId = GetRequiredUserId();
        var items = await _db.SearchHistory.AsNoTracking()
            .Where(s => s.UserId == userId)
            .OrderByDescending(s => s.CreatedAt)
            .Take(25)
            .Select(s => new SearchHistoryDto
            {
                Id = s.Id, QueryText = s.QueryText, FiltersJson = s.FiltersJson,
                ResultCount = s.ResultCount, CreatedAt = s.CreatedAt
            }).ToListAsync(ct);
        return Ok(ApiResult<List<SearchHistoryDto>>.Ok(items));
    }

    [HttpDelete("search-history")]
    public async Task<IActionResult> ClearSearchHistory(CancellationToken ct)
    {
        var userId = GetRequiredUserId();
        var items = await _db.SearchHistory.Where(s => s.UserId == userId).ToListAsync(ct);
        _db.SearchHistory.RemoveRange(items);
        await _db.SaveChangesAsync(ct);
        return Ok(ApiResult<bool>.Ok(true));
    }
}
