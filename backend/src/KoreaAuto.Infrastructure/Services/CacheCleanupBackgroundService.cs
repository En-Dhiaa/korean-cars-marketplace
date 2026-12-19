using KoreaAuto.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace KoreaAuto.Infrastructure.Services;

/// <summary>
/// Periodically purges stale API cache entries older than 7 days to keep DB lean
/// while preserving recent stale entries for graceful 429/503 fallback.
/// </summary>
public class CacheCleanupBackgroundService : BackgroundService
{
    private readonly IServiceProvider _services;
    private readonly ILogger<CacheCleanupBackgroundService> _logger;

    public CacheCleanupBackgroundService(IServiceProvider services, ILogger<CacheCleanupBackgroundService> logger)
    {
        _services = services;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(TimeSpan.FromHours(6), stoppingToken);
                using var scope = _services.CreateScope();
                var db = scope.ServiceProvider.GetRequiredService<KoreaAutoDbContext>();
                var cutoff = DateTime.UtcNow.AddDays(-7);
                var expired = await db.ApiCacheEntries.Where(c => c.ExpiresAt < cutoff).ToListAsync(stoppingToken);
                if (expired.Count > 0)
                {
                    db.ApiCacheEntries.RemoveRange(expired);
                    await db.SaveChangesAsync(stoppingToken);
                    _logger.LogInformation("Purged {Count} old API cache entries.", expired.Count);
                }
            }
            catch (TaskCanceledException) { break; }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Error during scheduled cache cleanup.");
            }
        }
    }
}
