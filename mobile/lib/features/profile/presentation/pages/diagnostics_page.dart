import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/fcm_push_service.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cars/data/cars_repository.dart';

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  Map<String, dynamic>? _diag;
  String? _error;
  bool _loading = true;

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
    final (data, err) = await sl<CarsRepository>().getAdminDiagnostics();
    if (mounted) {
      setState(() {
        _diag = data;
        _error = err?.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final api = sl<ApiClient>();
    final fcm = sl<FcmPushService>();
    final auth = context.watch<AuthCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.diagnosticsTitle),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Client & Cloud Layer Health',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const Divider(height: 20),
                  _row('Supabase Connected', api.isInitialized ? 'Connected (HTTPS)' : 'Not Configured'),
                  _row('Supabase Endpoint', api.supabaseUrl.isEmpty ? 'Not Set' : api.supabaseUrl),
                  _row(
                    'Authentication Status',
                    auth.isAuthenticated
                        ? 'Authenticated (${auth.user!.role.toUpperCase()} via ${auth.user!.authProvider})'
                        : 'Guest (Unauthenticated)',
                  ),
                  _row(
                    'FCM Client Status',
                    fcm.isFirebaseReady ? 'Ready (Token Registered)' : 'Pending google-services.json',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Server Diagnostics Notice: $_error\n(Sign in with an Admin/Staff account to read Edge Function telemetry.)',
                  style: const TextStyle(color: Colors.orangeAccent),
                ),
              ),
            )
          else if (_diag != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Supabase Edge Function & ENCAR API Telemetry (Zero Secrets Exposed)',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const Divider(height: 20),
                    _row('Backend Connectivity', '${_diag!['backendStatus']}'),
                    _row('ENCAR API Connectivity', '${_diag!['encarConnectivity']}'),
                    _row('ENCAR Base URL', '${_diag!['encarBaseUrl']}'),
                    _row(
                      'API Configuration Status',
                      _diag!['apiKeyConfigured'] == true
                          ? 'Configured (${_diag!['apiKeySource']})'
                          : 'Missing ENCAR_API_KEY Secret',
                    ),
                    _row('Last HTTP Status', '${_diag!['lastHttpStatus'] ?? '-'}'),
                    _row('Response Time', '${_diag!['lastResponseTimeMs'] ?? '-'} ms'),
                    _row(
                      'Last Successful Request',
                      '${_diag!['lastSuccessfulRequestAt'] ?? '-'}',
                    ),
                    _row(
                      'Rate Limit Remaining',
                      '${_diag!['rateLimitRemaining'] ?? '-'} / ${_diag!['rateLimitLimit'] ?? 100}',
                    ),
                    _row('Requests Today', '${_diag!['requestsToday'] ?? 0}'),
                    _row(
                      '10-Min Cache Entries / Hits',
                      '${_diag!['cacheEntriesCount'] ?? 0} / ${_diag!['cacheTotalHits'] ?? 0}',
                    ),
                    _row(
                      'KRW → SAR Exchange Rate',
                      '${_diag!['exchangeRateKrwToSar']} (${_diag!['exchangeRateUpdatedAt']})',
                    ),
                    _row('Last Error', '${_diag!['lastError'] ?? 'None'}'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(k, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
          ),
          Expanded(
            flex: 5,
            child: Text(v, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
