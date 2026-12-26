import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

abstract final class DashboardCsvExporter {
  static String export(DashboardData data) {
    final buffer = StringBuffer('Categoria,Total\n');

    for (final category in data.categories) {
      buffer.write(_escape(category.category));
      buffer.write(',');
      buffer.write(category.total.toStringAsFixed(2));
      buffer.write('\n');
    }

    return buffer.toString();
  }

  static String _escape(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}
