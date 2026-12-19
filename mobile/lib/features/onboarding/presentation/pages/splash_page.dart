import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await context.read<SettingsCubit>().loadPublicConfig();
    await context.read<AuthCubit>().checkSession();
    if (mounted && context.read<AuthCubit>().state.isAuthenticated) {
      context.read<FavoritesCubit>().load();
    }
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    final done = sl<SecureStorageService>().isOnboardingDone();
    context.go(done ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.navy, Color(0xFF1E3A8A)],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _ctrl,
            child: ScaleTransition(
              scale: Tween(begin: 0.85, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 92,
                    width: 92,
                    decoration: BoxDecoration(
                      color: AppTheme.accentGold,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 10))],
                    ),
                    child: const Icon(Icons.directions_car_filled_rounded, size: 52, color: AppTheme.navy),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.appName, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(l10n.tagline, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
