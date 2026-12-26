abstract final class AppRoutes {
  static const splash = AppRoute('/splash', 'splash');
  static const login = AppRoute('/login', 'login');
  static const register = AppRoute('/register', 'register');
  static const home = AppRoute('/home', 'home');
  static const dashboard = AppRoute('/dashboard', 'dashboard');
  static const trash = AppRoute('/home/trash', 'trash');
  static const profile = AppRoute('/profile', 'profile');
  static const movementDetail = AppRoute('/movement/:id', 'movementDetail');
  static const settings = AppRoute('/settings', 'settings');
  static const settingsSection = AppRoute(
    '/settings/:section',
    'settingsSection',
  );
}

class AppRoute {
  const AppRoute(this.path, this.name);

  final String path;
  final String name;
}
