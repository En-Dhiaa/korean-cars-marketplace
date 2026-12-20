import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/services/fcm_push_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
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
                isAr ? 'إعدادات الإشعارات والتنبيهات الفورية' : 'Push Notification Preferences',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: Text(isAr ? 'تحديثات طلبات الاستيراد والشحن' : 'Order & Shipping Updates'),
                value: p.orders,
                onChanged: (v) => setModal(() => p = NotificationPrefsModel(
                      newCars: p.newCars,
                      priceDrop: p.priceDrop,
                      favorites: p.favorites,
                      orders: v,
                      chat: p.chat,
                      promotions: p.promotions,
                    )),
              ),
              SwitchListTile(
                title: Text(isAr ? 'رسائل مستشاري الاستيراد' : 'Advisor Chat Messages'),
                value: p.chat,
                onChanged: (v) => setModal(() => p = NotificationPrefsModel(
                      newCars: p.newCars,
                      priceDrop: p.priceDrop,
                      favorites: p.favorites,
                      orders: p.orders,
                      chat: v,
                      promotions: p.promotions,
                    )),
              ),
              SwitchListTile(
                title: Text(isAr ? 'سيارات جديدة مطابقة لبحوثي المحفوظة' : 'Saved Search Matches'),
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
              SwitchListTile(
                title: Text(isAr ? 'العروض والسيارات المميزة (اختياري)' : 'Promotions & Featured Offers'),
                value: p.promotions,
                onChanged: (v) => setModal(() => p = NotificationPrefsModel(
                      newCars: p.newCars,
                      priceDrop: p.priceDrop,
                      favorites: p.favorites,
                      orders: p.orders,
                      chat: p.chat,
                      promotions: v,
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
    final auth = context.watch<AuthCubit>().state;
    final fcm = sl<FcmPushService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications),
        actions: [
          if (auth.isAuthenticated) ...[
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
        ],
      ),
      body: !auth.isAuthenticated
          ? EmptyStateView(
              icon: Icons.notifications_none_rounded,
              title: l10n.loginRequired,
              actionLabel: l10n.login,
              onAction: () => context.push('/login'),
            )
          : Column(
              children: [
                if (!fcm.isFirebaseReady)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.shade700),
                    ),
                    child: Text(
                      isAr
                          ? 'مركز الإشعارات الفوري متصل بـ Supabase؛ لتفعيل إشعارات الخلفية عند إغلاق التطبيق يلزم إضافة ملف google-services.json لمشروع Firebase.'
                          : 'Supabase notification center is active; background OS push requires Firebase google-services.json.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _items.isEmpty
                          ? EmptyStateView(
                              icon: Icons.notifications_none_rounded,
                              title: isAr ? 'لا توجد إشعارات حالياً' : 'No notifications yet',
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
                                          fontWeight:
                                              n.isRead ? FontWeight.w600 : FontWeight.w900,
                                        ),
                                      ),
                                      subtitle: Text(isAr ? n.bodyAr : n.bodyEn),
                                      onTap: () async {
                                        await sl<NotificationsRepository>().markSingleRead(n.id);
                                        if (!context.mounted) return;
                                        if (n.targetType == 'car' && n.targetId != null) {
                                          context.push('/car/${n.targetId}');
                                        } else if (n.targetType == 'chat' && n.targetId != null) {
                                          context.push('/chat/${n.targetId}');
                                        } else if (n.targetType == 'order') {
                                          context.go('/requests');
                                        } else {
                                          _load();
                                        }
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
    );
  }
}
