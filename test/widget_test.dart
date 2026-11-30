import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';

class _MemoryThemePreferences implements ThemePreferences {
  @override
  Future<ThemeMode> loadMode() async => ThemeMode.system;

  @override
  Future<void> saveMode(ThemeMode mode) async {}
}

WalletApp _createApp() => WalletApp(
  firebaseStatus: const FirebaseStatus.notConfigured(),
  themePreferences: _MemoryThemePreferences(),
  initialThemeMode: ThemeMode.system,
);

void main() {
  testWidgets('la pantalla principal muestra el saldo de demostración', (
    tester,
  ) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    expect(find.text('Wallet UNSAAC'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('S/ 1,274.60'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Firebase: no configurado (modo local)'),
      find.byType(ListView),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    expect(find.text('Firebase: no configurado (modo local)'), findsOneWidget);
  });

  testWidgets('el botón recorre los tres modos y refleja el modo actual', (
    tester,
  ) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app().themeMode, ThemeMode.system);
    expect(
      find.byTooltip('Tema del sistema. Cambiar a tema claro'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Tema del sistema. Cambiar a tema claro'));
    await tester.pumpAndSettle();

    expect(app().themeMode, ThemeMode.light);
    expect(find.byTooltip('Tema claro. Cambiar a tema oscuro'), findsOneWidget);

    await tester.tap(find.byTooltip('Tema claro. Cambiar a tema oscuro'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);

    await tester.tap(find.byTooltip('Tema oscuro. Cambiar a tema del sistema'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.system);
  });

  testWidgets('edita un movimiento y actualiza el saldo visible', (
    tester,
  ) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    final editButton = find.byTooltip('Editar movimiento').first;
    await tester.ensureVisible(editButton);
    await tester.pumpAndSettle();
    await tester.tap(editButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('edit-movement-title')),
      'Sueldo corregido',
    );
    await tester.enterText(
      find.byKey(const Key('edit-movement-amount')),
      '1300',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();

    expect(find.text('Sueldo corregido'), findsOneWidget);
    expect(find.text('S/ 1,374.60'), findsOneWidget);
  });

  testWidgets('muestra el guardado sin ocultar el resumen', (tester) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ingreso'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('new-movement-title')),
      'Ingreso de prueba',
    );
    await tester.enterText(
      find.byKey(const Key('new-movement-category')),
      'Trabajo',
    );
    await tester.enterText(find.byKey(const Key('new-movement-amount')), '100');
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(find.byKey(const Key('movement-saving-progress')), findsOneWidget);
    expect(find.text('Guardando…'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('movement-saving-progress')), findsNothing);
    expect(find.text('S/ 1,374.60'), findsOneWidget);
  });
}
