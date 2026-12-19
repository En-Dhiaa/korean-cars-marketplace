using KoreaAuto.Application.Common;
using KoreaAuto.Application.DTOs;
using KoreaAuto.Application.Interfaces;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;

namespace KoreaAuto.Infrastructure.Services;

public class SettingsService : ISettingsService
{
    private readonly KoreaAutoDbContext _db;
    private readonly IConfiguration _config;

    public SettingsService(KoreaAutoDbContext db, IConfiguration config)
    {
        _db = db;
        _config = config;
    }

    public async Task<string> GetValueAsync(string key, string fallback = "", CancellationToken ct = default)
    {
        var row = await _db.AppSettings.AsNoTracking().FirstOrDefaultAsync(s => s.Key == key, ct);
        return row != null ? row.Value : fallback;
    }

    public async Task<decimal> GetDecimalAsync(string key, decimal fallback, CancellationToken ct = default)
    {
        var val = await GetValueAsync(key, "", ct);
        return decimal.TryParse(val, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var d) ? d : fallback;
    }

    public async Task<int> GetIntAsync(string key, int fallback, CancellationToken ct = default)
    {
        var val = await GetValueAsync(key, "", ct);
        return int.TryParse(val, out var i) ? i : fallback;
    }

    public async Task<bool> GetBoolAsync(string key, bool fallback, CancellationToken ct = default)
    {
        var val = await GetValueAsync(key, "", ct);
        return bool.TryParse(val, out var b) ? b : fallback;
    }

    public async Task<PublicAppConfigDto> GetPublicConfigAsync(CancellationToken ct = default)
    {
        var all = await _db.AppSettings.AsNoTracking().ToDictionaryAsync(s => s.Key, s => s.Value, ct);
        string G(string k, string fb) => all.TryGetValue(k, out var v) ? v : fb;
        decimal GD(string k, decimal fb) => decimal.TryParse(G(k, ""), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var d) ? d : fb;

        var active = G(SettingKeys.ActiveProvider, "EncarApi");
        var keyConfigured = active.Equals("EncarData", StringComparison.OrdinalIgnoreCase)
            ? !string.IsNullOrWhiteSpace(_config["CarProvider:EncarDataApiKey"]) || !string.IsNullOrWhiteSpace(G(SettingKeys.EncarDataApiKey, ""))
            : !string.IsNullOrWhiteSpace(_config["CarProvider:EncarApiKey"]) || !string.IsNullOrWhiteSpace(_config["CarProvider:ApiKey"]) || !string.IsNullOrWhiteSpace(G(SettingKeys.EncarApiKey, ""));

        return new PublicAppConfigDto
        {
            CompanyNameAr = G(SettingKeys.CompanyNameAr, "كوريا أوتو"),
            CompanyNameEn = G(SettingKeys.CompanyNameEn, "KoreaAuto"),
            WhatsAppNumber = G(SettingKeys.WhatsAppNumber, ""),
            DefaultCurrency = G(SettingKeys.DefaultCurrency, "USD"),
            DefaultLanguage = G(SettingKeys.DefaultLanguage, "ar"),
            KrwToUsdRate = GD(SettingKeys.KrwToUsdRate, 0.00072m),
            KrwToEurRate = GD(SettingKeys.KrwToEurRate, 0.00067m),
            UsdToYerRate = GD(SettingKeys.UsdToYerRate, 530m),
            ActiveProvider = active,
            IsApiKeyConfigured = keyConfigured,
            NotificationsEnabled = bool.TryParse(G(SettingKeys.NotificationsEnabled, "false"), out var ne) && ne,
            PrivacyPolicyAr = G(SettingKeys.PrivacyPolicyAr, ""),
            PrivacyPolicyEn = G(SettingKeys.PrivacyPolicyEn, ""),
            TermsAr = G(SettingKeys.TermsAr, ""),
            TermsEn = G(SettingKeys.TermsEn, "")
        };
    }

    public async Task<List<AppSettingDto>> GetAllForAdminAsync(CancellationToken ct = default)
    {
        var items = await _db.AppSettings.AsNoTracking().OrderBy(s => s.Key).ToListAsync(ct);
        return items.Select(s => new AppSettingDto
        {
            Key = s.Key,
            Value = s.IsSecret ? MaskSecret(s.Value) : s.Value,
            IsSecret = s.IsSecret,
            HasValue = !string.IsNullOrWhiteSpace(s.Value),
            Description = s.Description,
            UpdatedAt = s.UpdatedAt
        }).ToList();
    }

    public async Task<ApiResult<bool>> UpdateSettingsAsync(List<UpdateSettingItemDto> items, Guid adminUserId, CancellationToken ct = default)
    {
        foreach (var item in items)
        {
            if (string.IsNullOrWhiteSpace(item.Key)) continue;
            var existing = await _db.AppSettings.FirstOrDefaultAsync(s => s.Key == item.Key, ct);
            if (existing == null)
            {
                existing = new AppSetting
                {
                    Key = item.Key.Trim(),
                    Value = item.Value ?? "",
                    IsSecret = item.Key.Contains("key", StringComparison.OrdinalIgnoreCase) || item.Key.Contains("secret", StringComparison.OrdinalIgnoreCase),
                    UpdatedAt = DateTime.UtcNow,
                    UpdatedByUserId = adminUserId
                };
                _db.AppSettings.Add(existing);
            }
            else
            {
                // Keep previous secret intact if UI sends back masked placeholder
                if (existing.IsSecret && item.Value != null && item.Value.StartsWith("••••"))
                    continue;
                existing.Value = item.Value?.Trim() ?? "";
                existing.UpdatedAt = DateTime.UtcNow;
                existing.UpdatedByUserId = adminUserId;
            }
        }

        _db.AuditLogs.Add(new AuditLog
        {
            UserId = adminUserId,
            Action = "SettingsUpdated",
            EntityType = "AppSetting",
            Details = $"Updated keys: {string.Join(", ", items.Select(i => i.Key))}"
        });

        await _db.SaveChangesAsync(ct);
        return ApiResult<bool>.Ok(true);
    }

    private static string MaskSecret(string val)
    {
        if (string.IsNullOrWhiteSpace(val)) return "";
        if (val.Length <= 6) return "••••••";
        return "••••" + val[^4..];
    }
}
