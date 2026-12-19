using System.Security.Claims;
using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace KoreaAuto.Api.Hubs;

[Authorize]
public class ChatHub : Hub
{
    public const string StaffGroup = "role:staff";
    private readonly IChatService _chat;

    public ChatHub(IChatService chat)
    {
        _chat = chat;
    }

    public override async Task OnConnectedAsync()
    {
        var role = Context.User?.FindFirstValue(ClaimTypes.Role);
        if (role is "Admin" or "Staff")
            await Groups.AddToGroupAsync(Context.ConnectionId, StaffGroup);
        await base.OnConnectedAsync();
    }

    public async Task JoinConversation(string conversationId)
    {
        if (!Guid.TryParse(conversationId, out var convId)) return;
        var userId = GetUserId();
        var isStaff = IsStaffOrAdmin();
        var access = await _chat.GetMessagesAsync(convId, userId, isStaff);
        if (access.Success)
            await Groups.AddToGroupAsync(Context.ConnectionId, GroupName(convId));
    }

    public Task LeaveConversation(string conversationId)
    {
        if (!Guid.TryParse(conversationId, out var convId)) return Task.CompletedTask;
        return Groups.RemoveFromGroupAsync(Context.ConnectionId, GroupName(convId));
    }

    public async Task<ChatMessageDto?> SendMessage(SendMessageRequest req)
    {
        var userId = GetUserId();
        var res = await _chat.SendMessageAsync(userId, req);
        if (!res.Success || res.Data == null)
            throw new HubException(res.Message ?? "Could not send message.");

        await Clients.Group(GroupName(req.ConversationId)).SendAsync("ReceiveMessage", res.Data);
        await Clients.Group(StaffGroup).SendAsync("ConversationUpdated", new { conversationId = req.ConversationId, message = res.Data });
        return res.Data;
    }

    public async Task MarkAsRead(string conversationId)
    {
        if (!Guid.TryParse(conversationId, out var convId)) return;
        var userId = GetUserId();
        var isStaff = IsStaffOrAdmin();
        var res = await _chat.MarkAsReadAsync(convId, userId, isStaff);
        if (res.Success)
            await Clients.Group(GroupName(convId)).SendAsync("MessagesRead", new { conversationId = convId, readerId = userId, readAt = DateTime.UtcNow });
    }

    public static string GroupName(Guid conversationId) => $"conv:{conversationId}";

    private Guid GetUserId()
    {
        var raw = Context.User?.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(raw, out var id) ? id : throw new HubException("Unauthorized");
    }

    private bool IsStaffOrAdmin()
    {
        var role = Context.User?.FindFirstValue(ClaimTypes.Role);
        return role is "Admin" or "Staff";
    }
}
