import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cars/presentation/cubit/cars_cubits.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../requests/presentation/cubit/requests_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  int _versionTapCount = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final auth = context.watch<AuthCubit>().state;
    final settings = context.watch<SettingsCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: auth.isAuthenticated
                  ? Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundImage: auth.user!.avatarUrl != null &&
                                  auth.user!.avatarUrl!.isNotEmpty
                              ? CachedNetworkImageProvider(auth.user!.avatarUrl!)
                              : null,
                          child: (auth.user!.avatarUrl == null ||
                                  auth.user!.avatarUrl!.isEmpty)
                              ? const Icon(Icons.person_rounded, size: 30)
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.user!.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                auth.user!.email,
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                children: [
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      auth.user!.authProvider.toUpperCase(),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                  if (auth.user!.isStaffOrAdmin)
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        auth.user!.role.toUpperCase(),
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: isAr ? 'تعديل الملف الشخصي' : 'Edit Profile',
                          onPressed: () => context.push('/edit-profile'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.loginRequired,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () => context.push('/login'),
                          icon: const Icon(Icons.login_rounded),
                          label: Text(l10n.login),
                        ),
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
                  leading: const Icon(Icons.storefront_outlined),
                  title: Text(l10n.localShowroom),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/showroom'),
                ),
                const Divider(height: 1),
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
                  subtitle: Text('${l10n.appName} v${AppConfig.appVersion} • 🇸🇦 SAR'),
                  onTap: () {
                    // Hidden Admin Diagnostic Screen unlock (5 taps on version tile or direct if Admin/Staff)
                    _versionTapCount++;
                    if (_versionTapCount >= 5 || (auth.user?.isStaffOrAdmin ?? false)) {
                      _versionTapCount = 0;
                      context.push('/diagnostics');
                    } else {
                      context.push('/info?type=about');
                    }
                  },
                ),
                if (auth.user?.isStaffOrAdmin ?? false) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.monitor_heart_outlined),
                    title: Text(l10n.diagnosticsTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/diagnostics'),
                  ),
                ],
                if (!settings.supabaseConnected) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_outlined),
                    title: Text(l10n.serverUrl),
                    subtitle: Text(
                      settings.supabaseUrl.isEmpty
                          ? (isAr ? 'اضغط لربط مشروع Supabase' : 'Tap to connect Supabase project')
                          : settings.supabaseUrl,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () => _editSupabaseConnection(context, settings.supabaseUrl),
                  ),
                ],
              ],
            ),
          ),
          if (auth.isAuthenticated) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.logout),
              onPressed: () {
                context.read<AuthCubit>().logout();
                context.read<FavoritesCubit>().clear();
                context.read<RequestsCubit>().clear();
              },
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.deleteAccount),
              onPressed: () => _confirmDeleteAccount(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editSupabaseConnection(BuildContext context, String currentUrl) async {
    final l10n = AppL10n.of(context);
    final urlCtrl = TextEditingController(text: currentUrl);
    final keyCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.serverUrl),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'SUPABASE_URL',
                hintText: 'https://<project-ref>.supabase.co',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: keyCtrl,
              decoration: const InputDecoration(
                labelText: 'SUPABASE_ANON_KEY (Publishable Key)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      final settingsCubit = context.read<SettingsCubit>();
      final homeCubit = context.read<HomeCubit>();
      final connected = await settingsCubit.updateSupabaseConnection(
        urlCtrl.text.trim(),
        keyCtrl.text.trim(),
      );
      if (connected && context.mounted) {
        homeCubit.load(settingsCubit.state.locale.languageCode);
      }
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteAccount),
        content: Text(
          l10n.isAr
              ? 'هل أنت متأكد من حذف حسابك وجميع بياناتك الشخصية نهائياً من منصة كوريانا؟ لا يمكن التراجع عن هذا الإجراء.'
              : 'Are you sure you want to permanently delete your Koryana account and personal data? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final ok = await context.read<AuthCubit>().deleteAccount();
      if (ok && context.mounted) {
        context.read<FavoritesCubit>().clear();
        context.read<RequestsCubit>().clear();
      }
    }
  }
}
