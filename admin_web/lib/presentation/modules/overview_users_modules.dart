import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/admin_strings.dart';
import '../../core/theme/admin_theme.dart';
import '../../data/repositories/admin_supabase_repository.dart';
import '../../domain/models/admin_models.dart';

// =============================================================================
// MODULE 1: DASHBOARD ANALYTICS
// =============================================================================
class OverviewAnalyticsModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final ValueChanged<int> onNavigateModule;

  const OverviewAnalyticsModule({
    super.key,
    required this.repo,
    required this.s,
    required this.onNavigateModule,
  });

  @override
  State<OverviewAnalyticsModule> createState() => _OverviewAnalyticsModuleState();
}

class _OverviewAnalyticsModuleState extends State<OverviewAnalyticsModule> {
  DashboardStats? _stats;
  List<OrderRecord> _recentOrders = const [];
  List<Map<String, dynamic>> _auditLogs = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.repo.fetchDashboardStats(),
        widget.repo.fetchOrders(),
        widget.repo.fetchAuditLogs(limit: 12),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as DashboardStats;
        _recentOrders = (results[1] as List<OrderRecord>).take(8).toList();
        _auditLogs = results[2] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: Text(s.t('إعادة المحاولة', 'Retry')),
            ),
          ],
        ),
      );
    }

    final st = _stats!;
    final fmt = NumberFormat('#,##0');
    final kpis = [
      (s.t('إجمالي المستخدمين', 'Total Users'), fmt.format(st.totalUsers), Icons.people_alt_rounded, AdminTheme.saudiEmerald, 1),
      (s.t('الطلبات الجديدة', 'New Orders'), fmt.format(st.newOrders), Icons.fiber_new_rounded, AdminTheme.luxuryGold, 7),
      (s.t('إجمالي طلبات الاستيراد', 'Total Orders'), fmt.format(st.totalOrders), Icons.local_shipping_rounded, Colors.blueAccent, 7),
      (s.t('المحادثات النشطة', 'Active Chats'), fmt.format(st.activeChats), Icons.forum_rounded, Colors.purpleAccent, 9),
      (s.t('سيارات المعرض السعودي', 'Saudi Showroom'), fmt.format(st.showroomCars), Icons.storefront_rounded, Colors.teal, 4),
      (s.t('السيارات المنتقاة/المشاهدة', 'Curated Vehicles'), fmt.format(st.curatedCars), Icons.directions_car_rounded, Colors.indigoAccent, 2),
      (s.t('إجمالي المفضلات', 'Total Favorites'), fmt.format(st.totalFavorites), Icons.favorite_rounded, Colors.pinkAccent, 6),
      (s.t('عمليات البحث المحفوظة', 'Saved Searches'), fmt.format(st.savedSearches), Icons.saved_search_rounded, Colors.cyan, 5),
      (
        s.t('استهلاك API اليوم / المتبقي', 'API Calls Today / Remaining'),
        '${st.requestsToday} / ${st.remainingQuota ?? 100}',
        Icons.api_rounded,
        Colors.orangeAccent,
        14,
      ),
    ];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('نظرة عامة على منصة كوريانا السعودية 🇸🇦', 'Koryana Saudi Marketplace Overview 🇸🇦'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    s.t(
                      'إحصائيات مباشرة من Supabase PostgreSQL و Edge Functions',
                      'Live telemetry from Supabase PostgreSQL & Edge Functions',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(s.t('تحديث البيانات', 'Refresh')),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: kpis.map((item) {
              return SizedBox(
                width: 255,
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => widget.onNavigateModule(item.$5),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: item.$4.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(item.$3, color: item.$4, size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.$1, style: Theme.of(context).textTheme.bodySmall),
                                const SizedBox(height: 4),
                                Text(
                                  item.$2,
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('أحدث طلبات الاستيراد إلى السعودية', 'Latest Saudi Import Orders'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (_recentOrders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(s.t('لا توجد طلبات حتى الآن.', 'No import orders yet.')),
                    )
                  else
                    ..._recentOrders.map(
                      (o) => ListTile(
                        leading: const Icon(Icons.directions_car_filled_outlined),
                        title: Text('${o.carTitle} (${o.deliveryCity})'),
                        subtitle: Text(
                          '${s.stageLabel(o.status)} • #${o.externalCarId}',
                        ),
                        trailing: Text(
                          o.quotedPriceSar != null
                              ? '${fmt.format(o.quotedPriceSar)} ر.س'
                              : o.priceSar != null
                                  ? '${fmt.format(o.priceSar)} ر.س'
                                  : '-',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () => widget.onNavigateModule(7),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('سجل العمليات الإدارية (Audit Logs)', 'Admin Audit Trail'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (_auditLogs.isEmpty)
                    Text(s.t('لا توجد سجلات عمليات بعد.', 'No audit entries yet.'))
                  else
                    ..._auditLogs.map(
                      (log) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.verified_user_outlined, size: 20),
                        title: Text('${log['action']} • ${log['entity_type']}'),
                        subtitle: Text((log['details'] ?? '').toString()),
                        trailing: Text(
                          (log['created_at'] ?? '').toString().replaceFirst('T', ' ').split('.').first,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// MODULE 2: USER MANAGEMENT
// =============================================================================
class UsersManagementModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final bool callerIsAdmin;

  const UsersManagementModule({
    super.key,
    required this.repo,
    required this.s,
    required this.callerIsAdmin,
  });

  @override
  State<UsersManagementModule> createState() => _UsersManagementModuleState();
}

class _UsersManagementModuleState extends State<UsersManagementModule> {
  final _searchCtrl = TextEditingController();
  List<AdminUserProfile> _users = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await widget.repo.fetchUsers(search: _searchCtrl.text);
      if (mounted) setState(() => _users = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: s.t('بحث بالاسم أو البريد أو الجوال...', 'Search name, email, or phone...'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.search),
              label: Text(s.t('بحث', 'Search')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(s.t('الاسم', 'Name'))),
                  DataColumn(label: Text(s.t('البريد الإلكتروني', 'Email'))),
                  DataColumn(label: Text(s.t('الجوال', 'Phone'))),
                  DataColumn(label: Text(s.t('طريقة الدخول', 'Provider'))),
                  DataColumn(label: Text(s.t('الصلاحية', 'Role'))),
                  DataColumn(label: Text(s.t('الحالة', 'Active'))),
                ],
                rows: _users.map((u) {
                  return DataRow(
                    cells: [
                      DataCell(Text(u.fullName.isEmpty ? '-' : u.fullName)),
                      DataCell(Text(u.email)),
                      DataCell(Text(u.phoneNumber.isEmpty ? '-' : u.phoneNumber)),
                      DataCell(Chip(label: Text(u.authProvider.toUpperCase()))),
                      DataCell(
                        widget.callerIsAdmin
                            ? DropdownButton<String>(
                                value: u.role,
                                items: const [
                                  DropdownMenuItem(value: 'customer', child: Text('Customer')),
                                  DropdownMenuItem(value: 'staff', child: Text('Staff')),
                                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                                ],
                                onChanged: (val) async {
                                  if (val == null || val == u.role) return;
                                  await widget.repo.updateUserRole(u.id, val);
                                  _load();
                                },
                              )
                            : Text(u.role),
                      ),
                      DataCell(
                        Switch(
                          value: u.isActive,
                          onChanged: widget.callerIsAdmin
                              ? (val) async {
                                  await widget.repo.toggleUserActive(u.id, val);
                                  _load();
                                }
                              : null,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}
