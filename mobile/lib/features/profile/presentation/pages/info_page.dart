import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class InfoPage extends StatelessWidget {
  final String type; // privacy | terms | about
  const InfoPage({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final cfg = context.watch<SettingsCubit>().state.publicConfig;
    String title;
    String body;

    if (type == 'privacy') {
      title = l10n.privacyPolicy;
      body = l10n.isAr ? cfg.privacyPolicyAr : cfg.privacyPolicyEn;
      if (body.isEmpty) {
        body = l10n.isAr
            ? 'تلتزم منصة كوريانا بحماية خصوصية عملائها في المملكة العربية السعودية. نحفظ فقط البيانات الأساسية اللازمة لإدارة حسابك وطلبات استيراد السيارات والمفضلة والمحادثات، ولا نطلب أي صلاحيات غير ضرورية من حساب Google، ولا نشارك بياناتك مع أي طرف ثالث.'
            : 'Koryana protects customer privacy in the Kingdom of Saudi Arabia. We store only essential account, favorite, chat, and vehicle import order data, request no unnecessary Google permissions, and never sell personal data.';
      }
    } else if (type == 'terms') {
      title = l10n.termsOfUse;
      body = l10n.isAr ? cfg.termsAr : cfg.termsEn;
      if (body.isEmpty) {
        body = l10n.isAr
            ? 'تُعرض بيانات السيارات الكورية مباشرة من السوق الكوري عبر مزود البيانات المعتمد، وتُحتسب الأسعار بالريال السعودي وفق سعر الصرف المعلن وتقديرات الجمارك وضريبة القيمة المضافة 15% والشحن إلى موانئ المملكة العربية السعودية. التقديرات استرشادية وتُعتمد رسمياً بعرض السعر الصادر من إدارة كوريانا.'
            : 'Korean vehicle listings are sourced live and converted to Saudi Riyals (SAR) using the published exchange rate and indicative Saudi customs, 15% VAT, and freight rules. Calculator figures are estimates until confirmed by an official Koryana quote.';
      }
    } else {
      title = l10n.aboutApp;
      body = l10n.isAr
          ? '${l10n.appName} — الإصدار ${AppConfig.appVersion}\n'
              'منصة متخصصة لاستعراض السيارات الكورية الحية وطلب استيرادها إلى المملكة العربية السعودية 🇸🇦، بالإضافة إلى قسم المعرض السعودي المحلي.\n'
              'العملة الأساسية: الريال السعودي (SAR).\n'
              'البنية السحابية: Flutter + Supabase Cloud + Supabase Edge Functions + Firebase FCM.\n'
              'معرف التطبيق: ${AppConfig.packageId}'
          : '${l10n.appName} — Version ${AppConfig.appVersion}\n'
              'Dedicated Korean vehicle marketplace and import platform for the Kingdom of Saudi Arabia 🇸🇦, plus Local Saudi Showroom inventory.\n'
              'Default Currency: Saudi Riyal (SAR).\n'
              'Cloud Architecture: Flutter + Supabase Cloud + Edge Functions + Firebase FCM.\n'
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
