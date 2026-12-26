import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/firebase_status.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/profile_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/wallet/presentation/pages/movement_detail_page.dart';
import '../../features/wallet/presentation/pages/route_error_page.dart';
import '../../features/wallet/presentation/pages/shell_scaffold.dart';
import '../../features/wallet/presentation/pages/trash_page.dart';
import '../../features/wallet/presentation/pages/wallet_home_page.dart';
import '../../features/wallet/presentation/pages/settings_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import 'app_routes.dart';
import 'go_router_refresh_stream.dart';

class AppRouter {
  AppRouter({
    required AuthBloc authBloc,
    required FirebaseStatus firebaseStatus,
  }) : _authBloc = authBloc {
    _refreshListenable = GoRouterRefreshStream(authBloc.stream);

    router = GoRouter(
      initialLocation: AppRoutes.splash.path,
      refreshListenable: _refreshListenable,
      redirect: _redirect,
      errorBuilder: (context, state) => RouteErrorPage(error: state.error),
      routes: [
        GoRoute(
          path: AppRoutes.splash.path,
          name: AppRoutes.splash.name,
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: AppRoutes.login.path,
          name: AppRoutes.login.name,
          builder: (context, state) => const AuthPage(),
        ),
        GoRoute(
          path: AppRoutes.register.path,
          name: AppRoutes.register.name,
          builder: (context, state) => const AuthPage(initialRegister: true),
        ),
        GoRoute(
          path: AppRoutes.movementDetail.path,
          name: AppRoutes.movementDetail.name,
          builder: (context, state) =>
              MovementDetailPage(id: state.pathParameters['id'] ?? ''),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => ShellScaffold(
            navigationShell: navigationShell,
            children: const [],
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home.path,
                  name: AppRoutes.home.name,
                  builder: (context, state) =>
                      WalletHomePage(firebaseStatus: firebaseStatus),
                  routes: [
                    GoRoute(
                      path: 'trash',
                      name: AppRoutes.trash.name,
                      builder: (context, state) => const TrashPage(),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.dashboard.path,
                  name: AppRoutes.dashboard.name,
                  builder: (context, state) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile.path,
                  name: AppRoutes.profile.name,
                  builder: (context, state) => const ProfilePage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.settings.path,
                  name: AppRoutes.settings.name,
                  builder: (context, state) => const SettingsPage(),
                  routes: [
                    GoRoute(
                      path: ':section',
                      name: AppRoutes.settingsSection.name,
                      builder: (context, state) => SettingsPage(
                        section: state.pathParameters['section'],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  final AuthBloc _authBloc;
  late final GoRouterRefreshStream _refreshListenable;
  late final GoRouter router;

  String? _redirect(BuildContext context, GoRouterState state) {
    final authState = _authBloc.state;
    final location = state.uri.path;

    if (state.uri.scheme == 'wallet' && state.uri.host == 'movement') {
      final id = state.uri.pathSegments.isEmpty
          ? ''
          : state.uri.pathSegments.last;
      if (id.isNotEmpty) {
        if (authState is AuthAuthenticated) return '/movement/$id';
        if (authState is AuthUnauthenticated) return AppRoutes.login.path;
        if (authState is AuthInitial || authState is AuthLoading) {
          return AppRoutes.splash.path;
        }
      }
    }

    if (authState is AuthInitial || authState is AuthLoading) {
      if (location == AppRoutes.splash.path) return null;
      return AppRoutes.splash.path;
    }

    if (authState is AuthAuthenticated) {
      if (location == AppRoutes.login.path ||
          location == AppRoutes.register.path ||
          location == AppRoutes.splash.path) {
        return AppRoutes.home.path;
      }
      return null;
    }

    if (location == AppRoutes.login.path ||
        location == AppRoutes.register.path) {
      return null;
    }

    return AppRoutes.login.path;
  }

  void dispose() {
    router.dispose();
    _refreshListenable.dispose();
  }
}
