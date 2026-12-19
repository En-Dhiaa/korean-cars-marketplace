using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Api.Controllers;

[Route("api/requests")]
[Authorize]
public class RequestsController : BaseApiController
{
    private readonly KoreaAutoDbContext _db;

    public RequestsController(KoreaAutoDbContext db) => _db = db;

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateCarRequestDto req, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(req.ExternalCarId) || string.IsNullOrWhiteSpace(req.CarTitle))
            return BadRequest(new { success = false, errorCode = "VALIDATION_ERROR", message = "Car listing ID and title are required." });

        var userId = GetRequiredUserId();
        var user = await _db.Users.FirstAsync(u => u.Id == userId, ct);

        var entity = new CarRequest
        {
            UserId = userId,
            ExternalCarId = req.ExternalCarId.Trim(),
            Provider = string.IsNullOrWhiteSpace(req.Provider) ? "EncarApi" : req.Provider.Trim(),
            CarTitle = req.CarTitle.Trim(),
            Brand = req.Brand?.Trim() ?? "",
            Model = req.Model?.Trim() ?? "",
            Year = req.Year,
            PriceKrw = req.PriceKrw,
            PriceEur = req.PriceEur,
            ListingUrl = req.ListingUrl,
            ThumbnailUrl = req.ThumbnailUrl,
            CustomerNote = req.CustomerNote?.Trim(),
            CustomerPhone = string.IsNullOrWhiteSpace(req.CustomerPhone) ? user.PhoneNumber : req.CustomerPhone.Trim(),
            DeliveryCity = req.DeliveryCity?.Trim(),
            Status = CarRequestStatus.New,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };
        _db.CarRequests.Add(entity);
        _db.AuditLogs.Add(new AuditLog { UserId = userId, Action = "CarRequestCreated", EntityType = "CarRequest", EntityId = entity.Id.ToString(), Details = entity.ExternalCarId });
        await _db.SaveChangesAsync(ct);

        await _db.Entry(entity).Reference(r => r.User).LoadAsync(ct);
        return Ok(ApiResult<CarRequestDto>.Ok(Map(entity)));
    }

    [HttpGet("mine")]
    public async Task<IActionResult> Mine(CancellationToken ct)
    {
        var userId = GetRequiredUserId();
        var items = await _db.CarRequests.AsNoTracking()
            .Include(r => r.User)
            .Include(r => r.AssignedStaff)
            .Where(r => r.UserId == userId)
            .OrderByDescending(r => r.CreatedAt)
            .ToListAsync(ct);
        return Ok(ApiResult<List<CarRequestDto>>.Ok(items.Select(Map).ToList()));
    }

    [HttpGet]
    [Authorize(Roles = "Admin,Staff")]
    public async Task<IActionResult> All([FromQuery] CarRequestStatus? status, CancellationToken ct)
    {
        IQueryable<CarRequest> q = _db.CarRequests.AsNoTracking().Include(r => r.User).Include(r => r.AssignedStaff);
        if (status.HasValue) q = q.Where(r => r.Status == status.Value);
        var items = await q.OrderByDescending(r => r.CreatedAt).ToListAsync(ct);
        return Ok(ApiResult<List<CarRequestDto>>.Ok(items.Select(Map).ToList()));
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetById(Guid id, CancellationToken ct)
    {
        var userId = GetRequiredUserId();
        var item = await _db.CarRequests.AsNoTracking().Include(r => r.User).Include(r => r.AssignedStaff)
            .FirstOrDefaultAsync(r => r.Id == id, ct);
        if (item == null) return NotFound(new { success = false, errorCode = "NOT_FOUND", message = "Request not found." });
        if (!IsStaffOrAdmin() && item.UserId != userId)
            return Forbid();
        return Ok(ApiResult<CarRequestDto>.Ok(Map(item)));
    }

    [HttpPatch("{id:guid}/status")]
    [Authorize(Roles = "Admin,Staff")]
    public async Task<IActionResult> UpdateStatus(Guid id, [FromBody] UpdateCarRequestStatusDto req, CancellationToken ct)
    {
        var item = await _db.CarRequests.Include(r => r.User).Include(r => r.AssignedStaff)
            .FirstOrDefaultAsync(r => r.Id == id, ct);
        if (item == null) return NotFound(new { success = false, errorCode = "NOT_FOUND", message = "Request not found." });

        item.Status = req.Status;
        if (req.AdminNote != null) item.AdminNote = req.AdminNote.Trim();
        if (req.QuotedPriceUsd.HasValue) item.QuotedPriceUsd = req.QuotedPriceUsd;
        if (req.AssignedStaffId.HasValue) item.AssignedStaffId = req.AssignedStaffId;
        item.UpdatedAt = DateTime.UtcNow;

        _db.AuditLogs.Add(new AuditLog
        {
            UserId = GetRequiredUserId(),
            Action = "CarRequestStatusUpdated",
            EntityType = "CarRequest",
            EntityId = item.Id.ToString(),
            Details = $"Status={item.Status}"
        });
        await _db.SaveChangesAsync(ct);
        await _db.Entry(item).Reference(r => r.AssignedStaff).LoadAsync(ct);
        return Ok(ApiResult<CarRequestDto>.Ok(Map(item)));
    }

    private static CarRequestDto Map(CarRequest r) => new()
    {
        Id = r.Id, UserId = r.UserId, CustomerName = r.User?.FullName ?? "", CustomerEmail = r.User?.Email ?? "",
        ExternalCarId = r.ExternalCarId, Provider = r.Provider, CarTitle = r.CarTitle, Brand = r.Brand,
        Model = r.Model, Year = r.Year, PriceKrw = r.PriceKrw, PriceEur = r.PriceEur, ListingUrl = r.ListingUrl,
        ThumbnailUrl = r.ThumbnailUrl, CustomerNote = r.CustomerNote, CustomerPhone = r.CustomerPhone,
        DeliveryCity = r.DeliveryCity, Status = r.Status, StatusName = r.Status.ToString(),
        AdminNote = r.AdminNote, QuotedPriceUsd = r.QuotedPriceUsd, AssignedStaffId = r.AssignedStaffId,
        AssignedStaffName = r.AssignedStaff?.FullName, CreatedAt = r.CreatedAt, UpdatedAt = r.UpdatedAt
    };
}
