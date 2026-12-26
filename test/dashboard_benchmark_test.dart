import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

void main() {
  group('Reto 2: Benchmark de DashboardCalculator', () {
    List<Movement> generateMovements(int count) {
      return List.generate(
        count,
        (i) => Movement(
          id: 'tx-$i',
          title: 'Movimiento $i',
          category: i % 2 == 0 ? 'Transporte' : 'Alimentación',
          amount: (i + 1) * 1.5,
          type: i % 3 == 0 ? MovementType.income : MovementType.expense,
          date: DateTime(2026, 1, 1).add(Duration(hours: i)),
        ),
      );
    }

    void runBenchmark(int count) {
      final movements = generateMovements(count);
      final summary = WalletSummary(movements: movements);
      final stopwatch = Stopwatch()..start();

      // Ejecutar 10 veces para promedio
      for (int i = 0; i < 10; i++) {
        DashboardCalculator.build(summary);
      }

      stopwatch.stop();
      final averageMs = stopwatch.elapsedMilliseconds / 10;
      debugPrint(
        'Benchmark ($count movimientos): ${averageMs.toStringAsFixed(2)} ms (promedio de 10 ejecuciones)',
      );
    }

    test('Benchmark con 1,000 movimientos', () {
      runBenchmark(1000);
    });

    test('Benchmark con 10,000 movimientos', () {
      runBenchmark(10000);
    });

    test('Verificación de buildAsync (compute)', () async {
      final movements = generateMovements(100);
      final summary = WalletSummary(movements: movements);

      final result = await DashboardCalculator.buildAsync(summary);
      expect(result.movementCount, 100);
    });
  });
}
