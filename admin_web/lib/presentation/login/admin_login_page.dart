import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/cubits/admin_session_cubit.dart';
import '../../core/config/supabase_config.dart';
import '../../core/l10n/admin_strings.dart';
import '../../core/theme/admin_theme.dart';

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _urlCtrl = TextEditingController(text: AdminSupabaseConfig.supabaseUrl);
  final _anonCtrl = TextEditingController(text: AdminSupabaseConfig.supabaseAnonKey);

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _urlCtrl.dispose();
    _anonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminSessionCubit, AdminSessionState>(
      builder: (context, state) {
        final s = AdminStrings(state.languageCode);
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AdminTheme.deepNavy, Color(0xFF0E224A)],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Card(
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AdminTheme.saudiEmerald,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.directions_car_filled_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.t('كوريانا — لوحة الإدارة', 'Koryana Admin'),
                                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    Text(
                                      s.t(
                                        'منصة السيارات الكورية للسوق السعودي 🇸🇦',
                                        'Saudi Korean Cars Marketplace 🇸🇦',
                                      ),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  context.read<AdminSessionCubit>().toggleLanguage(),
                              icon: const Icon(Icons.language, size: 18),
                              label: Text(s.isAr ? 'EN' : 'العربية'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (state.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.redAccent),
                            ),
                            child: Text(
                              state.errorMessage!,
                              style: const TextStyle(color: Colors.redAccent),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (!state.supabaseReady) ...[
                          Text(
                            s.t(
                              'إعداد اتصال مشروع Supabase السحابي',
                              'Connect Live Supabase Cloud Project',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _urlCtrl,
                            decoration: const InputDecoration(
                              labelText: 'SUPABASE_URL (https://<ref>.supabase.co)',
                              prefixIcon: Icon(Icons.cloud_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _anonCtrl,
                            decoration: const InputDecoration(
                              labelText: 'SUPABASE_ANON_KEY (Public Anon Key)',
                              prefixIcon: Icon(Icons.vpn_key_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: state.loading
                                ? null
                                : () => context
                                    .read<AdminSessionCubit>()
                                    .connectSupabaseProject(_urlCtrl.text, _anonCtrl.text),
                            icon: const Icon(Icons.link),
                            label: Text(s.t('حفظ وربط Supabase', 'Connect Supabase')),
                          ),
                        ] else ...[
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: s.t('البريد الإلكتروني للمشرف', 'Admin Email'),
                              prefixIcon: const Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            onSubmitted: (_) => _submitLogin(context),
                            decoration: InputDecoration(
                              labelText: s.t('كلمة المرور', 'Password'),
                              prefixIcon: const Icon(Icons.lock_outline),
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: state.loading ? null : () => _submitLogin(context),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            child: state.loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(s.t('تسجيل الدخول للوحة الإدارة', 'Sign In to Dashboard')),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: state.loading
                                ? null
                                : () => context.read<AdminSessionCubit>().signInWithGoogle(),
                            icon: const Icon(Icons.account_circle_outlined),
                            label: Text(
                              s.t('الدخول بحساب Google للمشرفين', 'Continue with Admin Google'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _submitLogin(BuildContext context) {
    context.read<AdminSessionCubit>().signIn(_emailCtrl.text, _passwordCtrl.text);
  }
}
