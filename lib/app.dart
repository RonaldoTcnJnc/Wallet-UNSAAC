import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/navigation/app_router.dart';
import 'package:wallet_unsaac/core/privacy/privacy_cubit.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/exchange/data/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';

/// Raíz de la aplicación.
///
/// Aquí se inyectan las dependencias que el resto del árbol necesita:
/// - `RepositoryProvider<WalletRepository>`: capa de datos disponible para
///   cualquier pantalla o bloc.
/// - `BlocProvider<ThemeCubit>`: estado global del tema.
///
/// `BlocBuilder` escucha el `ThemeCubit` y reconstruye `MaterialApp` cuando
/// cambia el modo del tema. Es el primer flujo evento → estado → interfaz del
/// curso.
class WalletApp extends StatefulWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    required this.themePreferences,
    required this.initialThemeMode,
    this.walletRepository,
    this.authRepository,
    this.weatherRepository,
    this.exchangeRepository,
    this.weatherCache,
  });

  final FirebaseStatus firebaseStatus;
  final ThemePreferences themePreferences;
  final ThemeMode initialThemeMode;
  final WalletRepository? walletRepository;
  final AuthRepository? authRepository;
  final WeatherRepository? weatherRepository;
  final ExchangeRepository? exchangeRepository;
  final WeatherCache? weatherCache;

  @override
  State<WalletApp> createState() => _WalletAppState();
}

class _WalletAppState extends State<WalletApp> {
  AppRouter? _appRouter;

  @override
  void dispose() {
    _appRouter?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          create: (_) =>
              widget.walletRepository ??
              (widget.firebaseStatus.isReady
                  ? FirestoreWalletRepository()
                  : InMemoryWalletRepository()),
        ),
        RepositoryProvider<AuthRepository>(
          create: (_) =>
              widget.authRepository ??
              (widget.firebaseStatus.isReady
                  ? FirebaseAuthRepository()
                  : InMemoryAuthRepository(
                      initialUser: const AuthUser(
                        uid: 'demo-user',
                        email: 'demo@unsaac.edu.pe',
                        displayName: 'Estudiante UNSAAC',
                      ),
                    )),
        ),
        RepositoryProvider<WeatherRepository>(
          create: (_) =>
              widget.weatherRepository ?? OpenMeteoWeatherRepository(),
        ),
        RepositoryProvider<ExchangeRepository>(
          create: (_) => widget.exchangeRepository ?? ExchangeRateRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => PrivacyCubit()),
          BlocProvider(
            create: (_) => ThemeCubit(
              themePreferences: widget.themePreferences,
              initialMode: widget.initialThemeMode,
            ),
          ),
          BlocProvider(
            lazy: false,
            create: (context) =>
                MovementsBloc(context.read<WalletRepository>())
                  ..add(const MovementsStarted()),
          ),
          BlocProvider(
            lazy: false,
            create: (context) =>
                AuthBloc(repository: context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (context) => WeatherBloc(
              context.read<WeatherRepository>(),
              cache: widget.weatherCache,
            ),
          ),
          BlocProvider(
            create: (context) =>
                ExchangeBloc(context.read<ExchangeRepository>()),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            final authBloc = context.read<AuthBloc>();
            _appRouter ??= AppRouter(
              authBloc: authBloc,
              firebaseStatus: widget.firebaseStatus,
            );
            return BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) =>
                  previous is AuthUnauthenticated &&
                  current is AuthAuthenticated,
              listener: (context, state) {
                context.read<MovementsBloc>().add(const MovementsStarted());
              },
              child: MaterialApp.router(
                title: 'Wallet UNSAAC',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(seedColor: themeState.seedColor),
                darkTheme: AppTheme.dark(seedColor: themeState.seedColor),
                themeMode: themeState.mode,
                routerConfig: _appRouter!.router,
              ),
            );
          },
        ),
      ),
    );
  }
}
