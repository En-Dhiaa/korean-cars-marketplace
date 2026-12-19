using KoreaAuto.Domain.Enums;

namespace KoreaAuto.Domain.Entities;

public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PhoneNumber { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public UserRole Role { get; set; } = UserRole.Customer;
    public string PreferredLanguage { get; set; } = "ar";
    public bool IsActive { get; set; } = true;
    public string? PasswordResetTokenHash { get; set; }
    public DateTime? PasswordResetExpiresAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? LastLoginAt { get; set; }

    public ICollection<FavoriteCar> Favorites { get; set; } = new List<FavoriteCar>();
    public ICollection<SearchHistoryItem> SearchHistory { get; set; } = new List<SearchHistoryItem>();
    public ICollection<CarRequest> Requests { get; set; } = new List<CarRequest>();
}

public class FavoriteCar
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;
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
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class SearchHistoryItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;
    public string QueryText { get; set; } = string.Empty;
    public string FiltersJson { get; set; } = "{}";
    public int ResultCount { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class CarRequest
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User User { get; set; } = null!;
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
    public CarRequestStatus Status { get; set; } = CarRequestStatus.New;
    public string? AdminNote { get; set; }
    public decimal? QuotedPriceUsd { get; set; }
    public Guid? AssignedStaffId { get; set; }
    public User? AssignedStaff { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}

public class ChatConversation
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CustomerId { get; set; }
    public User Customer { get; set; } = null!;
    public Guid? CarRequestId { get; set; }
    public CarRequest? CarRequest { get; set; }
    public string? ExternalCarId { get; set; }
    public string? CarTitle { get; set; }
    public Guid? AssignedStaffId { get; set; }
    public User? AssignedStaff { get; set; }
    public string? LastMessagePreview { get; set; }
    public DateTime LastMessageAt { get; set; } = DateTime.UtcNow;
    public int UnreadByCustomerCount { get; set; }
    public int UnreadByStaffCount { get; set; }
    public bool IsClosed { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<ChatMessage> Messages { get; set; } = new List<ChatMessage>();
}

public class ChatMessage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ConversationId { get; set; }
    public ChatConversation Conversation { get; set; } = null!;
    public Guid SenderId { get; set; }
    public User Sender { get; set; } = null!;
    public UserRole SenderRole { get; set; }
    public MessageType MessageType { get; set; } = MessageType.Text;
    public string Content { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public bool IsRead { get; set; }
    public DateTime? ReadAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class CarCuration
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string ExternalCarId { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public bool IsFeatured { get; set; }
    public bool IsSuggested { get; set; }
    public bool IsHidden { get; set; }
    public int DisplayOrder { get; set; }
    public string? CustomNote { get; set; }
    public int ViewCount { get; set; }
    public string? CachedTitle { get; set; }
    public string? CachedBrand { get; set; }
    public int? CachedYear { get; set; }
    public long? CachedPriceKrw { get; set; }
    public string? CachedThumbnailUrl { get; set; }
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}

public class ApiCacheEntry
{
    public string CacheKey { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public string ResponseJson { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime ExpiresAt { get; set; }
    public int HitCount { get; set; }
}

public class ProviderQuotaLog
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Provider { get; set; } = "EncarApi";
    public string Endpoint { get; set; } = string.Empty;
    public int HttpStatus { get; set; }
    public int? RateLimitLimit { get; set; }
    public int? RateLimitRemaining { get; set; }
    public string? RateLimitReset { get; set; }
    public int DurationMs { get; set; }
    public string? ErrorMessage { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class AppSetting
{
    public string Key { get; set; } = string.Empty;
    public string Value { get; set; } = string.Empty;
    public bool IsSecret { get; set; }
    public string Description { get; set; } = string.Empty;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    public Guid? UpdatedByUserId { get; set; }
}

public class AuditLog
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid? UserId { get; set; }
    public string Action { get; set; } = string.Empty;
    public string EntityType { get; set; } = string.Empty;
    public string? EntityId { get; set; }
    public string? Details { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class CarViewEvent
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string ExternalCarId { get; set; } = string.Empty;
    public string Provider { get; set; } = "EncarApi";
    public Guid? UserId { get; set; }
    public string? Title { get; set; }
    public string? Brand { get; set; }
    public int? Year { get; set; }
    public long? PriceKrw { get; set; }
    public string? ThumbnailUrl { get; set; }
    public DateTime ViewedAt { get; set; } = DateTime.UtcNow;
}
