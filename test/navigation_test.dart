import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/navigation/app_router.dart';
import 'package:wallet_unsaac/core/privacy/privacy_cubit.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';

class _MemoryThemePreferences implements ThemePreferences {
  @override
  Future<ThemeMode> loadMode() async => ThemeMode.system;

  @override
  Future<void> saveMode(ThemeMode mode) async {}
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.initialUser});

  final AuthUser? initialUser;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield initialUser;
    yield* _controller.stream;
  }

  void emit(AuthUser? user) => _controller.add(user);

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    const user = AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe');
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    const user = AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe');
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _controller.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final user = AuthUser(
      uid: 'uid-test',
      email: 'test@unsaac.edu.pe',
      displayName: name.trim().isEmpty ? null : name.trim(),
    );
    _controller.add(user);
    return user;
  }

  void dispose() => _controller.close();
}

class _FakeWeatherRepository implements WeatherRepository {
  @override
  Future<Weather> fetchWeather() async => Weather(
    city: 'Cusco',
    temperatureC: 18,
    relativeHumidityPercent: 55,
    windSpeedKmh: 7,
    weatherCode: 0,
    condition: 'Despejado',
    observedAt: DateTime(2026, 12, 25, 12),
  );
}

class _FakeExchangeRepository implements ExchangeRepository {
  @override
  Future<ExchangeRate> fetchPenToUsd() async => ExchangeRate(
    base: 'PEN',
    target: 'USD',
    rate: 0.2685,
    updatedAt: DateTime.utc(2026, 12, 25),
  );
}

Future<
  ({GoRouter router, _FakeAuthRepository authRepository, AuthBloc authBloc})
>
_pumpNavigationApp(WidgetTester tester, {AuthUser? initialUser}) async {
  final authRepository = _FakeAuthRepository(initialUser: initialUser);
  final authBloc = AuthBloc(repository: authRepository)
    ..add(const AuthStarted());
  final walletRepository =
      InMemoryWalletRepository(latency: Duration.zero) as WalletRepository;
  final movementsBloc = MovementsBloc(walletRepository)
    ..add(const MovementsStarted());
  final appRouter = AppRouter(
    authBloc: authBloc,
    firebaseStatus: const FirebaseStatus.notConfigured(),
  );
  final themePreferences = _MemoryThemePreferences();

  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<WalletRepository>.value(value: walletRepository),
        RepositoryProvider<WeatherRepository>.value(
          value: _FakeWeatherRepository(),
        ),
        RepositoryProvider<ExchangeRepository>.value(
          value: _FakeExchangeRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: authBloc),
          BlocProvider.value(value: movementsBloc),
          BlocProvider(
            create: (context) => WeatherBloc(context.read<WeatherRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                ExchangeBloc(context.read<ExchangeRepository>()),
          ),
          BlocProvider(create: (_) => PrivacyCubit()),
          BlocProvider(
            create: (_) => ThemeCubit(
              themePreferences: themePreferences,
              initialMode: ThemeMode.system,
            ),
          ),
        ],
        child: BlocBuilder<ThemeCubit, dynamic>(
          builder: (context, themeState) {
            return MaterialApp.router(
              title: 'Wallet UNSAAC navegación',
              theme: AppTheme.light(seedColor: themeState.seedColor),
              darkTheme: AppTheme.dark(seedColor: themeState.seedColor),
              themeMode: themeState.mode,
              routerConfig: appRouter.router,
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() {
    appRouter.dispose();
    movementsBloc.close();
    authBloc.close();
    authRepository.dispose();
  });
  return (
    router: appRouter.router,
    authRepository: authRepository,
    authBloc: authBloc,
  );
}

void main() {
  testWidgets('sin sesión /home redirige a /login', (tester) async {
    final app = await _pumpNavigationApp(tester);

    app.router.go('/home');
    await tester.pumpAndSettle();

    expect(app.router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('con sesión /login redirige a /home', (tester) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/login');
    await tester.pumpAndSettle();

    expect(app.router.routeInformationProvider.value.uri.path, '/home');
  });

  testWidgets('logout desde perfil vuelve a /login', (tester) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/profile');
    await tester.pumpAndSettle();

    app.authRepository.emit(null);
    await tester.pumpAndSettle();

    expect(app.router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('detalle muestra el parámetro del movimiento', (tester) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/movement/tx-001');
    await tester.pumpAndSettle();

    expect(
      app.router.routeInformationProvider.value.uri.path,
      '/movement/tx-001',
    );
    expect(find.text('Detalle del movimiento'), findsOneWidget);
  });

  testWidgets('ruta inexistente muestra la página de error', (tester) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/ruta-inexistente');
    await tester.pumpAndSettle();

    expect(find.text('Ruta no encontrada'), findsOneWidget);
  });

  testWidgets('deep link abre detalle con sesión y redirige sin sesión', (
    tester,
  ) async {
    final authenticatedApp = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    authenticatedApp.router.go('wallet://movement/tx-001');
    await tester.pumpAndSettle();

    expect(
      authenticatedApp.router.routeInformationProvider.value.uri.path,
      '/movement/tx-001',
    );
    expect(find.text('Detalle del movimiento'), findsOneWidget);

    authenticatedApp.authRepository.emit(null);
    await tester.pumpAndSettle();
    authenticatedApp.router.go('wallet://movement/tx-001');
    await tester.pumpAndSettle();

    expect(
      authenticatedApp.router.routeInformationProvider.value.uri.path,
      '/login',
    );
  });

  testWidgets('sesión expirada desde perfil redirige con mensaje', (
    tester,
  ) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/profile');
    await tester.pumpAndSettle();

    app.authBloc.add(const AuthSessionExpired());
    await tester.pumpAndSettle();

    expect(app.authBloc.state, isA<AuthUnauthenticated>());
    final expiredState = app.authBloc.state as AuthUnauthenticated;
    expect(expiredState.expired, isTrue);
    expect(expiredState.message, 'Tu sesión expiró. Vuelve a iniciar sesión.');

    app.authRepository.emit(null);
    await tester.pumpAndSettle();

    expect(app.router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('settings navega a una sección válida', (tester) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/settings/theme');
    await tester.pumpAndSettle();

    expect(
      app.router.routeInformationProvider.value.uri.path,
      '/settings/theme',
    );
    expect(find.text('Tema'), findsWidgets);
  });

  testWidgets('settings rechaza una sección inválida', (tester) async {
    final app = await _pumpNavigationApp(
      tester,
      initialUser: const AuthUser(uid: 'uid-test', email: 'test@unsaac.edu.pe'),
    );

    app.router.go('/settings/seccion-inexistente');
    await tester.pumpAndSettle();

    expect(
      app.router.routeInformationProvider.value.uri.path,
      '/settings/seccion-inexistente',
    );
    expect(find.text('Sección de ajustes no válida.'), findsOneWidget);
  });
}
