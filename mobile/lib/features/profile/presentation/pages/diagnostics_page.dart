import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cars/data/cars_repository.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  Map<String, dynamic>? _diag;
  String? _statusMsg;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final (data, _) = await sl<CarsRepository>().getAdminDiagnostics();
    if (mounted) {
      setState(() {
        _diag = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final d = _diag ?? const {};

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.diagnosticsTitle),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_statusMsg != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        _statusMsg!,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryEmerald,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'تشخيص الاتصال المباشر مع ENCAR API' : 'Direct ENCAR API Diagnostics',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                        const Divider(height: 20),
                        _row('Mode', '${d['mode'] ?? '-'}'),
                        _row('Base URL', '${d['encarBaseUrl'] ?? '-'}'),
                        _row(
                          'API Key',
                          d['apiKeyConfigured'] == true
                              ? 'Configured (${d['apiKeyMasked']})'
                              : 'Missing',
                        ),
                        _row('Last HTTP Status', '${d['lastHttpStatus'] ?? '-'}'),
                        _row('Response Time', '${d['lastResponseTimeMs'] ?? '-'} ms'),
                        _row(
                          'Daily Quota Remaining',
                          '${d['rateLimitRemaining'] ?? '-'} / ${d['rateLimitLimit'] ?? 100}',
                        ),
                        _row('Requests Today (Local)', '${d['requestsToday'] ?? 0}'),
                        _row('10-Min Cached Responses', '${d['cacheEntriesCount'] ?? 0}'),
                        _row('KRW → SAR Rate', '${d['krwToSarRate']}'),
                        _row('FX Updated', '${d['fxUpdatedAt']}'),
                        _row('Last Error', '${d['lastError'] ?? 'None'}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  icon: const Icon(Icons.network_check_rounded),
                  label: Text(isAr ? 'اختبار الاتصال الحي (/api/count)' : 'Test Live Connection'),
                  onPressed: () async {
                    final (total, err) = await sl<CarsRepository>().testLiveCount();
                    setState(() {
                      _statusMsg = err != null
                          ? 'Error: ${err.message}'
                          : 'Connected! Live ENCAR vehicles: $total';
                    });
                    _load();
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.currency_exchange_rounded),
                  label: Text(isAr ? 'تحديث سعر الصرف KRW → SAR' : 'Sync Live KRW -> SAR Rate'),
                  onPressed: () async {
                    final ok = await context.read<SettingsCubit>().syncFxNow();
                    setState(() {
                      _statusMsg = ok
                          ? (isAr ? 'تم تحديث سعر الصرف بنجاح!' : 'FX rate updated!')
                          : (isAr ? 'تعذر التحديث الآن.' : 'Could not sync FX right now.');
                    });
                    _load();
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.cleaning_services_outlined),
                  label: Text(isAr ? 'مسح الكاش المؤقت (لا يمس المفضلة)' : 'Clear API Cache (keeps Favorites)'),
                  onPressed: () async {
                    final cleared = await sl<CarsRepository>().clearLocalCache();
                    setState(() {
                      _statusMsg = isAr
                          ? 'تم مسح $cleared استجابة مؤقتة (المفضلة محفوظة).'
                          : 'Cleared $cleared cached API entries (Favorites preserved).';
                    });
                    _load();
                  },
                ),
              ],
            ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 4, child: Text(k, style: const TextStyle(fontSize: 12.5, color: Colors.grey))),
            Expanded(flex: 5, child: Text(v, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700))),
          ],
        ),
      );
}
