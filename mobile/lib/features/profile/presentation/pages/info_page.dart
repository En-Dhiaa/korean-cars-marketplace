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
            ? 'نلتزم بحماية بيانات المستخدمين وعدم مشاركتها مع أي طرف ثالث إلا لغرض تنفيذ طلب الاستيراد.'
            : 'We protect your personal data and never share it with third parties except to fulfill your import request.';
      }
    } else if (type == 'terms') {
      title = l10n.termsOfUse;
      body = l10n.isAr ? cfg.termsAr : cfg.termsEn;
      if (body.isEmpty) {
        body = l10n.isAr
            ? 'الأسعار بالعملات الأجنبية تقريبية ولا تشمل الشحن أو الجمارك حتى يصدر عرض السعر الرسمي.'
            : 'Converted prices are approximate and exclude shipping/customs until confirmed by admin quote.';
      }
    } else {
      title = l10n.aboutApp;
      body = l10n.isAr
          ? '${l10n.appName} — الإصدار ${AppConfig.appVersion}\nمنصة مستقلة لاستعراض السيارات الكورية المستعملة وطلب استيرادها إلى اليمن.\nالمعرف: ${AppConfig.packageId}\nالمصدر: مزود ENCAR API مستقل (${cfg.activeProvider}).'
          : '${l10n.appName} — Version ${AppConfig.appVersion}\nIndependent Korean used car marketplace for Yemen import orders.\nPackage: ${AppConfig.packageId}\nData Provider: ${cfg.activeProvider}.';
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
