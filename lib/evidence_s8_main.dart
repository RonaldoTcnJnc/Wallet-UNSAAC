import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Entrypoint aislado para capturas/evidencias de Sesión 8 con preferencias en memoria.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final themePreferences = await SharedPreferencesThemePreferences.create();
  final initialThemeMode = await themePreferences.loadMode();

  runApp(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      themePreferences: themePreferences,
      initialThemeMode: initialThemeMode,
      walletRepository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: _movements,
      ),
      authRepository: InMemoryAuthRepository(
        initialUser: const AuthUser(
          uid: 'evidence-user',
          email: 'evidencia@unsaac.edu.pe',
          displayName: 'Estudiante UNSAAC',
        ),
      ),
    ),
  );
}

final List<Movement> _movements = [
  Movement(
    id: 'ev-1',
    title: 'Sueldo',
    category: 'Trabajo',
    amount: 1500,
    type: MovementType.income,
    date: DateTime(2025, 12, 5),
  ),
  Movement(
    id: 'ev-2',
    title: 'Pensión',
    category: 'Educación',
    amount: 100,
    type: MovementType.expense,
    date: DateTime(2025, 12, 10),
  ),
  Movement(
    id: 'ev-3',
    title: 'Beca',
    category: 'Beca',
    amount: 800,
    type: MovementType.income,
    date: DateTime(2026, 1, 8),
  ),
  Movement(
    id: 'ev-4',
    title: 'Pasajes',
    category: 'Transporte',
    amount: 200,
    type: MovementType.expense,
    date: DateTime(2026, 1, 12),
  ),
  Movement(
    id: 'ev-5',
    title: 'Venta',
    category: 'Ingreso extra',
    amount: 600,
    type: MovementType.income,
    date: DateTime(2026, 2, 6),
  ),
  Movement(
    id: 'ev-6',
    title: 'Almuerzo',
    category: 'Alimentación',
    amount: 80,
    type: MovementType.expense,
    date: DateTime(2026, 2, 15),
  ),
];
