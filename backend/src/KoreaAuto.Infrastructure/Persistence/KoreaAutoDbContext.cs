using KoreaAuto.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace KoreaAuto.Infrastructure.Persistence;

public class KoreaAutoDbContext : DbContext
{
    public KoreaAutoDbContext(DbContextOptions<KoreaAutoDbContext> options) : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<FavoriteCar> Favorites => Set<FavoriteCar>();
    public DbSet<SearchHistoryItem> SearchHistory => Set<SearchHistoryItem>();
    public DbSet<CarRequest> CarRequests => Set<CarRequest>();
    public DbSet<ChatConversation> ChatConversations => Set<ChatConversation>();
    public DbSet<ChatMessage> ChatMessages => Set<ChatMessage>();
    public DbSet<CarCuration> CarCurations => Set<CarCuration>();
    public DbSet<ApiCacheEntry> ApiCacheEntries => Set<ApiCacheEntry>();
    public DbSet<ProviderQuotaLog> ProviderQuotaLogs => Set<ProviderQuotaLog>();
    public DbSet<AppSetting> AppSettings => Set<AppSetting>();
    public DbSet<AuditLog> AuditLogs => Set<AuditLog>();
    public DbSet<CarViewEvent> CarViewEvents => Set<CarViewEvent>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        base.OnModelCreating(b);

        b.Entity<User>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => x.Email).IsUnique();
            e.Property(x => x.Email).HasMaxLength(200).IsRequired();
            e.Property(x => x.FullName).HasMaxLength(150).IsRequired();
            e.Property(x => x.PhoneNumber).HasMaxLength(50);
            e.Property(x => x.PreferredLanguage).HasMaxLength(10).HasDefaultValue("ar");
        });

        b.Entity<FavoriteCar>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.UserId, x.ExternalCarId, x.Provider }).IsUnique();
            e.Property(x => x.ExternalCarId).HasMaxLength(100).IsRequired();
            e.Property(x => x.Provider).HasMaxLength(40).IsRequired();
            e.Property(x => x.PriceEur).HasPrecision(18, 2);
            e.HasOne(x => x.User).WithMany(u => u.Favorites).HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        b.Entity<SearchHistoryItem>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.UserId, x.CreatedAt });
            e.Property(x => x.QueryText).HasMaxLength(300);
            e.HasOne(x => x.User).WithMany(u => u.SearchHistory).HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        b.Entity<CarRequest>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.UserId, x.CreatedAt });
            e.HasIndex(x => x.Status);
            e.Property(x => x.ExternalCarId).HasMaxLength(100).IsRequired();
            e.Property(x => x.Provider).HasMaxLength(40).IsRequired();
            e.Property(x => x.PriceEur).HasPrecision(18, 2);
            e.Property(x => x.QuotedPriceUsd).HasPrecision(18, 2);
            e.HasOne(x => x.User).WithMany(u => u.Requests).HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            e.HasOne(x => x.AssignedStaff).WithMany().HasForeignKey(x => x.AssignedStaffId).OnDelete(DeleteBehavior.SetNull);
        });

        b.Entity<ChatConversation>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.CustomerId, x.LastMessageAt });
            e.HasIndex(x => x.CarRequestId);
            e.HasOne(x => x.Customer).WithMany().HasForeignKey(x => x.CustomerId).OnDelete(DeleteBehavior.Cascade);
            e.HasOne(x => x.AssignedStaff).WithMany().HasForeignKey(x => x.AssignedStaffId).OnDelete(DeleteBehavior.SetNull);
            e.HasOne(x => x.CarRequest).WithMany().HasForeignKey(x => x.CarRequestId).OnDelete(DeleteBehavior.SetNull);
        });

        b.Entity<ChatMessage>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.ConversationId, x.CreatedAt });
            e.Property(x => x.Content).HasMaxLength(4000);
            e.HasOne(x => x.Conversation).WithMany(c => c.Messages).HasForeignKey(x => x.ConversationId).OnDelete(DeleteBehavior.Cascade);
            e.HasOne(x => x.Sender).WithMany().HasForeignKey(x => x.SenderId).OnDelete(DeleteBehavior.Restrict);
        });

        b.Entity<CarCuration>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.ExternalCarId, x.Provider }).IsUnique();
            e.HasIndex(x => x.IsFeatured);
            e.HasIndex(x => x.IsHidden);
            e.Property(x => x.ExternalCarId).HasMaxLength(100).IsRequired();
            e.Property(x => x.Provider).HasMaxLength(40).IsRequired();
        });

        b.Entity<ApiCacheEntry>(e =>
        {
            e.HasKey(x => x.CacheKey);
            e.HasIndex(x => x.ExpiresAt);
            e.Property(x => x.CacheKey).HasMaxLength(500);
            e.Property(x => x.Provider).HasMaxLength(40);
        });

        b.Entity<ProviderQuotaLog>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.Provider, x.CreatedAt });
            e.Property(x => x.Provider).HasMaxLength(40);
            e.Property(x => x.Endpoint).HasMaxLength(300);
        });

        b.Entity<AppSetting>(e =>
        {
            e.HasKey(x => x.Key);
            e.Property(x => x.Key).HasMaxLength(120);
        });

        b.Entity<AuditLog>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => x.CreatedAt);
            e.Property(x => x.Action).HasMaxLength(120);
            e.Property(x => x.EntityType).HasMaxLength(100);
        });

        b.Entity<CarViewEvent>(e =>
        {
            e.HasKey(x => x.Id);
            e.HasIndex(x => new { x.ExternalCarId, x.ViewedAt });
            e.HasIndex(x => x.ViewedAt);
            e.Property(x => x.ExternalCarId).HasMaxLength(100);
        });
    }
}
