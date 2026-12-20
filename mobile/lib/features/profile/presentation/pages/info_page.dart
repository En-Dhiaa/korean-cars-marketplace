import 'package:flutter/material.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/app_localizations.dart';

class InfoPage extends StatelessWidget {
  final String type; // privacy | terms | about
  const InfoPage({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    String title;
    String body;

    if (type == 'privacy') {
      title = l10n.privacyPolicy;
      body = isAr
          ? 'تعمل منصة كوريانا بالربط المباشر مع مصدر بيانات السيارات الكورية (encar-api.com) دون أي خادم وسيط أو Supabase.\n\n'
              'المفضلة، قائمة المقارنة، عمليات البحث المحفوظة، سجل البحث، والطلبات تُحفظ محلياً بالكامل داخل هاتفك وتعمل حتى بدون اتصال بالإنترنت.'
          : 'Koryana connects directly to encar-api.com without Supabase or any middleman server. Favorites, comparisons, saved searches, search history, and requests are stored locally on your device and work offline.';
    } else if (type == 'terms') {
      title = l10n.termsOfUse;
      body = isAr
          ? 'الأسعار بالريال السعودي (SAR) محوّلة تلقائياً من الوون الكوري (KRW) وفق سعر الصرف المحدث وتقديرات الجمارك (5%) وضريبة القيمة المضافة السعودية (15%) والشحن البحري، وتُعد استرشادية حتى تأكيد عرض السعر النهائي عبر واتساب.'
          : 'SAR prices are converted from Korean Won (KRW) using the latest exchange rate plus indicative Saudi customs (5%), VAT (15%), and sea freight rules. Estimates are subject to final WhatsApp confirmation.';
    } else {
      title = l10n.aboutApp;
      body = isAr
          ? '${l10n.appName} — الإصدار ${AppConfig.appVersion}\n'
              'ربط مباشر مع موقع encar-api.com (بدون Supabase).\n'
              'المفضلة والبيانات المحفوظة تعمل محلياً على الهاتف حتى بدون إنترنت.\n'
              'السوق الافتراضي: المملكة العربية السعودية 🇸🇦 (الريال السعودي SAR).\n'
              'معرف التطبيق: ${AppConfig.packageId}'
          : '${l10n.appName} — Version ${AppConfig.appVersion}\n'
              'Direct integration with encar-api.com (No Supabase).\n'
              'Offline-first local Favorites and saved data on your phone.\n'
              'Default Market: Saudi Arabia 🇸🇦 (SAR).\n'
              'Package ID: ${AppConfig.packageId}';
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(body, style: const TextStyle(fontSize: 15, height: 1.7)),
      ),
    );
  }
}
