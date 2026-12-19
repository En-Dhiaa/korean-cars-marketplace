import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../cubit/auth_cubit.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();
  final _token = TextEditingController();
  final _newPass = TextEditingController();
  bool _hasTokenStep = false;

  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _newPass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPassword)),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state.info != null && state.info!.contains('Password updated')) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.info!)));
            context.pop();
          }
        },
        builder: (context, state) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.isAr
                    ? 'أدخل بريدك الإلكتروني لإصدار رمز إعادة تعيين كلمة المرور. إذا وصلك رمز التعيين من الإدارة أو البريد، أدخله أدناه.'
                    : 'Enter your email to generate a password reset code. If you have a reset code, enter it below.',
                style: TextStyle(color: Colors.grey.shade600, height: 1.5),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: l10n.email, prefixIcon: const Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 16),
              if (!_hasTokenStep)
                ElevatedButton(
                  onPressed: state.loading ? null : () => context.read<AuthCubit>().forgotPassword(_email.text.trim()),
                  child: Text(l10n.shareOrSend),
                ),
              TextButton(
                onPressed: () => setState(() => _hasTokenStep = !_hasTokenStep),
                child: Text(_hasTokenStep
                    ? (l10n.isAr ? 'العودة لطلب رمز جديد' : 'Request a new code instead')
                    : (l10n.isAr ? 'لديّ رمز إعادة التعيين بالفعل' : 'I already have a reset code')),
              ),
              if (_hasTokenStep) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _token,
                  decoration: InputDecoration(
                    labelText: l10n.isAr ? 'رمز إعادة التعيين' : 'Reset Code',
                    prefixIcon: const Icon(Icons.vpn_key_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPass,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.isAr ? 'كلمة المرور الجديدة (8+ أحرف)' : 'New Password (8+ chars)',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: state.loading
                      ? null
                      : () => context.read<AuthCubit>().resetPassword(
                            _email.text.trim(),
                            _token.text.trim(),
                            _newPass.text,
                          ),
                  child: Text(l10n.save),
                ),
              ],
              if (state.info != null) ...[
                const SizedBox(height: 16),
                Text(state.info!, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
              ],
              if (state.error != null) ...[
                const SizedBox(height: 16),
                Text(state.error!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
