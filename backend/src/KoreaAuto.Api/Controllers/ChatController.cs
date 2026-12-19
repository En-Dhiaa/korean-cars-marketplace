using KoreaAuto.Api.Hubs;
using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Api.Controllers;

[Route("api/chat")]
[Authorize]
public class ChatController : BaseApiController
{
    private static readonly HashSet<string> AllowedImageTypes = new(StringComparer.OrdinalIgnoreCase) { ".jpg", ".jpeg", ".png", ".webp" };
    private readonly IChatService _chat;
    private readonly IHubContext<ChatHub> _hub;
    private readonly IWebHostEnvironment _env;
    private readonly KoreaAutoDbContext _db;

    public ChatController(IChatService chat, IHubContext<ChatHub> hub, IWebHostEnvironment env, KoreaAutoDbContext db)
    {
        _chat = chat;
        _hub = hub;
        _env = env;
        _db = db;
    }

    [HttpPost("conversations")]
    public async Task<IActionResult> CreateOrGet([FromBody] CreateConversationRequest req, CancellationToken ct)
        => FromResult(await _chat.CreateOrGetConversationAsync(GetRequiredUserId(), req, ct));

    [HttpGet("conversations")]
    public async Task<IActionResult> List(CancellationToken ct)
        => FromResult(await _chat.GetUserConversationsAsync(GetRequiredUserId(), IsStaffOrAdmin(), ct));

    [HttpGet("conversations/{id:guid}/messages")]
    public async Task<IActionResult> Messages(Guid id, CancellationToken ct)
        => FromResult(await _chat.GetMessagesAsync(id, GetRequiredUserId(), IsStaffOrAdmin(), ct));

    [HttpPost("messages")]
    public async Task<IActionResult> Send([FromBody] SendMessageRequest req, CancellationToken ct)
    {
        var res = await _chat.SendMessageAsync(GetRequiredUserId(), req, ct);
        if (res.Success && res.Data != null)
        {
            await _hub.Clients.Group(ChatHub.GroupName(req.ConversationId)).SendAsync("ReceiveMessage", res.Data, ct);
            await _hub.Clients.Group(ChatHub.StaffGroup).SendAsync("ConversationUpdated", new { conversationId = req.ConversationId, message = res.Data }, ct);
        }
        return FromResult(res);
    }

    [HttpPost("conversations/{id:guid}/read")]
    public async Task<IActionResult> MarkRead(Guid id, CancellationToken ct)
    {
        var userId = GetRequiredUserId();
        var res = await _chat.MarkAsReadAsync(id, userId, IsStaffOrAdmin(), ct);
        if (res.Success)
            await _hub.Clients.Group(ChatHub.GroupName(id)).SendAsync("MessagesRead", new { conversationId = id, readerId = userId, readAt = DateTime.UtcNow }, ct);
        return FromResult(res);
    }

    [HttpPatch("conversations/{id:guid}/assign")]
    [Authorize(Roles = "Admin,Staff")]
    public async Task<IActionResult> Assign(Guid id, [FromBody] AssignConversationRequest req, CancellationToken ct)
        => FromResult(await _chat.AssignStaffAsync(id, req.StaffId, GetRequiredUserId(), ct));

    [HttpGet("staff")]
    [Authorize(Roles = "Admin,Staff")]
    public async Task<IActionResult> StaffList(CancellationToken ct)
    {
        var staff = await _db.Users.AsNoTracking()
            .Where(u => u.IsActive && (u.Role == UserRole.Admin || u.Role == UserRole.Staff))
            .Select(u => new { u.Id, u.FullName, u.Email, Role = u.Role.ToString() })
            .ToListAsync(ct);
        return Ok(ApiResult<object>.Ok(staff));
    }

    [HttpPost("upload-image")]
    [RequestSizeLimit(5_242_880)] // 5 MB
    public async Task<IActionResult> UploadImage(IFormFile file, CancellationToken ct)
    {
        if (file == null || file.Length == 0)
            return BadRequest(new { success = false, errorCode = "VALIDATION_ERROR", message = "Image file is required." });

        var ext = Path.GetExtension(file.FileName);
        if (!AllowedImageTypes.Contains(ext))
            return BadRequest(new { success = false, errorCode = "INVALID_FILE_TYPE", message = "Only jpg, jpeg, png, and webp images are allowed." });

        var webRoot = string.IsNullOrWhiteSpace(_env.WebRootPath)
            ? Path.Combine(_env.ContentRootPath, "wwwroot")
            : _env.WebRootPath;
        var dir = Path.Combine(webRoot, "uploads", "chat");
        Directory.CreateDirectory(dir);

        var fileName = $"{Guid.NewGuid():N}{ext.ToLowerInvariant()}";
        var fullPath = Path.Combine(dir, fileName);
        await using (var fs = new FileStream(fullPath, FileMode.Create))
        {
            await file.CopyToAsync(fs, ct);
        }

        var url = $"{Request.Scheme}://{Request.Host}/uploads/chat/{fileName}";
        return Ok(ApiResult<object>.Ok(new { url }));
    }
}
