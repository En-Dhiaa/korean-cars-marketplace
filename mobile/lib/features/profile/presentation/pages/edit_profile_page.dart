import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _newPass = TextEditingController();
  late String _lang;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthCubit>().state.user;
    _name = TextEditingController(text: u?.fullName ?? '');
    _phone = TextEditingController(text: u?.phoneNumber ?? '');
    _lang = u?.preferredLanguage ?? context.read<SettingsCubit>().state.locale.languageCode;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _newPass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.isAr ? 'تعديل الملف الشخصي' : 'Edit Profile')),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state.info != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.info!)));
          }
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error!)));
          }
        },
        builder: (context, state) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.isAr ? 'البيانات الشخصية' : 'Personal Details',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: l10n.fullName,
                  prefixIcon: const Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.phone,
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _lang,
                decoration: InputDecoration(labelText: l10n.language),
                items: const [
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _lang = v);
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: state.loading
                    ? null
                    : () async {
                        final settingsCubit = context.read<SettingsCubit>();
                        final ok = await context.read<AuthCubit>().updateProfile(
                              fullName: _name.text.trim(),
                              phoneNumber: _phone.text.trim(),
                              preferredLanguage: _lang,
                            );
                        if (ok && context.mounted) {
                          await settingsCubit.setLanguage(_lang);
                        }
                      },
                child: Text(l10n.save),
              ),
              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                l10n.isAr ? 'تحديث كلمة المرور' : 'Update Password',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
              OutlinedButton(
                onPressed: state.loading
                    ? null
                    : () async {
                        if (_newPass.text.length < 8) return;
                        final ok = await context.read<AuthCubit>().changePassword(_newPass.text);
                        if (ok) _newPass.clear();
                      },
                child: Text(l10n.isAr ? 'حفظ كلمة المرور الجديدة' : 'Save New Password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
