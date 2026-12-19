using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace KoreaAuto.Api.Controllers;

[Route("api")]
public class CarsController : BaseApiController
{
    private readonly ICarCatalogService _catalog;
    private readonly ISettingsService _settings;

    public CarsController(ICarCatalogService catalog, ISettingsService settings)
    {
        _catalog = catalog;
        _settings = settings;
    }

    [HttpGet("config/public")]
    public async Task<IActionResult> PublicConfig(CancellationToken ct)
        => Ok(ApiResult<PublicAppConfigDto>.Ok(await _settings.GetPublicConfigAsync(ct)));

    [HttpGet("cars/home")]
    [EnableRateLimiting("api")]
    public async Task<IActionResult> Home([FromQuery] string lang = "ar", CancellationToken ct = default)
        => FromResult(await _catalog.GetHomeFeedAsync(TryGetUserId(), lang, ct));

    [HttpGet("cars")]
    [EnableRateLimiting("api")]
    public async Task<IActionResult> Search([FromQuery] CarSearchQuery query, CancellationToken ct)
    {
        query.IncludeHidden = query.IncludeHidden && IsStaffOrAdmin();
        return FromResult(await _catalog.SearchAsync(query, TryGetUserId(), ct));
    }

    [HttpGet("cars/count")]
    [EnableRateLimiting("api")]
    public async Task<IActionResult> Count([FromQuery] CarSearchQuery query, CancellationToken ct)
        => FromResult(await _catalog.CountAsync(query, ct));

    [HttpGet("cars/brands")]
    public async Task<IActionResult> Brands(CancellationToken ct)
        => Ok(ApiResult<List<BrandSummaryDto>>.Ok(await _catalog.GetAvailableBrandsAsync(ct)));

    [HttpGet("cars/{id}")]
    [EnableRateLimiting("api")]
    public async Task<IActionResult> Details(string id, [FromQuery] string lang = "ar", CancellationToken ct = default)
        => FromResult(await _catalog.GetDetailsAsync(id, TryGetUserId(), lang, ct));
}
