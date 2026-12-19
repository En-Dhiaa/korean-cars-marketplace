import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../requests/presentation/cubit/requests_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: auth.isAuthenticated
                  ? Row(
                      children: [
                        const CircleAvatar(radius: 28, child: Icon(Icons.person_rounded, size: 30)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(auth.user!.fullName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                              Text(auth.user!.email, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                              if (auth.user!.phoneNumber.isNotEmpty)
                                Text(auth.user!.phoneNumber, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: l10n.isAr ? 'تعديل الملف الشخصي' : 'Edit Profile',
                          onPressed: () => context.push('/edit-profile'),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Text(l10n.loginRequired, style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: () => context.push('/login'), child: Text(l10n.login)),
                      ],
                    ),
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
                      DropdownMenuItem(value: 'ar', child: Text('العربية')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                    ],
                    onChanged: (v) {
                      if (v != null) context.read<SettingsCubit>().setLanguage(v);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.attach_money_rounded),
                  title: Text(l10n.currency),
                  trailing: DropdownButton<String>(
                    underline: const SizedBox.shrink(),
                    value: settings.currency,
                    items: const [
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                      DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                      DropdownMenuItem(value: 'KRW', child: Text('KRW')),
                      DropdownMenuItem(value: 'YER', child: Text('YER')),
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
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(l10n.notifications),
                  subtitle: Text(
                    settings.publicConfig.notificationsEnabled
                        ? (l10n.isAr ? 'مفعّلة' : 'Enabled')
                        : (l10n.isAr ? 'الإشعارات اللحظية تعمل داخل التطبيق (FCM غير مربوط بعد)' : 'In-app SignalR live; FCM push not configured yet'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.favorite_outline),
                  title: Text(l10n.navFavorites),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/favorites'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(l10n.navRequests),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/requests'),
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
                  leading: const Icon(Icons.support_agent_rounded),
                  title: Text(l10n.chatSupport),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/conversations'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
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
                  subtitle: Text('${l10n.appName} v${AppConfig.appVersion}'),
                  onTap: () => context.push('/info?type=about'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: Text(l10n.serverUrl),
                  subtitle: Text(settings.serverUrl, style: const TextStyle(fontSize: 12)),
                  onTap: () => _editServerUrl(context, settings.serverUrl),
                ),
              ],
            ),
          ),
          if (auth.isAuthenticated) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.logout),
              onPressed: () {
                context.read<AuthCubit>().logout();
                context.read<FavoritesCubit>().clear();
                context.read<RequestsCubit>().clear();
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editServerUrl(BuildContext context, String current) async {
    final l10n = AppL10n.of(context);
    final ctrl = TextEditingController(text: current);
    final next = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.serverUrl),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'https://api.yourdomain.com')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: Text(l10n.save)),
        ],
      ),
    );
    if (next != null && next.isNotEmpty && context.mounted) {
      await context.read<SettingsCubit>().updateServerUrl(next);
    }
  }
}
