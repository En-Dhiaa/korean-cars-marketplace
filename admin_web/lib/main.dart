import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'application/cubits/admin_session_cubit.dart';
import 'core/theme/admin_theme.dart';
import 'data/repositories/admin_supabase_repository.dart';
import 'presentation/login/admin_login_page.dart';
import 'presentation/shell/admin_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = AdminSupabaseRepository();
  runApp(KoryanaAdminWebApp(repository: repo));
}

class KoryanaAdminWebApp extends StatelessWidget {
  final AdminSupabaseRepository repository;

  const KoryanaAdminWebApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminSessionCubit(repository)..bootstrap(),
      child: BlocBuilder<AdminSessionCubit, AdminSessionState>(
        builder: (context, state) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'كوريانا — لوحة الإدارة | Koryana Admin',
            theme: AdminTheme.light(),
            darkTheme: AdminTheme.dark(),
            themeMode: state.themeMode,
            locale: Locale(state.languageCode),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: !state.initialized
                ? const Scaffold(body: Center(child: CircularProgressIndicator()))
                : state.adminUser != null
                    ? AdminShellPage(repository: repository)
                    : const AdminLoginPage(),
          );
        },
      ),
    );
  }
}
