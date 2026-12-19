using KoreaAuto.Domain.Enums;

namespace KoreaAuto.Application.Common;

public class ApiResult<T>
{
    public bool Success { get; set; }
    public T? Data { get; set; }
    public string? ErrorCode { get; set; }
    public string? Message { get; set; }
    public int HttpStatus { get; set; } = 200;

    public static ApiResult<T> Ok(T data) => new() { Success = true, Data = data, HttpStatus = 200 };
    public static ApiResult<T> Fail(string errorCode, string message, int status = 400) =>
        new() { Success = false, ErrorCode = errorCode, Message = message, HttpStatus = status };
}

public static class SettingKeys
{
    public const string WhatsAppNumber = "whatsapp_number";
    public const string DefaultCurrency = "default_currency";
    public const string DefaultLanguage = "default_language";
    public const string KrwToUsdRate = "krw_to_usd_rate";
    public const string KrwToEurRate = "krw_to_eur_rate";
    public const string UsdToYerRate = "usd_to_yer_rate";
    public const string ActiveProvider = "car_provider_active";
    public const string EncarApiBaseUrl = "encar_api_base_url";
    public const string EncarApiKey = "encar_api_key";
    public const string EncarDataBaseUrl = "encardata_base_url";
    public const string EncarDataApiKey = "encardata_api_key";
    public const string SearchCacheMinutes = "cache_search_minutes";
    public const string DetailCacheMinutes = "cache_detail_minutes";
    public const string CountCacheMinutes = "cache_count_minutes";
    public const string NotificationsEnabled = "notifications_enabled";
    public const string PrivacyPolicyAr = "privacy_policy_ar";
    public const string PrivacyPolicyEn = "privacy_policy_en";
    public const string TermsAr = "terms_ar";
    public const string TermsEn = "terms_en";
    public const string CompanyNameAr = "company_name_ar";
    public const string CompanyNameEn = "company_name_en";
}

public static class WhatsAppMessageBuilder
{
    public static string BuildCarInquiryMessage(
        string carName,
        string brand,
        string model,
        int? year,
        string priceDisplay,
        string listingId,
        string? listingUrl)
    {
        var urlLine = string.IsNullOrWhiteSpace(listingUrl) ? "N/A" : listingUrl;
        var yearText = year.HasValue ? year.Value.ToString() : "N/A";
        return
$@"السلام عليكم، أرغب بالاستفسار عن السيارة التالية:

Vehicle: {carName}
Brand: {brand}
Model: {model}
Year: {yearText}
Price: {priceDisplay}
Listing ID: {listingId}
Vehicle URL: {urlLine}

أرجو تزويدي بالتفاصيل وتكلفة استيراد السيارة إلى اليمن.";
    }

    public static string BuildWhatsAppUrl(string phoneNumber, string message)
    {
        var digitsOnly = new string(phoneNumber.Where(char.IsDigit).ToArray());
        return $"https://wa.me/{digitsOnly}?text={Uri.EscapeDataString(message)}";
    }
}

public static class CurrencyConverter
{
    public static decimal? KrwToUsd(long? krw, decimal krwToUsdRate) =>
        krw.HasValue && krwToUsdRate > 0 ? Math.Round(krw.Value * krwToUsdRate, 0) : null;

    public static decimal? KrwToEur(long? krw, decimal krwToEurRate) =>
        krw.HasValue && krwToEurRate > 0 ? Math.Round(krw.Value * krwToEurRate, 0) : null;

    public static decimal? UsdToYer(decimal? usd, decimal usdToYerRate) =>
        usd.HasValue && usdToYerRate > 0 ? Math.Round(usd.Value * usdToYerRate, 0) : null;
}
