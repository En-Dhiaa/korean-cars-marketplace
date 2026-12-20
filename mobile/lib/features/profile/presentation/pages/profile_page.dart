import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../cars/presentation/cubit/cars_cubits.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final settings = context.watch<SettingsCubit>().state;
    final favCount = context.watch<FavoritesCubit>().state.items.length;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
                child: Icon(Icons.offline_pin_rounded, color: Theme.of(context).colorScheme.primary),
              ),
              title: Text(
                isAr ? 'الربط المباشر + حفظ محلي على الهاتف' : 'Direct API + Offline Storage',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text(
                isAr
                    ? 'متصل مباشرة بـ encar-api.com (بدون Supabase) • المفضلة المحفوظة: $favCount سيارة'
                    : 'Direct encar-api.com (No Supabase) • Offline Favorites: $favCount',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.vpn_key_outlined),
                  title: Text(l10n.serverUrl),
                  subtitle: Text(
                    settings.apiKeyConfigured
                        ? '${isAr ? "مفعّل:" : "Active:"} ${settings.apiKeyMasked}'
                        : (isAr ? 'اضغط لإدخال مفتاح ENCAR API' : 'Tap to enter ENCAR API Key'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => _editApiKey(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.chat_outlined),
                  title: Text(isAr ? 'رقم واتساب الاستفسار' : 'WhatsApp Inquiry Number'),
                  subtitle: Text(settings.publicConfig.whatsAppNumber, style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => _editWhatsApp(context, settings.publicConfig.whatsAppNumber),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.monitor_heart_outlined),
                  title: Text(l10n.diagnosticsTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/diagnostics'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: Text(l10n.language),
                  trailing: DropdownButton<String>(
                    underline: const SizedBox.shrink(),
                    value: settings.locale.languageCode,
                    items: const [
                      DropdownMenuItem(value: 'ar', child: Text('العربية (RTL)')),
                      DropdownMenuItem(value: 'en', child: Text('English (LTR)')),
                    ],
                    onChanged: (v) {
                      if (v != null) context.read<SettingsCubit>().setLanguage(v);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(l10n.currency),
                  trailing: DropdownButton<String>(
                    underline: const SizedBox.shrink(),
                    value: settings.currency,
                    items: const [
                      DropdownMenuItem(value: 'SAR', child: Text('SAR (ر.س 🇸🇦)')),
                      DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                      DropdownMenuItem(value: 'EUR', child: Text('EUR (€)')),
                      DropdownMenuItem(value: 'KRW', child: Text('KRW (₩)')),
                    ],
                    onChanged: (v) {
                      if (v != null) context.read<SettingsCubit>().setCurrency(v);
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(l10n.darkMode),
                  value: settings.themeMode == ThemeMode.dark,
                  onChanged: (v) => context.read<SettingsCubit>().toggleTheme(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(l10n.notifications),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.saved_search_rounded),
                  title: Text(l10n.savedSearches),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/saved-searches'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.compare_arrows_rounded),
                  title: Text(l10n.compare),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/compare'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(l10n.privacyPolicy),
                  onTap: () => context.push('/info?type=privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(l10n.termsOfUse),
                  onTap: () => context.push('/info?type=terms'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(l10n.aboutApp),
                  subtitle: Text('${l10n.appName} v${AppConfig.appVersion} • Direct API'),
                  onTap: () => context.push('/info?type=about'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editApiKey(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.serverUrl),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'ENCAR API Key (x-api-key)',
            hintText: 'avg_free_...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty && context.mounted) {
      final settings = context.read<SettingsCubit>();
      final home = context.read<HomeCubit>();
      await settings.updateEncarApiKey(ctrl.text.trim());
      if (context.mounted) home.load(settings.state.locale.languageCode);
    }
  }

  Future<void> _editWhatsApp(BuildContext context, String current) async {
    final l10n = AppL10n.of(context);
    final ctrl = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.isAr ? 'رقم واتساب الاستفسار' : 'WhatsApp Number'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: '9665XXXXXXXX'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty && context.mounted) {
      await context.read<SettingsCubit>().updateWhatsAppNumber(ctrl.text.trim());
    }
  }
}
