using KoreaAuto.Application.Common;
using KoreaAuto.Domain.Entities;
using KoreaAuto.Domain.Enums;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;

namespace KoreaAuto.Infrastructure.Persistence;

public static class DbSeeder
{
    public static async Task SeedAsync(KoreaAutoDbContext db, IConfiguration config, ILogger logger)
    {
        await db.Database.EnsureCreatedAsync();

        var defaults = new List<AppSetting>
        {
            new() { Key = SettingKeys.CompanyNameAr, Value = "كوريا أوتو", Description = "اسم التطبيق بالعربية" },
            new() { Key = SettingKeys.CompanyNameEn, Value = "KoreaAuto", Description = "Application name in English" },
            new() { Key = SettingKeys.WhatsAppNumber, Value = "", Description = "رقم واتساب الإدارة بصيغة دولية (مثال: 9677XXXXXXXX)" },
            new() { Key = SettingKeys.DefaultCurrency, Value = "USD", Description = "العملة الافتراضية للعرض (USD, EUR, KRW, YER)" },
            new() { Key = SettingKeys.DefaultLanguage, Value = "ar", Description = "اللغة الافتراضية (ar / en)" },
            new() { Key = SettingKeys.KrwToUsdRate, Value = "0.00072", Description = "سعر صرف تقريبي: 1 وون كوري إلى دولار أمريكي" },
            new() { Key = SettingKeys.KrwToEurRate, Value = "0.00067", Description = "سعر صرف تقريبي: 1 وون كوري إلى يورو" },
            new() { Key = SettingKeys.UsdToYerRate, Value = "530", Description = "سعر صرف تقريبي: 1 دولار أمريكي إلى ريال يمني (يُعدَّل من الإدارة)" },
            new() { Key = SettingKeys.ActiveProvider, Value = "EncarApi", Description = "مزود البيانات النشط (EncarApi / EncarData)" },
            new() { Key = SettingKeys.EncarApiBaseUrl, Value = "https://api.encar-api.com/api", Description = "رابط API لمزود encar-api.com" },
            new() { Key = SettingKeys.EncarApiKey, Value = "", IsSecret = true, Description = "مفتاح API لمزود encar-api.com (يحفظ بالخادم فقط)" },
            new() { Key = SettingKeys.EncarDataBaseUrl, Value = "https://api.encardata.com/v1", Description = "رابط API لمزود encardata.com" },
            new() { Key = SettingKeys.EncarDataApiKey, Value = "", IsSecret = true, Description = "مفتاح API لمزود encardata.com (يحفظ بالخادم فقط)" },
            new() { Key = SettingKeys.SearchCacheMinutes, Value = "10", Description = "مدة تخزين نتائج البحث مؤقتاً (دقائق — متوافق مع سياسة encar-api.com: حتى 10 دقائق)" },
            new() { Key = SettingKeys.DetailCacheMinutes, Value = "10", Description = "مدة تخزين تفاصيل السيارة مؤقتاً (دقائق — حتى 10 دقائق)" },
            new() { Key = SettingKeys.CountCacheMinutes, Value = "10", Description = "مدة تخزين عدّادات السيارات مؤقتاً (دقائق)" },
            new() { Key = SettingKeys.NotificationsEnabled, Value = "false", Description = "حالة إشعارات الدفع الخارجية (تتطلب إعداد Firebase FCM)" },
            new()
            {
                Key = SettingKeys.PrivacyPolicyAr,
                Value = "نلتزم في كوريا أوتو بحماية بيانات عملائنا الشخصية وعدم مشاركتها مع أي طرف ثالث إلا لغرض تنفيذ طلب استيراد السيارة. تُخزّن كلمات المرور مشفرة ولا يتم حفظ مفاتيح API داخل تطبيق الهاتف.",
                Description = "سياسة الخصوصية (عربي)"
            },
            new()
            {
                Key = SettingKeys.PrivacyPolicyEn,
                Value = "KoreaAuto protects customer personal data and never shares it with third parties except to fulfill your vehicle import request. Passwords are securely hashed and API keys are kept strictly server-side.",
                Description = "Privacy policy (English)"
            },
            new()
            {
                Key = SettingKeys.TermsAr,
                Value = "يعرض التطبيق بيانات سيارات مستعملة من سوق كوريا الجنوبية عبر مزود API مستقل لأغراض الاستعراض وطلب الاستيراد إلى اليمن. الأسعار بالعملات الأجنبية تقريبية ولا تشمل الشحن أو الجمارك حتى يصدر عرض السعر الرسمي من الإدارة.",
                Description = "شروط الاستخدام (عربي)"
            },
            new()
            {
                Key = SettingKeys.TermsEn,
                Value = "This app displays used Korean vehicle listings from an independent API provider for browsing and import inquiries to Yemen. Converted currency prices are approximate and exclude shipping/customs until confirmed by an official admin quote.",
                Description = "Terms of use (English)"
            }
        };

        var existingKeys = (await db.AppSettings.Select(s => s.Key).ToListAsync()).ToHashSet();
        foreach (var item in defaults.Where(d => !existingKeys.Contains(d.Key)))
        {
            db.AppSettings.Add(item);
        }
        await db.SaveChangesAsync();

        // Optional admin bootstrap strictly from environment / configuration (never hardcoded secrets)
        var seedEmail = config["SeedAdmin:Email"];
        var seedPassword = config["SeedAdmin:Password"];
        if (!string.IsNullOrWhiteSpace(seedEmail) && !string.IsNullOrWhiteSpace(seedPassword))
        {
            var normalized = seedEmail.Trim().ToLowerInvariant();
            if (!await db.Users.AnyAsync(u => u.Email == normalized))
            {
                var hasher = new PasswordHasher<User>();
                var admin = new User
                {
                    FullName = config["SeedAdmin:FullName"] ?? "KoreaAuto Admin",
                    Email = normalized,
                    PhoneNumber = config["SeedAdmin:Phone"] ?? "",
                    Role = UserRole.Admin,
                    PreferredLanguage = "ar",
                    IsActive = true
                };
                admin.PasswordHash = hasher.HashPassword(admin, seedPassword);
                db.Users.Add(admin);
                await db.SaveChangesAsync();
                logger.LogInformation("Admin account bootstrapped from configuration for {Email}", normalized);
            }
        }
        else if (!await db.Users.AnyAsync(u => u.Role == UserRole.Admin))
        {
            logger.LogWarning("No Admin user exists yet. Set SeedAdmin__Email and SeedAdmin__Password environment variables or use POST /api/auth/bootstrap-admin with BootstrapSecret to create the initial admin.");
        }
    }
}
