using KoreaAuto.Domain.Enums;

namespace KoreaAuto.Application.DTOs;

// ─── Car Catalog DTOs ─────────────────────────────────────────────────────────
public class CarSearchQuery
{
    public string? Q { get; set; }
    public string? Manufacturer { get; set; }
    public string? Model { get; set; }
    public int? YearFrom { get; set; }
    public int? YearTo { get; set; }
    public decimal? PriceFromEur { get; set; }
    public decimal? PriceToEur { get; set; }
    public long? PriceFromKrw { get; set; }
    public long? PriceToKrw { get; set; }
    public int? MileageFrom { get; set; }
    public int? MileageTo { get; set; }
    public string? Fuel { get; set; }
    public string? Transmission { get; set; }
    public string? BodyType { get; set; }
    public int? EngineCcFrom { get; set; }
    public int? EngineCcTo { get; set; }
    public string? Color { get; set; }
    public string? Drivetrain { get; set; }
    public string? Condition { get; set; }
    public int? Seats { get; set; }
    public string Sort { get; set; } = "newest"; // newest | oldest | priceAsc | priceDesc | mileageAsc | yearDesc | yearAsc
    public int Page { get; set; } = 0; // 0-based
    public int Count { get; set; } = 24;
    public bool IncludeHidden { get; set; } = false;
    public string Lang { get; set; } = "ar";
}

public class CarPriceDropDto
{
    public long? PreviousPriceKrw { get; set; }
    public decimal? PreviousPriceEur { get; set; }
    public DateTime? DroppedAt { get; set; }
}

public class CarSummaryDto
{
    public string Id { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public string Title { get; set; } = string.Empty;
    public string Brand { get; set; } = string.Empty;
    public string? BrandKo { get; set; }
    public string? ModelGroup { get; set; }
    public string Model { get; set; } = string.Empty;
    public string? ModelKo { get; set; }
    public string? Badge { get; set; }
    public string? BadgeKo { get; set; }
    public int? Year { get; set; }
    public string? YearMonthRaw { get; set; }
    public long? PriceKrw { get; set; }
    public decimal? PriceEur { get; set; }
    public decimal? PriceUsd { get; set; }
    public decimal? PriceYer { get; set; }
    public int? MileageKm { get; set; }
    public string? FuelType { get; set; }
    public string? FuelTypeKo { get; set; }
    public string? Transmission { get; set; }
    public string? BodyType { get; set; }
    public string? Color { get; set; }
    public string? Drivetrain { get; set; }
    public int? EngineCc { get; set; }
    public int? PowerPs { get; set; }
    public int? PowerKw { get; set; }
    public string? Region { get; set; }
    public bool? AccidentFree { get; set; }
    public string? ThumbnailUrl { get; set; }
    public List<string> Photos { get; set; } = new();
    public string? ListingUrl { get; set; }
    public CarPriceDropDto? PriceDrop { get; set; }
    public bool IsFeatured { get; set; }
    public bool IsSuggested { get; set; }
    public bool IsHidden { get; set; }
    public int ViewCount { get; set; }
    public bool IsFavorite { get; set; }
    public DateTime? LastUpdatedAt { get; set; }
}

public class CarInspectionDto
{
    public bool? AccidentFree { get; set; }
    public int? AccidentsCount { get; set; }
    public int? OwnerChanges { get; set; }
    public int? OwnDamageCount { get; set; }
    public long? OwnDamageCostKrw { get; set; }
    public string? Summary { get; set; }
    public Dictionary<string, string> Details { get; set; } = new();
}

public class CarDetailDto : CarSummaryDto
{
    public int? Seats { get; set; }
    public string? InteriorColor { get; set; }
    public string? Vin { get; set; }
    public string? Condition { get; set; }
    public string? SellType { get; set; }
    public string? DealerName { get; set; }
    public List<string> Options { get; set; } = new();
    public CarInspectionDto? Inspection { get; set; }
    public Dictionary<string, object?> RawSpecs { get; set; } = new();
    public bool IsAvailable { get; set; } = true;
    public bool IsStale { get; set; }
    public string? WhatsAppMessage { get; set; }
    public string? WhatsAppUrl { get; set; }
    public DateTime? ListedAt { get; set; }
    public string DataSourceAttribution { get; set; } = string.Empty;
}

public class CarSearchResultDto
{
    public int Total { get; set; }
    public int Page { get; set; }
    public int Count { get; set; }
    public List<CarSummaryDto> Results { get; set; } = new();
    public string Provider { get; set; } = string.Empty;
    public bool FromCache { get; set; }
    public bool IsStale { get; set; }
    public DateTime LastUpdatedAt { get; set; } = DateTime.UtcNow;
    public int? RemainingDailyQuota { get; set; }
    public string? Notice { get; set; }
    public string? Attribution { get; set; }
}

public class CarCountResultDto
{
    public int Total { get; set; }
    public string Provider { get; set; } = string.Empty;
    public bool FromCache { get; set; }
    public DateTime LastUpdatedAt { get; set; } = DateTime.UtcNow;
}

public class HomeFeedDto
{
    public List<CarSummaryDto> Featured { get; set; } = new();
    public List<CarSummaryDto> Latest { get; set; } = new();
    public List<CarSummaryDto> MostViewed { get; set; } = new();
    public List<CarSummaryDto> SpecialOffers { get; set; } = new();
    public List<CarSummaryDto> Suggested { get; set; } = new();
    public List<BrandSummaryDto> Brands { get; set; } = new();
    public bool IsProviderConfigured { get; set; }
    public string? ProviderErrorCode { get; set; }
    public string? ProviderNotice { get; set; }
    public string ActiveProvider { get; set; } = string.Empty;
    public DateTime? LastUpdatedAt { get; set; }
    public bool FromCache { get; set; }
    public bool IsStale { get; set; }
}

public class BrandSummaryDto
{
    public string Name { get; set; } = string.Empty;
    public string DisplayNameAr { get; set; } = string.Empty;
    public int Count { get; set; }
}

// ─── Auth DTOs ────────────────────────────────────────────────────────────────
public record RegisterRequest(string FullName, string Email, string PhoneNumber, string Password, string? PreferredLanguage = "ar");
public record LoginRequest(string Email, string Password);
public record ForgotPasswordRequest(string Email);
public record ResetPasswordRequest(string Email, string ResetToken, string NewPassword);
public record UpdateProfileRequest(string FullName, string PhoneNumber, string PreferredLanguage);
public record ChangePasswordRequest(string CurrentPassword, string NewPassword);

public class UserDto
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PhoneNumber { get; set; } = string.Empty;
    public string Role { get; set; } = "Customer";
    public string PreferredLanguage { get; set; } = "ar";
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? LastLoginAt { get; set; }
}

public class AuthResponseDto
{
    public string AccessToken { get; set; } = string.Empty;
    public DateTime ExpiresAt { get; set; }
    public UserDto User { get; set; } = new();
}

// ─── Favorites & Search History DTOs ──────────────────────────────────────────
public class AddFavoriteRequest
{
    public string ExternalCarId { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public string Title { get; set; } = string.Empty;
    public string Brand { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public int? Year { get; set; }
    public long? PriceKrw { get; set; }
    public decimal? PriceEur { get; set; }
    public string? ThumbnailUrl { get; set; }
    public int? MileageKm { get; set; }
    public string? FuelType { get; set; }
    public string? Transmission { get; set; }
}

public class FavoriteCarDto : AddFavoriteRequest
{
    public Guid Id { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class SearchHistoryDto
{
    public Guid Id { get; set; }
    public string QueryText { get; set; } = string.Empty;
    public string FiltersJson { get; set; } = "{}";
    public int ResultCount { get; set; }
    public DateTime CreatedAt { get; set; }
}

// ─── Orders / Requests DTOs ───────────────────────────────────────────────────
public class CreateCarRequestDto
{
    public string ExternalCarId { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public string CarTitle { get; set; } = string.Empty;
    public string Brand { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public int? Year { get; set; }
    public long? PriceKrw { get; set; }
    public decimal? PriceEur { get; set; }
    public string? ListingUrl { get; set; }
    public string? ThumbnailUrl { get; set; }
    public string? CustomerNote { get; set; }
    public string? CustomerPhone { get; set; }
    public string? DeliveryCity { get; set; }
}

public class UpdateCarRequestStatusDto
{
    public CarRequestStatus Status { get; set; }
    public string? AdminNote { get; set; }
    public decimal? QuotedPriceUsd { get; set; }
    public Guid? AssignedStaffId { get; set; }
}

public class CarRequestDto
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string CustomerEmail { get; set; } = string.Empty;
    public string ExternalCarId { get; set; } = string.Empty;
    public string Provider { get; set; } = string.Empty;
    public string CarTitle { get; set; } = string.Empty;
    public string Brand { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public int? Year { get; set; }
    public long? PriceKrw { get; set; }
    public decimal? PriceEur { get; set; }
    public string? ListingUrl { get; set; }
    public string? ThumbnailUrl { get; set; }
    public string? CustomerNote { get; set; }
    public string? CustomerPhone { get; set; }
    public string? DeliveryCity { get; set; }
    public CarRequestStatus Status { get; set; }
    public string StatusName { get; set; } = string.Empty;
    public string? AdminNote { get; set; }
    public decimal? QuotedPriceUsd { get; set; }
    public Guid? AssignedStaffId { get; set; }
    public string? AssignedStaffName { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

// ─── Chat DTOs ────────────────────────────────────────────────────────────────
public class CreateConversationRequest
{
    public Guid? CarRequestId { get; set; }
    public string? ExternalCarId { get; set; }
    public string? CarTitle { get; set; }
    public string? InitialMessage { get; set; }
}

public class SendMessageRequest
{
    public Guid ConversationId { get; set; }
    public string Content { get; set; } = string.Empty;
    public MessageType MessageType { get; set; } = MessageType.Text;
    public string? ImageUrl { get; set; }
}

public class AssignConversationRequest
{
    public Guid? StaffId { get; set; }
}

public class ChatConversationDto
{
    public Guid Id { get; set; }
    public Guid CustomerId { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string CustomerEmail { get; set; } = string.Empty;
    public Guid? CarRequestId { get; set; }
    public string? ExternalCarId { get; set; }
    public string? CarTitle { get; set; }
    public Guid? AssignedStaffId { get; set; }
    public string? AssignedStaffName { get; set; }
    public string? LastMessagePreview { get; set; }
    public DateTime LastMessageAt { get; set; }
    public int UnreadByCustomerCount { get; set; }
    public int UnreadByStaffCount { get; set; }
    public bool IsClosed { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class ChatMessageDto
{
    public Guid Id { get; set; }
    public Guid ConversationId { get; set; }
    public Guid SenderId { get; set; }
    public string SenderName { get; set; } = string.Empty;
    public string SenderRole { get; set; } = string.Empty;
    public MessageType MessageType { get; set; }
    public string Content { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public bool IsRead { get; set; }
    public DateTime? ReadAt { get; set; }
    public DateTime CreatedAt { get; set; }
}

// ─── Admin DTOs ───────────────────────────────────────────────────────────────
public class AdminDashboardStatsDto
{
    public int TotalUsers { get; set; }
    public int TotalCarsViewedOrCurated { get; set; }
    public int FeaturedCarsCount { get; set; }
    public int HiddenCarsCount { get; set; }
    public int TotalFavorites { get; set; }
    public int TotalRequests { get; set; }
    public int NewRequests { get; set; }
    public int ActiveConversations { get; set; }
    public int ApiRequestsToday { get; set; }
    public int? LastKnownRemainingQuota { get; set; }
    public int? LastKnownQuotaLimit { get; set; }
    public string ActiveProvider { get; set; } = string.Empty;
    public bool IsApiKeyConfigured { get; set; }
    public DateTime? LastSyncAt { get; set; }
    public int CacheEntriesCount { get; set; }
    public int CacheTotalHits { get; set; }
    public List<DailyUsageStatDto> UsageLast7Days { get; set; } = new();
    public List<RequestStatusCountDto> RequestsByStatus { get; set; } = new();
}

public class DailyUsageStatDto
{
    public string Date { get; set; } = string.Empty;
    public int ApiCalls { get; set; }
    public int Requests { get; set; }
    public int CarViews { get; set; }
}

public class RequestStatusCountDto
{
    public string Status { get; set; } = string.Empty;
    public int Count { get; set; }
}

public class CarCurationUpdateDto
{
    public string ExternalCarId { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public bool IsFeatured { get; set; }
    public bool IsSuggested { get; set; }
    public bool IsHidden { get; set; }
    public int DisplayOrder { get; set; }
    public string? CustomNote { get; set; }
    public string? CachedTitle { get; set; }
    public string? CachedBrand { get; set; }
    public int? CachedYear { get; set; }
    public long? CachedPriceKrw { get; set; }
    public string? CachedThumbnailUrl { get; set; }
}

public class CarCurationDto : CarCurationUpdateDto
{
    public Guid Id { get; set; }
    public int ViewCount { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class PublicAppConfigDto
{
    public string CompanyNameAr { get; set; } = "كوريا أوتو";
    public string CompanyNameEn { get; set; } = "KoreaAuto";
    public string WhatsAppNumber { get; set; } = string.Empty;
    public string DefaultCurrency { get; set; } = "USD";
    public string DefaultLanguage { get; set; } = "ar";
    public decimal KrwToUsdRate { get; set; } = 0.00072m;
    public decimal KrwToEurRate { get; set; } = 0.00067m;
    public decimal UsdToYerRate { get; set; } = 530m;
    public string ActiveProvider { get; set; } = "EncarApi";
    public bool IsApiKeyConfigured { get; set; }
    public bool NotificationsEnabled { get; set; }
    public string PrivacyPolicyAr { get; set; } = string.Empty;
    public string PrivacyPolicyEn { get; set; } = string.Empty;
    public string TermsAr { get; set; } = string.Empty;
    public string TermsEn { get; set; } = string.Empty;
}

public class AppSettingDto
{
    public string Key { get; set; } = string.Empty;
    public string Value { get; set; } = string.Empty;
    public bool IsSecret { get; set; }
    public bool HasValue { get; set; }
    public string Description { get; set; } = string.Empty;
    public DateTime UpdatedAt { get; set; }
}

public class UpdateSettingItemDto
{
    public string Key { get; set; } = string.Empty;
    public string Value { get; set; } = string.Empty;
}

public class UpdateUserAdminDto
{
    public UserRole? Role { get; set; }
    public bool? IsActive { get; set; }
}

public class ProviderStatusDto
{
    public string ActiveProvider { get; set; } = string.Empty;
    public bool IsApiKeyConfigured { get; set; }
    public string BaseUrl { get; set; } = string.Empty;
    public int RequestsToday { get; set; }
    public int? RemainingQuota { get; set; }
    public int? QuotaLimit { get; set; }
    public string? QuotaReset { get; set; }
    public string? LastError { get; set; }
    public DateTime? LastSuccessAt { get; set; }
    public int CacheEntries { get; set; }
}

public class AdminUserSummaryDto : UserDto
{
    public int RequestsCount { get; set; }
    public int FavoritesCount { get; set; }
}
