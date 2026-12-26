import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wallet_unsaac/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Prueba de Integración: Flujo Crítico D5', () {
    testWidgets('Flujo: Login -> Billetera -> Panel -> Perfil', (tester) async {
      // 1. Iniciar la aplicación
      app.main();
      await tester.pumpAndSettle();

      // 2. Iniciar sesión (Cuenta demo)
      // Buscamos el campo de email por su tipo o label
      final emailField = find.byType(TextFormField).first;
      final passwordField = find.byType(TextFormField).last;
      final loginButton = find.byType(FilledButton);

      await tester.enterText(emailField, 'demo@unsaac.edu.pe');
      await tester.enterText(passwordField, 'password123');
      await tester.tap(loginButton);

      // Esperar a que la navegación ocurra (Splash -> Home)
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // 3. Verificar que estamos en la Billetera
      expect(find.text('Billetera'), findsWidgets);
      expect(find.byIcon(Icons.account_balance_wallet), findsOneWidget);

      // 4. Navegar al Panel
      final panelTab = find.byIcon(Icons.dashboard_outlined);
      await tester.tap(panelTab);
      await tester.pumpAndSettle();

      // Verificar que estamos en el Panel
      expect(find.text('Ingresos'), findsWidgets);
      expect(find.byType(Card), findsAtLeast(2)); // Tarjetas de indicadores

      // 5. Navegar al Perfil
      final profileTab = find.byIcon(Icons.person_outline);
      await tester.tap(profileTab);
      await tester.pumpAndSettle();

      // Verificar que estamos en el Perfil
      expect(find.text('Perfil'), findsWidgets);
      expect(find.text('demo@unsaac.edu.pe'), findsOneWidget);

      // 6. Cerrar sesión
      final logoutButton = find.byIcon(Icons.logout);
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();

      // Verificar que volvimos al Login
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });
  });
}
