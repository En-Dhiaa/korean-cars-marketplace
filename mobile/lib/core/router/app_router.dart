import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/cars/presentation/cubit/cars_cubits.dart';
import '../../features/cars/presentation/pages/car_details_page.dart';
import '../../features/cars/presentation/pages/cars_listing_page.dart';
import '../../features/cars/presentation/pages/home_page.dart';
import '../../features/cars/presentation/pages/saved_searches_page.dart';
import '../../features/cars/presentation/pages/showroom_page.dart';
import '../../features/chat/presentation/pages/chat_room_page.dart';
import '../../features/chat/presentation/pages/conversations_page.dart';
import '../../features/compare/presentation/pages/compare_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/pages/splash_page.dart';
import '../../features/profile/presentation/pages/diagnostics_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/info_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/requests/presentation/pages/my_requests_page.dart';
import '../../features/shell/presentation/main_shell_page.dart';
import '../di/service_locator.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
    GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordPage()),

    // Stateful 5-Tab Shell preserving state & scroll position without re-fetching on tab switch
    StatefulShellRoute.indexedStack(
      builder: (_, _, navigationShell) => MainShellPage(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const HomePage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/cars',
              builder: (_, state) => CarsListingPage(
                initialQuery: state.uri.queryParameters['q'],
                initialBrand: state.uri.queryParameters['brand'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/favorites',
              builder: (_, _) => const FavoritesPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/requests',
              builder: (_, _) => const MyRequestsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (_, _) => const ProfilePage(),
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      path: '/car/:id',
      builder: (_, state) => BlocProvider(
        create: (_) => sl<CarDetailsCubit>(),
        child: CarDetailsPage(carId: state.pathParameters['id']!),
      ),
    ),
    GoRoute(path: '/showroom', builder: (_, _) => const ShowroomPage()),
    GoRoute(path: '/saved-searches', builder: (_, _) => const SavedSearchesPage()),
    GoRoute(path: '/notifications', builder: (_, _) => const NotificationsPage()),
    GoRoute(path: '/diagnostics', builder: (_, _) => const DiagnosticsPage()),
    GoRoute(path: '/compare', builder: (_, _) => const ComparePage()),
    GoRoute(path: '/conversations', builder: (_, _) => const ConversationsPage()),
    GoRoute(
      path: '/chat/:id',
      builder: (_, state) => ChatRoomPage(
        conversationId: state.pathParameters['id']!,
        title: state.uri.queryParameters['title'] ?? 'كوريانا',
      ),
    ),
    GoRoute(
      path: '/info',
      builder: (_, state) => InfoPage(type: state.uri.queryParameters['type'] ?? 'about'),
    ),
    GoRoute(path: '/edit-profile', builder: (_, _) => const EditProfilePage()),
  ],
);
