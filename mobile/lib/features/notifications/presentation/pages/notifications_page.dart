import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/notifications_repository.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<UserNotificationItem> _items = const [];
  NotificationPrefsModel _prefs = const NotificationPrefsModel();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final repo = sl<NotificationsRepository>();
    final items = await repo.fetchNotifications();
    final prefs = await repo.fetchPreferences();
    if (mounted) {
      setState(() {
        _items = items;
        _prefs = prefs;
        _loading = false;
      });
    }
  }

  Future<void> _openPreferencesSheet() async {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    var p = _prefs;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAr ? 'إعدادات التنبيهات المحلية على الهاتف' : 'Local Alert Preferences',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              SwitchListTile(
                title: Text(isAr ? 'سيارات مطابقة لبحوثي المحفوظة' : 'Saved Search Matches'),
                value: p.newCars,
                onChanged: (v) => setModal(() => p = NotificationPrefsModel(
                      newCars: v,
                      priceDrop: p.priceDrop,
                      favorites: p.favorites,
                      orders: p.orders,
                      chat: p.chat,
                      promotions: p.promotions,
                    )),
              ),
              SwitchListTile(
                title: Text(isAr ? 'تخفيضات أسعار المفضلة' : 'Favorite Price Drops'),
                value: p.priceDrop,
                onChanged: (v) => setModal(() => p = NotificationPrefsModel(
                      newCars: p.newCars,
                      priceDrop: v,
                      favorites: p.favorites,
                      orders: p.orders,
                      chat: p.chat,
                      promotions: p.promotions,
                    )),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  await sl<NotificationsRepository>().savePreferences(p);
                  if (mounted) setState(() => _prefs = p);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications),
        actions: [
          IconButton(
            tooltip: isAr ? 'تحديد الكل كمقروء' : 'Mark all as read',
            icon: const Icon(Icons.done_all_rounded),
            onPressed: () async {
              await sl<NotificationsRepository>().markAllRead();
              _load();
            },
          ),
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openPreferencesSheet,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? EmptyStateView(
                  icon: Icons.notifications_none_rounded,
                  title: isAr ? 'لا توجد تنبيهات حالياً' : 'No alerts yet',
                  subtitle: isAr
                      ? 'عند انخفاض سعر سيارة في المفضلة أو توفر سيارة مطابقة لبحثك المحفوظ، سيظهر التنبيه هنا فوراً.'
                      : 'Local alerts appear here whenever a favorite drops in price or matches a saved search.',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final n = _items[idx];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: n.isRead
                                ? Colors.grey.withValues(alpha: 0.2)
                                : AppTheme.primaryEmerald.withValues(alpha: 0.2),
                            child: Icon(
                              Icons.notifications_rounded,
                              color: n.isRead ? Colors.grey : AppTheme.primaryEmerald,
                            ),
                          ),
                          title: Text(
                            isAr ? n.titleAr : n.titleEn,
                            style: TextStyle(
                              fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w900,
                            ),
                          ),
                          subtitle: Text(isAr ? n.bodyAr : n.bodyEn),
                          onTap: () async {
                            await sl<NotificationsRepository>().markSingleRead(n.id);
                            if (!context.mounted) return;
                            if (n.targetType == 'car' && n.targetId != null) {
                              context.push('/car/${n.targetId}');
                            } else {
                              _load();
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
