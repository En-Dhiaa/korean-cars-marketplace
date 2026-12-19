using KoreaAuto.Application.Interfaces;
using KoreaAuto.Infrastructure.Persistence;
using KoreaAuto.Infrastructure.Providers;
using KoreaAuto.Infrastructure.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace KoreaAuto.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration config)
    {
        var dbProvider = (config["Database:Provider"] ?? "Sqlite").Trim();
        var connStr = config.GetConnectionString("DefaultConnection");

        if (dbProvider.Equals("PostgreSQL", StringComparison.OrdinalIgnoreCase) ||
            dbProvider.Equals("Postgres", StringComparison.OrdinalIgnoreCase) ||
            (!string.IsNullOrWhiteSpace(connStr) && (connStr.Contains("Host=", StringComparison.OrdinalIgnoreCase) || connStr.StartsWith("postgres", StringComparison.OrdinalIgnoreCase))))
        {
            if (string.IsNullOrWhiteSpace(connStr))
                throw new InvalidOperationException("PostgreSQL selected but ConnectionStrings:DefaultConnection is empty.");
            services.AddDbContext<KoreaAutoDbContext>(o => o.UseNpgsql(connStr));
        }
        else
        {
            var sqliteConn = string.IsNullOrWhiteSpace(connStr) ? "Data Source=koreaauto.db" : connStr;
            services.AddDbContext<KoreaAutoDbContext>(o => o.UseSqlite(sqliteConn));
        }

        services.AddHttpClient<EncarApiProvider>(client =>
        {
            client.Timeout = TimeSpan.FromSeconds(20);
        });
        services.AddHttpClient<EncarDataProvider>(client =>
        {
            client.Timeout = TimeSpan.FromSeconds(20);
        });

        services.AddScoped<ICarDataProvider>(sp => sp.GetRequiredService<EncarApiProvider>());
        services.AddScoped<ICarDataProvider>(sp => sp.GetRequiredService<EncarDataProvider>());
        services.AddScoped<CarProviderFactory>();

        services.AddScoped<ISettingsService, SettingsService>();
        services.AddScoped<IJwtTokenService, JwtTokenService>();
        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<ICarCatalogService, CarCatalogService>();
        services.AddScoped<IChatService, ChatService>();

        services.AddHostedService<CacheCleanupBackgroundService>();

        return services;
    }
}
