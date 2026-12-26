import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

void main() {
  group('DashboardCalculator', () {
    test('calcula ingresos, egresos, saldo y conteo', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Sueldo',
            'Trabajo',
            1000,
            MovementType.income,
            DateTime(2026, 1, 5),
          ),
          _movement(
            '2',
            'Bono',
            'Trabajo',
            500,
            MovementType.income,
            DateTime(2026, 1, 12),
          ),
          _movement(
            '3',
            'Almuerzo',
            'Alimentación',
            200,
            MovementType.expense,
            DateTime(2026, 1, 15),
          ),
          _movement(
            '4',
            'Bus',
            'Transporte',
            50,
            MovementType.expense,
            DateTime(2026, 1, 20),
          ),
        ],
      );

      final result = DashboardCalculator.build(summary);

      expect(result.income, 1500);
      expect(result.expense, 250);
      expect(result.balance, 1250);
      expect(result.movementCount, 4);
    });

    test('ordena categorías de mayor a menor y conserva conteo', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Sueldo',
            'Trabajo',
            1000,
            MovementType.income,
            DateTime(2026, 1, 5),
          ),
          _movement(
            '2',
            'Almuerzo',
            'Alimentación',
            200,
            MovementType.expense,
            DateTime(2026, 1, 6),
          ),
          _movement(
            '3',
            'Cena',
            'Alimentación',
            300,
            MovementType.expense,
            DateTime(2026, 1, 7),
          ),
        ],
      );

      final result = DashboardCalculator.build(summary);

      expect(result.categories.first.category, 'Trabajo');
      expect(result.categories.first.total, 1000);
      expect(result.categories.first.count, 1);
      expect(result.categories.last.category, 'Alimentación');
      expect(result.categories.last.total, 500);
      expect(result.categories.last.count, 2);
    });

    test('agrupa meses cronológicamente', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Enero',
            'Trabajo',
            100,
            MovementType.income,
            DateTime(2026, 1, 5),
          ),
          _movement(
            '2',
            'Diciembre',
            'Trabajo',
            80,
            MovementType.income,
            DateTime(2025, 12, 5),
          ),
          _movement(
            '3',
            'Febrero',
            'Comida',
            20,
            MovementType.expense,
            DateTime(2026, 2, 5),
          ),
        ],
      );

      final result = DashboardCalculator.build(summary);

      expect(result.months.map((month) => '${month.year}-${month.month}'), [
        '2025-12',
        '2026-1',
        '2026-2',
      ]);
    });

    test('filtra por tipo de movimiento', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Sueldo',
            'Trabajo',
            1000,
            MovementType.income,
            DateTime(2026, 1, 5),
          ),
          _movement(
            '2',
            'Bus',
            'Transporte',
            50,
            MovementType.expense,
            DateTime(2026, 1, 6),
          ),
        ],
      );

      final income = DashboardCalculator.build(
        summary,
        filter: const DashboardFilter(type: DashboardTypeFilter.income),
      );
      final expense = DashboardCalculator.build(
        summary,
        filter: const DashboardFilter(type: DashboardTypeFilter.expense),
      );

      expect(income.income, 1000);
      expect(income.expense, 0);
      expect(income.movementCount, 1);
      expect(expense.income, 0);
      expect(expense.expense, 50);
      expect(expense.movementCount, 1);
    });

    test('filtra por rango de fechas inclusivo', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Inicio',
            'Trabajo',
            100,
            MovementType.income,
            DateTime(2026, 1, 10),
          ),
          _movement(
            '2',
            'Medio',
            'Trabajo',
            200,
            MovementType.income,
            DateTime(2026, 1, 15, 12),
          ),
          _movement(
            '3',
            'Final',
            'Trabajo',
            300,
            MovementType.income,
            DateTime(2026, 1, 20),
          ),
          _movement(
            '4',
            'Fuera',
            'Trabajo',
            400,
            MovementType.income,
            DateTime(2026, 1, 21),
          ),
        ],
      );

      final result = DashboardCalculator.build(
        summary,
        filter: DashboardFilter(
          startDate: DateTime(2026, 1, 10),
          endDate: DateTime(2026, 1, 20),
        ),
      );

      expect(result.income, 600);
      expect(result.movementCount, 3);
    });

    test('combina filtro de tipo y rango', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Sueldo',
            'Trabajo',
            1000,
            MovementType.income,
            DateTime(2026, 1, 10),
          ),
          _movement(
            '2',
            'Bus',
            'Transporte',
            50,
            MovementType.expense,
            DateTime(2026, 1, 12),
          ),
          _movement(
            '3',
            'Cena',
            'Alimentación',
            80,
            MovementType.expense,
            DateTime(2026, 1, 25),
          ),
        ],
      );

      final result = DashboardCalculator.build(
        summary,
        filter: DashboardFilter(
          type: DashboardTypeFilter.expense,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 1, 31),
        ),
      );

      expect(result.expense, 130);
      expect(result.movementCount, 2);
    });

    test('devuelve un resumen vacío sin movimientos', () {
      final result = DashboardCalculator.build(
        const WalletSummary(movements: []),
        filter: DashboardFilter(
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 1, 31),
        ),
      );

      expect(result.income, 0);
      expect(result.expense, 0);
      expect(result.balance, 0);
      expect(result.movementCount, 0);
      expect(result.categories, isEmpty);
      expect(result.months, isEmpty);
    });

    test('maneja categoría vacía y un movimiento único', () {
      final result = DashboardCalculator.build(
        WalletSummary(
          movements: [
            _movement(
              '1',
              'Ajuste',
              '  ',
              75,
              MovementType.expense,
              DateTime(2026, 3, 8),
            ),
          ],
        ),
      );

      expect(result.expense, 75);
      expect(result.balance, -75);
      expect(result.movementCount, 1);
      expect(result.categories.single.category, 'Sin categoría');
      expect(result.categories.single.count, 1);
    });

    test('Reto 1: devuelve serie diaria vacía sin movimientos', () {
      final result = DashboardCalculator.buildDailyBalance(
        const WalletSummary(movements: []),
      );

      expect(result, isEmpty);
    });

    test('Reto 1: acumula ingresos y egresos por día', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Ingreso',
            'Trabajo',
            100,
            MovementType.income,
            DateTime(2026, 1, 1, 10),
          ),
          _movement(
            '2',
            'Gasto',
            'Comida',
            30,
            MovementType.expense,
            DateTime(2026, 1, 2, 14),
          ),
          _movement(
            '3',
            'Ingreso',
            'Beca',
            50,
            MovementType.income,
            DateTime(2026, 1, 3, 9),
          ),
        ],
      );

      final result = DashboardCalculator.buildDailyBalance(summary);

      expect(result.map((point) => point.balance).toList(), [100, 70, 120]);
      expect(result.map((point) => point.date.day).toList(), [1, 2, 3]);
    });

    test('Reto 1: agrupa movimientos del mismo día', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Ingreso',
            'Trabajo',
            100,
            MovementType.income,
            DateTime(2026, 1, 5, 8),
          ),
          _movement(
            '2',
            'Gasto',
            'Comida',
            25,
            MovementType.expense,
            DateTime(2026, 1, 5, 18),
          ),
        ],
      );

      final result = DashboardCalculator.buildDailyBalance(summary);

      expect(result, hasLength(1));
      expect(result.single.date, DateTime(2026, 1, 5));
      expect(result.single.balance, 75);
    });

    test('Reto 1: aplica filtro de rango a la serie diaria', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            'Fuera',
            'Trabajo',
            100,
            MovementType.income,
            DateTime(2026, 1, 1),
          ),
          _movement(
            '2',
            'Dentro',
            'Trabajo',
            200,
            MovementType.income,
            DateTime(2026, 1, 10),
          ),
          _movement(
            '3',
            'Fuera',
            'Comida',
            40,
            MovementType.expense,
            DateTime(2026, 1, 31),
          ),
        ],
      );

      final result = DashboardCalculator.buildDailyBalance(
        summary,
        filter: DashboardFilter(
          startDate: DateTime(2026, 1, 10),
          endDate: DateTime(2026, 1, 10),
        ),
      );

      expect(result, hasLength(1));
      expect(result.single.balance, 200);
    });

    test('Reto 2: compara aumento de egresos mes a mes', () {
      final months = [
        const MonthlyTotal(year: 2025, month: 12, income: 0, expense: 100),
        const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 125),
      ];

      final result = DashboardCalculator.calculateExpenseMonthComparison(
        months,
      );

      expect(result.percentageChange, 25);
      expect(result.direction, ExpenseComparisonDirection.increase);
    });

    test('Reto 2: compara reducción de egresos', () {
      final months = [
        const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 200),
        const MonthlyTotal(year: 2026, month: 2, income: 0, expense: 150),
      ];

      final result = DashboardCalculator.calculateExpenseMonthComparison(
        months,
      );

      expect(result.percentageChange, -25);
      expect(result.direction, ExpenseComparisonDirection.decrease);
    });

    test('Reto 2: sin cambio devuelve cero porcentual', () {
      final months = [
        const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 80),
        const MonthlyTotal(year: 2026, month: 2, income: 0, expense: 80),
      ];

      final result = DashboardCalculator.calculateExpenseMonthComparison(
        months,
      );

      expect(result.percentageChange, 0);
      expect(result.direction, ExpenseComparisonDirection.unchanged);
    });

    test('Reto 2: actual cero con base positiva devuelve -100 %', () {
      final months = [
        const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 200),
        const MonthlyTotal(year: 2026, month: 2, income: 0, expense: 0),
      ];

      final result = DashboardCalculator.calculateExpenseMonthComparison(
        months,
      );

      expect(result.percentageChange, -100);
      expect(result.direction, ExpenseComparisonDirection.decrease);
    });

    test(
      'Reto 2: mes anterior cero y actual positivo evita división por cero',
      () {
        final months = [
          const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 0),
          const MonthlyTotal(year: 2026, month: 2, income: 0, expense: 75),
        ];

        final result = DashboardCalculator.calculateExpenseMonthComparison(
          months,
        );

        expect(result.percentageChange, isNull);
        expect(result.direction, ExpenseComparisonDirection.newExpense);
      },
    );

    test('Reto 2: ambos meses cero devuelve sin cambios', () {
      final months = [
        const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 0),
        const MonthlyTotal(year: 2026, month: 2, income: 0, expense: 0),
      ];

      final result = DashboardCalculator.calculateExpenseMonthComparison(
        months,
      );

      expect(result.percentageChange, 0);
      expect(result.direction, ExpenseComparisonDirection.unchanged);
    });

    test('Reto 2: enero compara diciembre del año anterior', () {
      final months = [
        const MonthlyTotal(year: 2025, month: 12, income: 0, expense: 100),
        const MonthlyTotal(year: 2026, month: 1, income: 0, expense: 150),
      ];

      final result = DashboardCalculator.calculateExpenseMonthComparison(
        months,
      );

      expect(result.currentExpense, 150);
      expect(result.previousExpense, 100);
      expect(result.percentageChange, 50);
    });
  });
}

Movement _movement(
  String id,
  String title,
  String category,
  double amount,
  MovementType type,
  DateTime date,
) => Movement(
  id: id,
  title: title,
  category: category,
  amount: amount,
  type: type,
  date: date,
);
