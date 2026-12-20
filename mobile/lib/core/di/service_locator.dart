import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/cars/data/cars_repository.dart';
import '../../features/cars/presentation/cubit/cars_cubits.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/chat/presentation/cubit/chat_cubit.dart';
import '../../features/compare/presentation/cubit/compare_cubit.dart';
import '../../features/favorites/data/favorites_repository.dart';
import '../../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/requests/data/requests_repository.dart';
import '../../features/requests/presentation/cubit/requests_cubit.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../network/api_client.dart';
import '../services/fcm_push_service.dart';
import '../storage/secure_storage_service.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);
  sl.registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage());
  sl.registerSingleton<SecureStorageService>(SecureStorageService(sl(), sl()));
  sl.registerSingleton<ApiClient>(ApiClient(sl()));
  sl.registerSingleton<FcmPushService>(FcmPushService());

  // Repositories (100% Direct ENCAR API + Local Offline Phone Storage)
  sl.registerLazySingleton<NotificationsRepository>(() => NotificationsRepository(sl()));
  sl.registerLazySingleton<AuthRepository>(() => AuthRepository(sl()));
  sl.registerLazySingleton<FavoritesRepository>(() => FavoritesRepository(sl()));
  sl.registerLazySingleton<CarsRepository>(() => CarsRepository(sl(), sl(), sl(), sl()));
  sl.registerLazySingleton<RequestsRepository>(() => RequestsRepository(sl()));
  sl.registerLazySingleton<ChatRepository>(() => ChatRepository(sl()));

  // Singleton / Shared Cubits (preserving state across Floating Bottom Nav tabs)
  sl.registerLazySingleton<SettingsCubit>(() => SettingsCubit(sl(), sl()));
  sl.registerLazySingleton<AuthCubit>(() => AuthCubit(sl()));
  sl.registerLazySingleton<FavoritesCubit>(() => FavoritesCubit(sl())..load());
  sl.registerLazySingleton<CompareCubit>(() => CompareCubit(sl()));
  sl.registerLazySingleton<RequestsCubit>(() => RequestsCubit(sl())..loadMine());
  sl.registerLazySingleton<ChatCubit>(() => ChatCubit(sl()));
  sl.registerLazySingleton<HomeCubit>(() => HomeCubit(sl()));
  sl.registerLazySingleton<CarsListCubit>(() => CarsListCubit(sl()));
  sl.registerFactory<CarDetailsCubit>(() => CarDetailsCubit(sl()));
}
