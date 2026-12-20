import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/cubits/admin_session_cubit.dart';
import '../../core/l10n/admin_strings.dart';
import '../../core/theme/admin_theme.dart';
import '../../data/repositories/admin_supabase_repository.dart';
import '../modules/catalog_showroom_modules.dart';
import '../modules/finance_diagnostics_settings_modules.dart';
import '../modules/orders_chat_notifications_modules.dart';
import '../modules/overview_users_modules.dart';

class AdminShellPage extends StatefulWidget {
  final AdminSupabaseRepository repository;

  const AdminShellPage({super.key, required this.repository});

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminSessionCubit, AdminSessionState>(
      builder: (context, state) {
        final s = AdminStrings(state.languageCode);
        final admin = state.adminUser!;
        final items = <(IconData, String)>[
          (Icons.dashboard_rounded, s.t('لوحة التحليلات', 'Dashboard Analytics')),
          (Icons.people_alt_rounded, s.t('إدارة المستخدمين', 'User Management')),
          (Icons.directions_car_rounded, s.t('سيارات ENCAR كوريا', 'Vehicle Management')),
          (Icons.auto_awesome_rounded, s.t('السيارات المميزة', 'Featured Vehicles')),
          (Icons.storefront_rounded, s.t('المعرض السعودي المحلي', 'Local Showroom')),
          (Icons.saved_search_rounded, s.t('البحوث المحفوظة', 'Saved Searches')),
          (Icons.favorite_rounded, s.t('تحليلات المفضلة', 'Favorites Analytics')),
          (Icons.shopping_bag_rounded, s.t('إدارة الطلبات', 'Orders')),
          (Icons.local_shipping_rounded, s.t('تتبع الاستيراد (10 مراحل)', 'Import Tracking')),
          (Icons.forum_rounded, s.t('محادثات العملاء', 'Customer Chat')),
          (Icons.notifications_active_rounded, s.t('إشعارات FCM الفورية', 'Push Notifications')),
          (Icons.calculate_rounded, s.t('قواعد الاستيراد والجمارك', 'Saudi Import Rules')),
          (Icons.currency_exchange_rounded, s.t('إدارة سعر الصرف SAR', 'Exchange Rate')),
          (Icons.monitor_heart_rounded, s.t('تشخيص ENCAR API', 'API Diagnostics')),
          (Icons.data_usage_rounded, s.t('مراقبة استهلاك API', 'API Usage Monitoring')),
          (Icons.settings_rounded, s.t('إعدادات التطبيق', 'Application Settings')),
        ];

        final wide = MediaQuery.sizeOf(context).width >= 1024;
        final sidebar = Container(
          width: 270,
          color: Theme.of(context).brightness == Brightness.dark
              ? AdminTheme.midnightSurface
              : Colors.white,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AdminTheme.saudiEmerald,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.directions_car_filled, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('كوريانا السعودية', 'Koryana Saudi'),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          Text(
                            '${admin.role.toUpperCase()} • SAR 🇸🇦',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  itemCount: items.length,
                  itemBuilder: (context, idx) {
                    final selected = _selectedIndex == idx;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        selected: selected,
                        selectedTileColor: AdminTheme.saudiEmerald.withValues(alpha: 0.16),
                        leading: Icon(items[idx].$1, size: 20),
                        title: Text(
                          items[idx].$2,
                          style: TextStyle(
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                        onTap: () {
                          setState(() => _selectedIndex = idx);
                          if (!wide && Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                dense: true,
                leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                title: Text(s.t('تسجيل الخروج', 'Sign Out')),
                onTap: () => context.read<AdminSessionCubit>().signOut(),
              ),
            ],
          ),
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(items[_selectedIndex].$2),
            actions: [
              IconButton(
                tooltip: s.t('تغيير المظهر', 'Toggle Theme'),
                onPressed: () => context.read<AdminSessionCubit>().toggleTheme(),
                icon: Icon(
                  state.themeMode == ThemeMode.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              TextButton.icon(
                onPressed: () => context.read<AdminSessionCubit>().toggleLanguage(),
                icon: const Icon(Icons.language, size: 18),
                label: Text(s.isAr ? 'English' : 'العربية'),
              ),
              const SizedBox(width: 12),
            ],
          ),
          drawer: wide ? null : Drawer(child: sidebar),
          body: Row(
            children: [
              if (wide) sidebar,
              if (wide) const VerticalDivider(width: 1),
              Expanded(child: _buildActiveModule(s, state)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveModule(AdminStrings s, AdminSessionState state) {
    final repo = widget.repository;
    final admin = state.adminUser!;
    switch (_selectedIndex) {
      case 0:
        return OverviewAnalyticsModule(
          repo: repo,
          s: s,
          onNavigateModule: (idx) => setState(() => _selectedIndex = idx),
        );
      case 1:
        return UsersManagementModule(
          repo: repo,
          s: s,
          callerIsAdmin: admin.isAdmin,
        );
      case 2:
        return EncarVehiclesModule(repo: repo, s: s);
      case 3:
        return FeaturedVehiclesModule(repo: repo, s: s);
      case 4:
        return LocalShowroomModule(repo: repo, s: s);
      case 5:
        return SavedSearchesAndFavoritesModule(
          repo: repo,
          s: s,
          showFavoritesAnalytics: false,
        );
      case 6:
        return SavedSearchesAndFavoritesModule(
          repo: repo,
          s: s,
          showFavoritesAnalytics: true,
        );
      case 7:
      case 8:
        return OrdersAndTrackingModule(
          repo: repo,
          s: s,
          currentAdmin: admin,
        );
      case 9:
        return CustomerChatModule(
          repo: repo,
          s: s,
          currentAdmin: admin,
        );
      case 10:
        return PushNotificationsModule(repo: repo, s: s);
      case 11:
        return SaudiFinanceAndRulesModule(
          repo: repo,
          s: s,
          focusExchangeRate: false,
        );
      case 12:
        return SaudiFinanceAndRulesModule(
          repo: repo,
          s: s,
          focusExchangeRate: true,
        );
      case 13:
        return ApiDiagnosticsAndUsageModule(
          repo: repo,
          s: s,
          showUsageLogsFirst: false,
        );
      case 14:
        return ApiDiagnosticsAndUsageModule(
          repo: repo,
          s: s,
          showUsageLogsFirst: true,
        );
      case 15:
      default:
        return AppSettingsModule(repo: repo, s: s);
    }
  }
}
