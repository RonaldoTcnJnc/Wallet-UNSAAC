import 'package:flutter/foundation.dart';
import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

enum DashboardTypeFilter { all, income, expense }

class DashboardFilter extends Equatable {
  const DashboardFilter({
    this.type = DashboardTypeFilter.all,
    this.startDate,
    this.endDate,
  });

  final DashboardTypeFilter type;
  final DateTime? startDate;
  final DateTime? endDate;

  DashboardFilter copyWith({
    DashboardTypeFilter? type,
    DateTime? startDate,
    DateTime? endDate,
  }) => DashboardFilter(
    type: type ?? this.type,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
  );

  @override
  List<Object?> get props => [type, startDate, endDate];
}

class CategoryTotal extends Equatable {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });

  final String category;
  final double total;
  final int count;

  @override
  List<Object?> get props => [category, total, count];
}

class MonthlyTotal extends Equatable {
  const MonthlyTotal({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
  });

  final int year;
  final int month;
  final double income;
  final double expense;

  @override
  List<Object?> get props => [year, month, income, expense];
}

class DailyBalance extends Equatable {
  const DailyBalance({required this.date, required this.balance});

  final DateTime date;
  final double balance;

  @override
  List<Object?> get props => [date, balance];
}

class DashboardData extends Equatable {
  const DashboardData({
    required this.income,
    required this.expense,
    required this.balance,
    required this.movementCount,
    required this.categories,
    required this.months,
    required this.dailyBalances,
    required this.expenseComparison,
  });

  const DashboardData.empty()
    : income = 0,
      expense = 0,
      balance = 0,
      movementCount = 0,
      categories = const [],
      months = const [],
      dailyBalances = const [],
      expenseComparison = const ExpenseMonthComparison.unavailable();

  final double income;
  final double expense;
  final double balance;
  final int movementCount;
  final List<CategoryTotal> categories;
  final List<MonthlyTotal> months;
  final List<DailyBalance> dailyBalances;
  final ExpenseMonthComparison expenseComparison;

  @override
  List<Object?> get props => [
    income,
    expense,
    balance,
    movementCount,
    categories,
    months,
    dailyBalances,
    expenseComparison,
  ];
}

abstract final class DashboardCalculator {
  static List<Movement> _filteredMovements(
    WalletSummary summary,
    DashboardFilter filter,
  ) => summary.movements.where((movement) {
    final matchesType = switch (filter.type) {
      DashboardTypeFilter.all => true,
      DashboardTypeFilter.income => movement.type == MovementType.income,
      DashboardTypeFilter.expense => movement.type == MovementType.expense,
    };

    if (!matchesType) return false;

    if (filter.startDate != null) {
      final start = DateTime(
        filter.startDate!.year,
        filter.startDate!.month,
        filter.startDate!.day,
      );
      if (movement.date.isBefore(start)) return false;
    }

    if (filter.endDate != null) {
      final end = DateTime(
        filter.endDate!.year,
        filter.endDate!.month,
        filter.endDate!.day,
        23,
        59,
        59,
        999,
      );
      if (movement.date.isAfter(end)) return false;
    }

    return true;
  }).toList();

  static List<DailyBalance> buildDailyBalance(
    WalletSummary summary, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    final movements = _filteredMovements(summary, filter)
      ..sort((a, b) => a.date.compareTo(b.date));
    if (movements.isEmpty) return const [];

    final totalsByDay = <DateTime, double>{};
    for (final movement in movements) {
      final day = DateTime(
        movement.date.year,
        movement.date.month,
        movement.date.day,
      );
      totalsByDay.update(
        day,
        (balance) => balance + movement.signedAmount,
        ifAbsent: () => movement.signedAmount,
      );
    }

    var accumulated = 0.0;
    final balances = <DailyBalance>[];
    final days = totalsByDay.keys.toList()..sort((a, b) => a.compareTo(b));

    for (final day in days) {
      accumulated += totalsByDay[day] ?? 0;
      balances.add(DailyBalance(date: day, balance: accumulated));
    }

    return List.unmodifiable(balances);
  }

  static Future<DashboardData> buildAsync(
    WalletSummary summary, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    if (summary.movements.length <= 1000) {
      return Future<DashboardData>.value(build(summary, filter: filter));
    }
    return compute((params) => _buildSync(params.summary, params.filter), (
      summary: summary,
      filter: filter,
    ));
  }

  static DashboardData build(
    WalletSummary summary, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    return _buildSync(summary, filter);
  }

  static DashboardData _buildSync(
    WalletSummary summary,
    DashboardFilter filter,
  ) {
    final movements = _filteredMovements(summary, filter);

    if (movements.isEmpty) return const DashboardData.empty();

    var income = 0.0;
    var expense = 0.0;
    final categoryTotals = <String, CategoryAccumulator>{};
    final monthlyTotals = <String, MonthlyAccumulator>{};

    for (final movement in movements) {
      if (movement.type == MovementType.income) {
        income += movement.amount;
      } else {
        expense += movement.amount;
      }

      final categoryName = movement.category.trim().isEmpty
          ? 'Sin categoría'
          : movement.category.trim();
      final category = categoryTotals.putIfAbsent(
        categoryName,
        () => CategoryAccumulator(categoryName),
      );
      category.total += movement.amount;
      category.count++;

      final monthKey = '${movement.date.year}-${movement.date.month}';
      final month = monthlyTotals.putIfAbsent(
        monthKey,
        () => MonthlyAccumulator(movement.date.year, movement.date.month),
      );
      if (movement.type == MovementType.income) {
        month.income += movement.amount;
      } else {
        month.expense += movement.amount;
      }
    }

    final categories =
        categoryTotals.values
            .map(
              (category) => CategoryTotal(
                category: category.category,
                total: category.total,
                count: category.count,
              ),
            )
            .toList()
          ..sort((a, b) {
            final byTotal = b.total.compareTo(a.total);
            return byTotal != 0
                ? byTotal
                : a.category.toLowerCase().compareTo(b.category.toLowerCase());
          });

    final months =
        monthlyTotals.values
            .map(
              (month) => MonthlyTotal(
                year: month.year,
                month: month.month,
                income: month.income,
                expense: month.expense,
              ),
            )
            .toList()
          ..sort((a, b) {
            final byYear = a.year.compareTo(b.year);
            return byYear != 0 ? byYear : a.month.compareTo(b.month);
          });

    return DashboardData(
      income: income,
      expense: expense,
      balance: income - expense,
      movementCount: movements.length,
      categories: List.unmodifiable(categories),
      months: List.unmodifiable(months),
      dailyBalances: buildDailyBalance(summary, filter: filter),
      expenseComparison: calculateExpenseMonthComparison(
        List.unmodifiable(months),
      ),
    );
  }

  static ExpenseMonthComparison calculateExpenseMonthComparison(
    List<MonthlyTotal> months, {
    int? currentYear,
    int? currentMonth,
  }) {
    if (months.isEmpty) return const ExpenseMonthComparison.unavailable();

    final currentMatches = (currentYear != null && currentMonth != null)
        ? months
              .where(
                (month) =>
                    month.year == currentYear && month.month == currentMonth,
              )
              .toList()
        : months;
    final current = currentMatches.isEmpty ? null : currentMatches.last;
    if (current == null) return const ExpenseMonthComparison.unavailable();

    final previousDate = current.month == 1
        ? (year: current.year - 1, month: 12)
        : (year: current.year, month: current.month - 1);
    final previousMatches = months
        .where(
          (month) =>
              month.year == previousDate.year &&
              month.month == previousDate.month,
        )
        .toList();
    final previous = previousMatches.isEmpty ? null : previousMatches.first;

    if (previous == null) {
      return const ExpenseMonthComparison.unavailable();
    }

    if (previous.expense == 0) {
      if (current.expense == 0) {
        return ExpenseMonthComparison(
          currentExpense: current.expense,
          previousExpense: previous.expense,
          percentageChange: 0,
          direction: ExpenseComparisonDirection.unchanged,
        );
      }
      return ExpenseMonthComparison(
        currentExpense: current.expense,
        previousExpense: previous.expense,
        percentageChange: null,
        direction: ExpenseComparisonDirection.newExpense,
      );
    }

    final percentage =
        ((current.expense - previous.expense) / previous.expense) * 100;
    final direction = percentage > 0
        ? ExpenseComparisonDirection.increase
        : percentage < 0
        ? ExpenseComparisonDirection.decrease
        : ExpenseComparisonDirection.unchanged;

    return ExpenseMonthComparison(
      currentExpense: current.expense,
      previousExpense: previous.expense,
      percentageChange: percentage,
      direction: direction,
    );
  }
}

class CategoryAccumulator {
  CategoryAccumulator(this.category);

  final String category;
  double total = 0;
  int count = 0;
}

class MonthlyAccumulator {
  MonthlyAccumulator(this.year, this.month);

  final int year;
  final int month;
  double income = 0;
  double expense = 0;
}

enum ExpenseComparisonDirection {
  increase,
  decrease,
  unchanged,
  newExpense,
  unavailable,
}

class ExpenseMonthComparison extends Equatable {
  const ExpenseMonthComparison({
    required this.currentExpense,
    required this.previousExpense,
    required this.direction,
    this.percentageChange,
  });

  const ExpenseMonthComparison.unavailable()
    : currentExpense = 0,
      previousExpense = 0,
      percentageChange = null,
      direction = ExpenseComparisonDirection.unavailable;

  final double currentExpense;
  final double previousExpense;
  final double? percentageChange;
  final ExpenseComparisonDirection direction;

  @override
  List<Object?> get props => [
    currentExpense,
    previousExpense,
    percentageChange,
    direction,
  ];
}
