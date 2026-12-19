using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Domain.Enums;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Infrastructure.Services;

public class ChatService : IChatService
{
    private readonly KoreaAutoDbContext _db;

    public ChatService(KoreaAutoDbContext db)
    {
        _db = db;
    }

    public async Task<ApiResult<ChatConversationDto>> CreateOrGetConversationAsync(Guid customerId, CreateConversationRequest req, CancellationToken ct = default)
    {
        var query = _db.ChatConversations
            .Include(c => c.Customer)
            .Include(c => c.AssignedStaff)
            .Where(c => c.CustomerId == customerId && !c.IsClosed);

        ChatConversation? conv = null;
        if (req.CarRequestId.HasValue)
            conv = await query.FirstOrDefaultAsync(c => c.CarRequestId == req.CarRequestId, ct);
        else if (!string.IsNullOrWhiteSpace(req.ExternalCarId))
            conv = await query.FirstOrDefaultAsync(c => c.ExternalCarId == req.ExternalCarId, ct);
        else
            conv = await query.FirstOrDefaultAsync(c => c.CarRequestId == null && c.ExternalCarId == null, ct);

        if (conv == null)
        {
            conv = new ChatConversation
            {
                CustomerId = customerId,
                CarRequestId = req.CarRequestId,
                ExternalCarId = req.ExternalCarId?.Trim(),
                CarTitle = req.CarTitle?.Trim(),
                LastMessageAt = DateTime.UtcNow,
                CreatedAt = DateTime.UtcNow
            };
            _db.ChatConversations.Add(conv);
            await _db.SaveChangesAsync(ct);

            await _db.Entry(conv).Reference(c => c.Customer).LoadAsync(ct);
        }

        if (!string.IsNullOrWhiteSpace(req.InitialMessage))
        {
            await SendMessageAsync(customerId, new SendMessageRequest
            {
                ConversationId = conv.Id,
                Content = req.InitialMessage.Trim(),
                MessageType = MessageType.Text
            }, ct);
            conv = await _db.ChatConversations
                .Include(c => c.Customer)
                .Include(c => c.AssignedStaff)
                .FirstAsync(c => c.Id == conv.Id, ct);
        }

        return ApiResult<ChatConversationDto>.Ok(MapConversation(conv));
    }

    public async Task<ApiResult<List<ChatConversationDto>>> GetUserConversationsAsync(Guid userId, bool isStaffOrAdmin, CancellationToken ct = default)
    {
        IQueryable<ChatConversation> q = _db.ChatConversations
            .AsNoTracking()
            .Include(c => c.Customer)
            .Include(c => c.AssignedStaff);

        if (!isStaffOrAdmin)
            q = q.Where(c => c.CustomerId == userId);

        var items = await q.OrderByDescending(c => c.LastMessageAt).ToListAsync(ct);
        return ApiResult<List<ChatConversationDto>>.Ok(items.Select(MapConversation).ToList());
    }

    public async Task<ApiResult<List<ChatMessageDto>>> GetMessagesAsync(Guid conversationId, Guid requesterId, bool isStaffOrAdmin, CancellationToken ct = default)
    {
        var conv = await _db.ChatConversations.AsNoTracking().FirstOrDefaultAsync(c => c.Id == conversationId, ct);
        if (conv == null) return ApiResult<List<ChatMessageDto>>.Fail("NOT_FOUND", "Conversation not found.", 404);
        if (!isStaffOrAdmin && conv.CustomerId != requesterId)
            return ApiResult<List<ChatMessageDto>>.Fail("FORBIDDEN", "Access denied to this conversation.", 403);

        var msgs = await _db.ChatMessages
            .AsNoTracking()
            .Include(m => m.Sender)
            .Where(m => m.ConversationId == conversationId)
            .OrderBy(m => m.CreatedAt)
            .ToListAsync(ct);

        return ApiResult<List<ChatMessageDto>>.Ok(msgs.Select(MapMessage).ToList());
    }

    public async Task<ApiResult<ChatMessageDto>> SendMessageAsync(Guid senderId, SendMessageRequest req, CancellationToken ct = default)
    {
        if (req.MessageType == MessageType.Text && string.IsNullOrWhiteSpace(req.Content))
            return ApiResult<ChatMessageDto>.Fail("VALIDATION_ERROR", "Message content cannot be empty.", 400);
        if (req.MessageType == MessageType.Image && string.IsNullOrWhiteSpace(req.ImageUrl))
            return ApiResult<ChatMessageDto>.Fail("VALIDATION_ERROR", "Image URL is required for image messages.", 400);

        var conv = await _db.ChatConversations.FirstOrDefaultAsync(c => c.Id == req.ConversationId, ct);
        if (conv == null) return ApiResult<ChatMessageDto>.Fail("NOT_FOUND", "Conversation not found.", 404);

        var sender = await _db.Users.FirstOrDefaultAsync(u => u.Id == senderId, ct);
        if (sender == null) return ApiResult<ChatMessageDto>.Fail("NOT_FOUND", "Sender not found.", 404);

        var isStaff = sender.Role is UserRole.Staff or UserRole.Admin;
        if (!isStaff && conv.CustomerId != senderId)
            return ApiResult<ChatMessageDto>.Fail("FORBIDDEN", "You cannot send messages in this conversation.", 403);

        var msg = new ChatMessage
        {
            ConversationId = conv.Id,
            SenderId = sender.Id,
            SenderRole = sender.Role,
            MessageType = req.MessageType,
            Content = req.Content?.Trim() ?? "",
            ImageUrl = req.ImageUrl?.Trim(),
            IsRead = false,
            CreatedAt = DateTime.UtcNow
        };
        _db.ChatMessages.Add(msg);

        conv.LastMessageAt = msg.CreatedAt;
        conv.LastMessagePreview = req.MessageType == MessageType.Image ? "[Image]" : (msg.Content.Length > 100 ? msg.Content[..100] + "…" : msg.Content);
        if (isStaff)
        {
            conv.UnreadByCustomerCount++;
            conv.AssignedStaffId ??= sender.Id;
        }
        else
        {
            conv.UnreadByStaffCount++;
        }

        await _db.SaveChangesAsync(ct);

        return ApiResult<ChatMessageDto>.Ok(new ChatMessageDto
        {
            Id = msg.Id,
            ConversationId = msg.ConversationId,
            SenderId = sender.Id,
            SenderName = sender.FullName,
            SenderRole = sender.Role.ToString(),
            MessageType = msg.MessageType,
            Content = msg.Content,
            ImageUrl = msg.ImageUrl,
            IsRead = msg.IsRead,
            ReadAt = msg.ReadAt,
            CreatedAt = msg.CreatedAt
        });
    }

    public async Task<ApiResult<int>> MarkAsReadAsync(Guid conversationId, Guid readerId, bool isStaffOrAdmin, CancellationToken ct = default)
    {
        var conv = await _db.ChatConversations.FirstOrDefaultAsync(c => c.Id == conversationId, ct);
        if (conv == null) return ApiResult<int>.Fail("NOT_FOUND", "Conversation not found.", 404);
        if (!isStaffOrAdmin && conv.CustomerId != readerId)
            return ApiResult<int>.Fail("FORBIDDEN", "Access denied.", 403);

        var unread = await _db.ChatMessages
            .Where(m => m.ConversationId == conversationId && !m.IsRead && m.SenderId != readerId)
            .ToListAsync(ct);

        var now = DateTime.UtcNow;
        foreach (var m in unread)
        {
            m.IsRead = true;
            m.ReadAt = now;
        }

        if (isStaffOrAdmin) conv.UnreadByStaffCount = 0;
        else conv.UnreadByCustomerCount = 0;

        await _db.SaveChangesAsync(ct);
        return ApiResult<int>.Ok(unread.Count);
    }

    public async Task<ApiResult<ChatConversationDto>> AssignStaffAsync(Guid conversationId, Guid? staffId, Guid adminId, CancellationToken ct = default)
    {
        var conv = await _db.ChatConversations.Include(c => c.Customer).Include(c => c.AssignedStaff)
            .FirstOrDefaultAsync(c => c.Id == conversationId, ct);
        if (conv == null) return ApiResult<ChatConversationDto>.Fail("NOT_FOUND", "Conversation not found.", 404);

        if (staffId.HasValue)
        {
            var staff = await _db.Users.FirstOrDefaultAsync(u => u.Id == staffId.Value && (u.Role == UserRole.Staff || u.Role == UserRole.Admin), ct);
            if (staff == null) return ApiResult<ChatConversationDto>.Fail("INVALID_STAFF", "Selected user is not a staff or admin member.", 400);
            conv.AssignedStaffId = staff.Id;
        }
        else
        {
            conv.AssignedStaffId = null;
        }

        _db.AuditLogs.Add(new AuditLog
        {
            UserId = adminId,
            Action = "ConversationAssigned",
            EntityType = "ChatConversation",
            EntityId = conv.Id.ToString(),
            Details = $"AssignedStaffId={staffId}"
        });

        await _db.SaveChangesAsync(ct);
        await _db.Entry(conv).Reference(c => c.AssignedStaff).LoadAsync(ct);
        return ApiResult<ChatConversationDto>.Ok(MapConversation(conv));
    }

    private static ChatConversationDto MapConversation(ChatConversation c) => new()
    {
        Id = c.Id,
        CustomerId = c.CustomerId,
        CustomerName = c.Customer?.FullName ?? "",
        CustomerEmail = c.Customer?.Email ?? "",
        CarRequestId = c.CarRequestId,
        ExternalCarId = c.ExternalCarId,
        CarTitle = c.CarTitle,
        AssignedStaffId = c.AssignedStaffId,
        AssignedStaffName = c.AssignedStaff?.FullName,
        LastMessagePreview = c.LastMessagePreview,
        LastMessageAt = c.LastMessageAt,
        UnreadByCustomerCount = c.UnreadByCustomerCount,
        UnreadByStaffCount = c.UnreadByStaffCount,
        IsClosed = c.IsClosed,
        CreatedAt = c.CreatedAt
    };

    private static ChatMessageDto MapMessage(ChatMessage m) => new()
    {
        Id = m.Id,
        ConversationId = m.ConversationId,
        SenderId = m.SenderId,
        SenderName = m.Sender?.FullName ?? "",
        SenderRole = m.SenderRole.ToString(),
        MessageType = m.MessageType,
        Content = m.Content,
        ImageUrl = m.ImageUrl,
        IsRead = m.IsRead,
        ReadAt = m.ReadAt,
        CreatedAt = m.CreatedAt
    };
}
