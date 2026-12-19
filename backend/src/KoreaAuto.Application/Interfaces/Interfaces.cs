using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Domain.Entities;

namespace KoreaAuto.Application.Interfaces;

/// <summary>
/// Pluggable automotive listing source interface so external API providers
/// (encar-api.com, encardata.com, or future official partners) can be swapped
/// without changing business logic or mobile clients.
/// </summary>
public interface ICarDataProvider
{
    string ProviderName { get; }
    Task<bool> IsConfiguredAsync(CancellationToken ct = default);
    Task<ApiResult<CarSearchResultDto>> SearchCarsAsync(CarSearchQuery query, CancellationToken ct = default);
    Task<ApiResult<CarDetailDto>> GetCarByIdAsync(string externalId, string lang = "ar", CancellationToken ct = default);
    Task<ApiResult<CarCountResultDto>> CountCarsAsync(CarSearchQuery query, CancellationToken ct = default);
    Task<ApiResult<string>> TestConnectionAsync(CancellationToken ct = default);
}

public interface ICarCatalogService
{
    Task<ApiResult<HomeFeedDto>> GetHomeFeedAsync(Guid? userId, string lang = "ar", CancellationToken ct = default);
    Task<ApiResult<CarSearchResultDto>> SearchAsync(CarSearchQuery query, Guid? userId, CancellationToken ct = default);
    Task<ApiResult<CarDetailDto>> GetDetailsAsync(string externalId, Guid? userId, string lang = "ar", CancellationToken ct = default);
    Task<ApiResult<CarCountResultDto>> CountAsync(CarSearchQuery query, CancellationToken ct = default);
    Task<List<BrandSummaryDto>> GetAvailableBrandsAsync(CancellationToken ct = default);
    Task<ProviderStatusDto> GetProviderStatusAsync(CancellationToken ct = default);
    Task<ApiResult<string>> TestActiveProviderAsync(CancellationToken ct = default);
    Task<int> ClearCacheAsync(CancellationToken ct = default);
}

public interface IAuthService
{
    Task<ApiResult<AuthResponseDto>> RegisterAsync(RegisterRequest req, CancellationToken ct = default);
    Task<ApiResult<AuthResponseDto>> LoginAsync(LoginRequest req, CancellationToken ct = default);
    Task<ApiResult<string>> ForgotPasswordAsync(ForgotPasswordRequest req, CancellationToken ct = default);
    Task<ApiResult<bool>> ResetPasswordAsync(ResetPasswordRequest req, CancellationToken ct = default);
    Task<ApiResult<UserDto>> GetProfileAsync(Guid userId, CancellationToken ct = default);
    Task<ApiResult<UserDto>> UpdateProfileAsync(Guid userId, UpdateProfileRequest req, CancellationToken ct = default);
    Task<ApiResult<bool>> ChangePasswordAsync(Guid userId, ChangePasswordRequest req, CancellationToken ct = default);
}

public interface ISettingsService
{
    Task<string> GetValueAsync(string key, string fallback = "", CancellationToken ct = default);
    Task<decimal> GetDecimalAsync(string key, decimal fallback, CancellationToken ct = default);
    Task<int> GetIntAsync(string key, int fallback, CancellationToken ct = default);
    Task<bool> GetBoolAsync(string key, bool fallback, CancellationToken ct = default);
    Task<PublicAppConfigDto> GetPublicConfigAsync(CancellationToken ct = default);
    Task<List<AppSettingDto>> GetAllForAdminAsync(CancellationToken ct = default);
    Task<ApiResult<bool>> UpdateSettingsAsync(List<UpdateSettingItemDto> items, Guid adminUserId, CancellationToken ct = default);
}

public interface IJwtTokenService
{
    (string Token, DateTime ExpiresAt) GenerateToken(User user);
}

public interface IChatService
{
    Task<ApiResult<ChatConversationDto>> CreateOrGetConversationAsync(Guid customerId, CreateConversationRequest req, CancellationToken ct = default);
    Task<ApiResult<List<ChatConversationDto>>> GetUserConversationsAsync(Guid userId, bool isStaffOrAdmin, CancellationToken ct = default);
    Task<ApiResult<List<ChatMessageDto>>> GetMessagesAsync(Guid conversationId, Guid requesterId, bool isStaffOrAdmin, CancellationToken ct = default);
    Task<ApiResult<ChatMessageDto>> SendMessageAsync(Guid senderId, SendMessageRequest req, CancellationToken ct = default);
    Task<ApiResult<int>> MarkAsReadAsync(Guid conversationId, Guid readerId, bool isStaffOrAdmin, CancellationToken ct = default);
    Task<ApiResult<ChatConversationDto>> AssignStaffAsync(Guid conversationId, Guid? staffId, Guid adminId, CancellationToken ct = default);
}
