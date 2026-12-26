import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

void main() {
  group('Casos Límite de la Sesión 9', () {
    group('Dashboard (Límites)', () {
      test('DashboardCalculator.build con saldo negativo', () {
        final summary = WalletSummary(
          movements: [
            _movement('1', 'Ingreso', 'Cat', 100, MovementType.income),
            _movement('2', 'Egreso mayor', 'Cat', 500, MovementType.expense),
          ],
        );

        final result = DashboardCalculator.build(summary);

        expect(result.balance, -400);
        expect(result.income, 100);
        expect(result.expense, 500);
      });

      test('DashboardCalculator.build con filtro sin coincidencias', () {
        final summary = WalletSummary(
          movements: [
            _movement('1', 'Ingreso', 'Cat', 100, MovementType.income),
          ],
        );

        // Filtro por egresos cuando solo hay ingresos
        final result = DashboardCalculator.build(
          summary,
          filter: const DashboardFilter(type: DashboardTypeFilter.expense),
        );

        expect(result.movementCount, 0);
        expect(result.income, 0);
        expect(result.expense, 0);
        expect(result.categories, isEmpty);
      });

      test('DashboardCalculator.build con resumen vacío', () {
        const summary = WalletSummary(movements: []);
        final result = DashboardCalculator.build(summary);

        expect(result, const DashboardData.empty());
        expect(result.movementCount, 0);
      });
    });

    group('Weather (Mensajes de Error)', () {
      test('cada motivo de falla de clima tiene su mensaje', () {
        const reasons = WeatherFailureReason.values;
        for (final reason in reasons) {
          final details = WeatherFailureDetails(reason, 'Mensaje para $reason');
          expect(details.message, isNotEmpty);
          expect(details.reason, reason);
        }
      });

      test('el motivo de red conserva su mensaje específico', () {
        const details = WeatherFailureDetails(
          WeatherFailureReason.network,
          'Sin conexión',
        );
        expect(details.message, 'Sin conexión');
        expect(details.reason, WeatherFailureReason.network);
      });
    });
  });
}

Movement _movement(
  String id,
  String title,
  String category,
  double amount,
  MovementType type,
) {
  return Movement(
    id: id,
    title: title,
    category: category,
    amount: amount,
    type: type,
    date: DateTime.now(),
  );
}
