import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/cars/presentation/cubit/cars_cubits.dart';
import '../../features/cars/presentation/pages/car_details_page.dart';
import '../../features/cars/presentation/pages/cars_listing_page.dart';
import '../../features/cars/presentation/pages/home_page.dart';
import '../../features/chat/presentation/pages/chat_room_page.dart';
import '../../features/chat/presentation/pages/conversations_page.dart';
import '../../features/compare/presentation/pages/compare_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/pages/splash_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/info_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/requests/presentation/pages/my_requests_page.dart';
import '../../features/shell/presentation/main_shell_page.dart';
import '../di/service_locator.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingPage()),
    GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
    GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
    GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordPage()),
    GoRoute(
      path: '/home',
      builder: (_, __) => MainShellPage(
        currentIndex: 0,
        child: BlocProvider(create: (_) => sl<HomeCubit>(), child: const HomePage()),
      ),
    ),
    GoRoute(
      path: '/cars',
      builder: (_, state) => MainShellPage(
        currentIndex: 1,
        child: BlocProvider(
          create: (_) => sl<CarsListCubit>(),
          child: CarsListingPage(
            initialQuery: state.uri.queryParameters['q'],
            initialBrand: state.uri.queryParameters['brand'],
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/favorites',
      builder: (_, __) => const MainShellPage(currentIndex: 2, child: FavoritesPage()),
    ),
    GoRoute(
      path: '/requests',
      builder: (_, __) => const MainShellPage(currentIndex: 3, child: MyRequestsPage()),
    ),
    GoRoute(
      path: '/profile',
      builder: (_, __) => const MainShellPage(currentIndex: 4, child: ProfilePage()),
    ),
    GoRoute(
      path: '/car/:id',
      builder: (_, state) => BlocProvider(
        create: (_) => sl<CarDetailsCubit>(),
        child: CarDetailsPage(carId: state.pathParameters['id']!),
      ),
    ),
    GoRoute(path: '/compare', builder: (_, __) => const ComparePage()),
    GoRoute(path: '/conversations', builder: (_, __) => const ConversationsPage()),
    GoRoute(
      path: '/chat/:id',
      builder: (_, state) => ChatRoomPage(
        conversationId: state.pathParameters['id']!,
        title: state.uri.queryParameters['title'] ?? 'Support',
      ),
    ),
    GoRoute(
      path: '/info',
      builder: (_, state) => InfoPage(type: state.uri.queryParameters['type'] ?? 'about'),
    ),
    GoRoute(
      path: '/edit-profile',
      builder: (_, __) => const EditProfilePage(),
    ),
  ],
);
