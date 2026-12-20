import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/admin_strings.dart';
import '../../data/repositories/admin_supabase_repository.dart';

// =============================================================================
// MODULE 12 & 13: SAUDI IMPORT RULES & EXCHANGE RATE MANAGEMENT
// =============================================================================
class SaudiFinanceAndRulesModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final bool focusExchangeRate;

  const SaudiFinanceAndRulesModule({
    super.key,
    required this.repo,
    required this.s,
    required this.focusExchangeRate,
  });

  @override
  State<SaudiFinanceAndRulesModule> createState() => _SaudiFinanceAndRulesModuleState();
}

class _SaudiFinanceAndRulesModuleState extends State<SaudiFinanceAndRulesModule> {
  final _rateCtrl = TextEditingController();
  final _sedanShipCtrl = TextEditingController();
  final _suvShipCtrl = TextEditingController();
  final _customsCtrl = TextEditingController();
  final _vatCtrl = TextEditingController();
  final _clearanceCtrl = TextEditingController();
  final _additionalCtrl = TextEditingController();
  final _serviceFixedCtrl = TextEditingController();
  final _servicePercentCtrl = TextEditingController();
  final _previewSarCtrl = TextEditingController(text: '75000');
  bool _marginEnabled = true;
  String _updatedAt = '';
  String _rateSource = '';
  String _previewBody = 'SUV';
  Map<String, dynamic>? _previewBreakdown;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _rateCtrl.dispose();
    _sedanShipCtrl.dispose();
    _suvShipCtrl.dispose();
    _customsCtrl.dispose();
    _vatCtrl.dispose();
    _clearanceCtrl.dispose();
    _additionalCtrl.dispose();
    _serviceFixedCtrl.dispose();
    _servicePercentCtrl.dispose();
    _previewSarCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final map = await widget.repo.fetchSettingsMap();
      if (!mounted) return;
      setState(() {
        _rateCtrl.text = map['krw_to_sar_rate'] ?? '0.002790';
        _updatedAt = map['exchange_rate_updated_at'] ?? '';
        _rateSource = map['exchange_rate_source'] ?? '';
        _sedanShipCtrl.text = map['import_shipping_sedan_sar'] ?? '4500';
        _suvShipCtrl.text = map['import_shipping_suv_sar'] ?? '5200';
        _customsCtrl.text = map['import_customs_duty_percent'] ?? '5.0';
        _vatCtrl.text = map['import_vat_percent'] ?? '15.0';
        _clearanceCtrl.text = map['import_clearance_fee_sar'] ?? '1800';
        _additionalCtrl.text = map['import_additional_fees_sar'] ?? '1200';
        _marginEnabled = (map['import_service_margin_enabled'] ?? 'true') == 'true';
        _serviceFixedCtrl.text = map['import_service_fee_fixed_sar'] ?? '1500';
        _servicePercentCtrl.text = map['import_service_fee_percent'] ?? '0';
        _loading = false;
      });
      _computeLocalPreview();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _computeLocalPreview() {
    final carSar = double.tryParse(_previewSarCtrl.text.trim()) ?? 75000;
    final ship = _previewBody == 'SUV'
        ? (double.tryParse(_suvShipCtrl.text) ?? 5200)
        : (double.tryParse(_sedanShipCtrl.text) ?? 4500);
    final dutyPct = double.tryParse(_customsCtrl.text) ?? 5;
    final vatPct = double.tryParse(_vatCtrl.text) ?? 15;
    final clearance = double.tryParse(_clearanceCtrl.text) ?? 1800;
    final add = double.tryParse(_additionalCtrl.text) ?? 1200;
    final margin = _marginEnabled
        ? (double.tryParse(_serviceFixedCtrl.text) ?? 1500) +
            carSar * ((double.tryParse(_servicePercentCtrl.text) ?? 0) / 100)
        : 0.0;
    final cif = carSar + ship;
    final customs = (cif * dutyPct / 100).roundToDouble();
    final vat = ((cif + customs) * vatPct / 100).roundToDouble();
    final total = carSar + ship + customs + vat + clearance + add + margin;

    setState(() {
      _previewBreakdown = {
        'carSar': carSar,
        'ship': ship,
        'customs': customs,
        'vat': vat,
        'clearance': clearance,
        'additional': add,
        'margin': margin,
        'total': total,
      };
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      await widget.repo.saveSettings({
        'krw_to_sar_rate': _rateCtrl.text.trim(),
        'exchange_rate_updated_at': now,
        'import_shipping_sedan_sar': _sedanShipCtrl.text.trim(),
        'import_shipping_suv_sar': _suvShipCtrl.text.trim(),
        'import_customs_duty_percent': _customsCtrl.text.trim(),
        'import_vat_percent': _vatCtrl.text.trim(),
        'import_clearance_fee_sar': _clearanceCtrl.text.trim(),
        'import_additional_fees_sar': _additionalCtrl.text.trim(),
        'import_service_margin_enabled': _marginEnabled ? 'true' : 'false',
        'import_service_fee_fixed_sar': _serviceFixedCtrl.text.trim(),
        'import_service_fee_percent': _servicePercentCtrl.text.trim(),
      });
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.s.t('تم حفظ القواعد وتفعيلها فوراً في التطبيق', 'Rules saved & live'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final fmt = NumberFormat('#,##0');
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.t('سعر الصرف الرسمي (KRW → SAR ريال سعودي)', 'KRW → SAR Exchange Rate Management'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _saving
                          ? null
                          : () async {
                              setState(() => _saving = true);
                              try {
                                await widget.repo.syncLiveExchangeRate();
                                await _load();
                              } finally {
                                if (mounted) setState(() => _saving = false);
                              }
                            },
                      icon: const Icon(Icons.currency_exchange_rounded),
                      label: Text(s.t('مزامنة حية من open.er-api.com', 'Sync Live FX Rate')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _rateCtrl,
                        decoration: InputDecoration(
                          labelText: s.t('معامل التحويل (1 وون كوري = ر.س)', '1 KRW in SAR'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        '${s.t('آخر تحديث:', 'Last Updated:')} $_updatedAt\n${s.t('المصدر:', 'Source:')} $_rateSource',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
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
                  s.t('قواعد حاسبة الاستيراد والجمارك وضريبة القيمة المضافة السعودية (15%)', 'Saudi Import Cost, Customs & 15% VAT Rules'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _numField(_sedanShipCtrl, s.t('شحن سيدان (ر.س)', 'Sedan Shipping (SAR)')),
                    _numField(_suvShipCtrl, s.t('شحن دفع رباعي SUV (ر.س)', 'SUV Shipping (SAR)')),
                    _numField(_customsCtrl, s.t('الرسوم الجمركية (%)', 'Customs Duty (%)')),
                    _numField(_vatCtrl, s.t('ضريبة القيمة المضافة السعودية (%)', 'Saudi VAT (%)')),
                    _numField(_clearanceCtrl, s.t('التخليص والميناء (ر.س)', 'Port Clearance (SAR)')),
                    _numField(_additionalCtrl, s.t('المواصفات SASO والفحص (ر.س)', 'SASO & Inspection (SAR)')),
                    _numField(_serviceFixedCtrl, s.t('عمولة الخدمة الثابتة (ر.س)', 'Fixed Service Fee (SAR)')),
                    _numField(_servicePercentCtrl, s.t('عمولة نسبية (%)', 'Service Fee (%)')),
                  ],
                ),
                SwitchListTile(
                  value: _marginEnabled,
                  title: Text(s.t('تفعيل هامش خدمة كوريانا في الحاسبة التقديرية', 'Include Koryana Service Margin')),
                  onChanged: (v) {
                    setState(() => _marginEnabled = v);
                    _computeLocalPreview();
                  },
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(s.t('حفظ وتطبيق القواعد بدون تحديث APK', 'Save & Publish Live Rules')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_previewBreakdown != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('معاينة فورية لحاسبة الاستيراد السعودية', 'Live Saudi Import Calculator Preview'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 220,
                        child: TextField(
                          controller: _previewSarCtrl,
                          onChanged: (_) => _computeLocalPreview(),
                          decoration: InputDecoration(labelText: s.t('سعر السيارة في كوريا (ر.س)', 'Car Price (SAR)')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      DropdownButton<String>(
                        value: _previewBody,
                        items: const [
                          DropdownMenuItem(value: 'Sedan', child: Text('Sedan')),
                          DropdownMenuItem(value: 'SUV', child: Text('SUV / RV')),
                        ],
                        onChanged: (v) {
                          setState(() => _previewBody = v ?? 'SUV');
                          _computeLocalPreview();
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(
                    '${s.t('الإجمالي التقديري واصل السعودية:', 'Total Estimated Landed in Saudi Arabia:')} '
                    '${fmt.format(_previewBreakdown!['total'])} ${s.t('ر.س', 'SAR')}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF00B894),
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${s.t('الشحن:', 'Freight:')} ${fmt.format(_previewBreakdown!['ship'])} • '
                    '${s.t('الجمارك:', 'Customs:')} ${fmt.format(_previewBreakdown!['customs'])} • '
                    '${s.t('الضريبة 15%:', 'VAT 15%:')} ${fmt.format(_previewBreakdown!['vat'])} • '
                    '${s.t('التخليص وSASO:', 'Clearance & SASO:')} ${fmt.format((_previewBreakdown!['clearance'] as double) + (_previewBreakdown!['additional'] as double))}',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return SizedBox(
      width: 230,
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        onChanged: (_) => _computeLocalPreview(),
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}

// =============================================================================
// MODULE 14 & 15: API DIAGNOSTICS & API USAGE MONITORING
// =============================================================================
class ApiDiagnosticsAndUsageModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final bool showUsageLogsFirst;

  const ApiDiagnosticsAndUsageModule({
    super.key,
    required this.repo,
    required this.s,
    required this.showUsageLogsFirst,
  });

  @override
  State<ApiDiagnosticsAndUsageModule> createState() => _ApiDiagnosticsAndUsageModuleState();
}

class _ApiDiagnosticsAndUsageModuleState extends State<ApiDiagnosticsAndUsageModule> {
  Map<String, dynamic>? _diag;
  List<Map<String, dynamic>> _logs = const [];
  String? _testMessage;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.repo.fetchDiagnostics(),
        widget.repo.fetchQuotaLogs(limit: 50),
      ]);
      if (mounted) {
        setState(() {
          _diag = results[0] as Map<String, dynamic>;
          _logs = results[1] as List<Map<String, dynamic>>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testMessage = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_loading) return const Center(child: CircularProgressIndicator());

    final d = _diag ?? const {};
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              s.t('تشخيص اتصال ENCAR API ومراقبة الحصة اليومية (100 طلب/يوم)', 'ENCAR API Diagnostics & Daily Quota Monitor'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Wrap(
              spacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    final r = await widget.repo.testEncarConnection();
                    setState(() => _testMessage = r['message']?.toString());
                    _load();
                  },
                  icon: const Icon(Icons.network_check_rounded),
                  label: Text(s.t('اختبار الاتصال الفوري', 'Test Live Connection')),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final cleared = await widget.repo.clearApiCache();
                    setState(() => _testMessage = 'Purged $cleared cached responses.');
                    _load();
                  },
                  icon: const Icon(Icons.cleaning_services_outlined),
                  label: Text(s.t('مسح الكاش (10 دقائق)', 'Purge Cache')),
                ),
              ],
            ),
          ],
        ),
        if (_testMessage != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_testMessage!, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              spacing: 28,
              runSpacing: 16,
              children: [
                _kv('Supabase Edge Status', '${d['backendStatus'] ?? '-'}'),
                _kv('ENCAR Connectivity', '${d['encarConnectivity'] ?? '-'}'),
                _kv('ENCAR Base URL', '${d['encarBaseUrl'] ?? '-'}'),
                _kv('API Secret Status', d['apiKeyConfigured'] == true ? 'Configured (Edge Secret)' : 'Missing'),
                _kv('FCM Secret Status', d['fcmPushConfigured'] == true ? 'Configured' : 'Not Set'),
                _kv('Last HTTP Status', '${d['lastHttpStatus'] ?? '-'}'),
                _kv('Last Latency', '${d['lastResponseTimeMs'] ?? '-'} ms'),
                _kv('Requests Today', '${d['requestsToday'] ?? 0} / ${d['rateLimitLimit'] ?? 100}'),
                _kv('RateLimit Remaining', '${d['rateLimitRemaining'] ?? '-'}'),
                _kv('Cache Entries / Hits', '${d['cacheEntriesCount'] ?? 0} / ${d['cacheTotalHits'] ?? 0}'),
                _kv('Last Error', '${d['lastError'] ?? 'None'}'),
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
                  s.t('سجل طلبات المزود (X-RateLimit-Remaining)', 'Upstream ENCAR API Request Telemetry'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Endpoint')),
                      DataColumn(label: Text('HTTP')),
                      DataColumn(label: Text('Latency')),
                      DataColumn(label: Text('Remaining')),
                      DataColumn(label: Text('Error')),
                      DataColumn(label: Text('UTC Time')),
                    ],
                    rows: _logs
                        .map(
                          (l) => DataRow(
                            cells: [
                              DataCell(Text('${l['endpoint']}')),
                              DataCell(Text('${l['http_status']}')),
                              DataCell(Text('${l['duration_ms']} ms')),
                              DataCell(Text('${l['rate_limit_remaining'] ?? '-'}')),
                              DataCell(Text('${l['error_message'] ?? '-'}')),
                              DataCell(
                                Text(
                                  (l['created_at'] ?? '').toString().replaceFirst('T', ' ').split('.').first,
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kv(String label, String value) {
    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// =============================================================================
// MODULE 16: APPLICATION SETTINGS (Zero Secrets Stored in Database)
// =============================================================================
class AppSettingsModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;

  const AppSettingsModule({super.key, required this.repo, required this.s});

  @override
  State<AppSettingsModule> createState() => _AppSettingsModuleState();
}

class _AppSettingsModuleState extends State<AppSettingsModule> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _countryCode = TextEditingController();
  final _countryAr = TextEditingController();
  final _countryEn = TextEditingController();
  final _currency = TextEditingController();
  final _whatsapp = TextEditingController();
  final _cacheMin = TextEditingController();
  final _privacyAr = TextEditingController();
  final _termsAr = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameAr.dispose();
    _nameEn.dispose();
    _countryCode.dispose();
    _countryAr.dispose();
    _countryEn.dispose();
    _currency.dispose();
    _whatsapp.dispose();
    _cacheMin.dispose();
    _privacyAr.dispose();
    _termsAr.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final m = await widget.repo.fetchSettingsMap();
    if (!mounted) return;
    setState(() {
      _nameAr.text = m['company_name_ar'] ?? 'كوريانا';
      _nameEn.text = m['company_name_en'] ?? 'Koryana';
      _countryCode.text = m['target_country_code'] ?? 'SA';
      _countryAr.text = m['target_country_name_ar'] ?? 'المملكة العربية السعودية';
      _countryEn.text = m['target_country_name_en'] ?? 'Kingdom of Saudi Arabia';
      _currency.text = m['default_currency'] ?? 'SAR';
      _whatsapp.text = m['whatsapp_number'] ?? '966500000000';
      _cacheMin.text = m['cache_search_minutes'] ?? '10';
      _privacyAr.text = m['privacy_policy_ar'] ?? '';
      _termsAr.text = m['terms_ar'] ?? '';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('إعدادات المنصة والهوية والسوق المستهدف', 'Platform Identity, Market & WhatsApp Settings'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _field(_nameAr, s.t('اسم التطبيق (عربي)', 'Brand Name (AR)')),
                    _field(_nameEn, s.t('اسم التطبيق (إنجليزي)', 'Brand Name (EN)')),
                    _field(_countryCode, s.t('رمز الدولة (ISO)', 'Country Code')),
                    _field(_countryAr, s.t('اسم الدولة (عربي)', 'Country Name (AR)')),
                    _field(_countryEn, s.t('اسم الدولة (إنجليزي)', 'Country Name (EN)')),
                    _field(_currency, s.t('العملة الافتراضية', 'Default Currency')),
                    _field(_whatsapp, s.t('رقم واتساب الإدارة (966...)', 'WhatsApp Number (966...)')),
                    _field(_cacheMin, s.t('مدة الكاش بالدقائق (1-10)', 'Cache TTL Minutes (1-10)')),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _privacyAr,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: s.t('سياسة الخصوصية (عربي)', 'Privacy Policy (AR)')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _termsAr,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: s.t('شروط الاستخدام (عربي)', 'Terms of Service (AR)')),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          try {
                            await widget.repo.saveSettings({
                              'company_name_ar': _nameAr.text.trim(),
                              'company_name_en': _nameEn.text.trim(),
                              'target_country_code': _countryCode.text.trim(),
                              'target_country_name_ar': _countryAr.text.trim(),
                              'target_country_name_en': _countryEn.text.trim(),
                              'default_currency': _currency.text.trim(),
                              'whatsapp_number': _whatsapp.text.trim(),
                              'cache_search_minutes': _cacheMin.text.trim(),
                              'cache_detail_minutes': _cacheMin.text.trim(),
                              'privacy_policy_ar': _privacyAr.text.trim(),
                              'terms_ar': _termsAr.text.trim(),
                            });
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.t('تم حفظ الإعدادات بنجاح', 'Settings saved'))),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  icon: const Icon(Icons.save_outlined),
                  label: Text(s.t('حفظ الإعدادات', 'Save Settings')),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(TextEditingController ctrl, String label) {
    return SizedBox(
      width: 260,
      child: TextField(
        controller: ctrl,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
