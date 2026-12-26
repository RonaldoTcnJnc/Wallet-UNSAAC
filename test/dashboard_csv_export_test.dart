import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/dashboard_csv_exporter.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

void main() {
  group('DashboardCsvExporter', () {
    test('genera encabezado y una categoría simple', () {
      const data = DashboardData(
        income: 0,
        expense: 123.45,
        balance: -123.45,
        movementCount: 1,
        categories: [
          CategoryTotal(category: 'Alimentación', total: 123.45, count: 1),
        ],
        months: [],
        dailyBalances: [],
        expenseComparison: ExpenseMonthComparison.unavailable(),
      );

      expect(
        DashboardCsvExporter.export(data),
        'Categoria,Total\nAlimentación,123.45\n',
      );
    });

    test('escapa comas y comillas', () {
      const data = DashboardData(
        income: 0,
        expense: 203.45,
        balance: -203.45,
        movementCount: 2,
        categories: [
          CategoryTotal(category: 'Comida, hogar', total: 123.45, count: 1),
          CategoryTotal(category: 'Transporte "bus"', total: 80, count: 1),
        ],
        months: [],
        dailyBalances: [],
        expenseComparison: ExpenseMonthComparison.unavailable(),
      );

      final csv = DashboardCsvExporter.export(data);

      expect(csv, contains('"Comida, hogar",123.45'));
      expect(csv, contains('"Transporte ""bus""",80.00'));
    });

    test('escapa saltos de línea', () {
      const data = DashboardData(
        income: 0,
        expense: 10,
        balance: -10,
        movementCount: 1,
        categories: [
          CategoryTotal(category: 'Nota\nLarga', total: 10, count: 1),
        ],
        months: [],
        dailyBalances: [],
        expenseComparison: ExpenseMonthComparison.unavailable(),
      );

      expect(
        DashboardCsvExporter.export(data),
        'Categoria,Total\n"Nota\nLarga",10.00\n',
      );
    });

    test('lista vacía exporta solo el encabezado', () {
      const data = DashboardData.empty();

      expect(DashboardCsvExporter.export(data), 'Categoria,Total\n');
    });

    test('total cero usa dos decimales', () {
      const data = DashboardData(
        income: 0,
        expense: 0,
        balance: 0,
        movementCount: 1,
        categories: [
          CategoryTotal(category: 'Sin movimiento', total: 0, count: 0),
        ],
        months: [],
        dailyBalances: [],
        expenseComparison: ExpenseMonthComparison.unavailable(),
      );

      expect(
        DashboardCsvExporter.export(data),
        'Categoria,Total\nSin movimiento,0.00\n',
      );
    });
  });
}
