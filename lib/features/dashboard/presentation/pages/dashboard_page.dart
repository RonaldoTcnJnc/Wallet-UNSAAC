import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/dashboard_csv_exporter.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DashboardFilter _filter = const DashboardFilter();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MovementsBloc, MovementsState>(
      builder: (context, state) {
        if (state is MovementsInitial || state is MovementsLoading) {
          return const Scaffold(
            appBar: _DashboardAppBar(),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is MovementsFailure && state.summary == null) {
          return Scaffold(
            appBar: const _DashboardAppBar(),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.read<MovementsBloc>().add(
                      const MovementsStarted(),
                    ),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        final summary = switch (state) {
          MovementsReady(:final summary) => summary,
          MovementsFailure(:final summary) => summary,
          _ => null,
        };

        if (summary == null) {
          return const Scaffold(
            appBar: _DashboardAppBar(),
            body: Center(child: Text('No hay datos disponibles')),
          );
        }

        return FutureBuilder<DashboardData>(
          future: DashboardCalculator.buildAsync(summary, filter: _filter),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Scaffold(
                appBar: _DashboardAppBar(),
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final data = snapshot.data!;

            return Scaffold(
              appBar: const _DashboardAppBar(),
              body: RefreshIndicator(
                onRefresh: () async {
                  context.read<MovementsBloc>().add(const MovementsStarted());
                },
                child: ListView(
                  key: const Key('dashboard-scroll'),
                  padding: const EdgeInsets.all(16),
                  children: [
                    _FilterBar(
                      filter: _filter,
                      onTypeChanged: (type) => setState(() {
                        _filter = _filter.copyWith(type: type);
                      }),
                      onDateRangeChanged: (range) => setState(() {
                        _filter = _filter.copyWith(
                          startDate: range?.start,
                          endDate: range?.end,
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const Key('dashboard-copy-csv'),
                        onPressed: data.categories.isEmpty
                            ? null
                            : () async {
                                final csv = DashboardCsvExporter.export(data);
                                await Clipboard.setData(
                                  ClipboardData(text: csv),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Resumen CSV copiado al portapapeles',
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.copy_all_outlined),
                        label: const Text('Copiar resumen CSV'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Indicators(data: data),
                    const SizedBox(height: 16),
                    _CategoryChart(data: data),
                    const SizedBox(height: 16),
                    _MonthlyChart(data: data),
                    const SizedBox(height: 16),
                    _DailyBalanceChart(data: data),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _DashboardAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(title: const Text('Panel'));
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filter,
    required this.onTypeChanged,
    required this.onDateRangeChanged,
  });

  final DashboardFilter filter;
  final ValueChanged<DashboardTypeFilter> onTypeChanged;
  final ValueChanged<DateTimeRange?> onDateRangeChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<DashboardTypeFilter>(
              key: const Key('dashboard-type-filter'),
              segments: const [
                ButtonSegment(
                  value: DashboardTypeFilter.all,
                  label: Text('Todos'),
                ),
                ButtonSegment(
                  value: DashboardTypeFilter.income,
                  label: Text('Ingresos'),
                ),
                ButtonSegment(
                  value: DashboardTypeFilter.expense,
                  label: Text('Egresos'),
                ),
              ],
              selected: {filter.type},
              onSelectionChanged: (selection) {
                onTypeChanged(selection.first);
              },
            ),
            OutlinedButton.icon(
              key: const Key('dashboard-date-filter'),
              onPressed: () async {
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  initialDateRange: filter.startDate == null
                      ? null
                      : DateTimeRange(
                          start: filter.startDate!,
                          end: filter.endDate ?? filter.startDate!,
                        ),
                );
                onDateRangeChanged(range);
              },
              icon: const Icon(Icons.date_range),
              label: Text(
                filter.startDate == null
                    ? 'Rango de fechas'
                    : '${filter.startDate!.day}/${filter.startDate!.month} - ${filter.endDate?.day}/${filter.endDate?.month}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Indicators extends StatelessWidget {
  const _Indicators({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _IndicatorCard(
          key: const Key('dashboard-income'),
          title: 'Ingresos',
          value: MoneyFormat.soles(data.income),
          color: Colors.green.shade700,
        ),
        _IndicatorCard(
          key: const Key('dashboard-expense'),
          title: 'Egresos',
          value: MoneyFormat.soles(data.expense),
          color: Colors.red.shade700,
        ),
        _IndicatorCard(
          key: const Key('dashboard-balance'),
          title: 'Saldo',
          value: MoneyFormat.soles(data.balance),
          color: colorScheme.primary,
        ),
        _IndicatorCard(
          key: const Key('dashboard-movement-count'),
          title: 'Movimientos',
          value: data.movementCount.toString(),
          color: colorScheme.secondary,
        ),
        _ExpenseComparisonCard(comparison: data.expenseComparison),
      ],
    );
  }
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Text(
                value,
                key: Key('value-$title'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    if (data.categories.isEmpty) {
      return const _EmptyChartCard(
        title: 'Por categoría',
        message: 'No hay categorías para mostrar',
      );
    }

    final colors = [
      Theme.of(context).colorScheme.primary,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.tertiary,
      Theme.of(context).colorScheme.primaryContainer,
      Theme.of(context).colorScheme.secondaryContainer,
    ];

    final grandTotal = data.categories.fold<double>(
      0,
      (total, category) => total + category.total,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Por categoría',
              key: const Key('dashboard-category-chart'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 42,
                  sections: data.categories.asMap().entries.map((entry) {
                    final index = entry.key;
                    final category = entry.value;
                    final percentage = grandTotal == 0
                        ? 0.0
                        : category.total / grandTotal * 100;
                    return PieChartSectionData(
                      value: category.total,
                      color: colors[index % colors.length],
                      radius: 62,
                      title: percentage >= 8
                          ? '${percentage.toStringAsFixed(0)}%'
                          : '',
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: data.categories.asMap().entries.map((entry) {
                final index = entry.key;
                final category = entry.value;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      color: colors[index % colors.length],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${category.category}: ${MoneyFormat.soles(category.total)}',
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    if (data.months.isEmpty) {
      return const _EmptyChartCard(
        title: 'Ingresos y egresos por mes',
        message: 'No hay movimientos mensuales para mostrar',
      );
    }

    final maxValue = data.months.fold<double>(0, (maximum, month) {
      final monthMaximum = month.income > month.expense
          ? month.income
          : month.expense;
      return monthMaximum > maximum ? monthMaximum : maximum;
    });
    final maxY = maxValue == 0 ? 100.0 : maxValue * 1.25;

    final groups = data.months.asMap().entries.map((entry) {
      final index = entry.key;
      final month = entry.value;
      return BarChartGroupData(
        x: index,
        barsSpace: 4,
        barRods: [
          BarChartRodData(
            toY: month.income,
            width: 12,
            borderRadius: BorderRadius.circular(3),
            color: Colors.green.shade700,
          ),
          BarChartRodData(
            toY: month.expense,
            width: 12,
            borderRadius: BorderRadius.circular(3),
            color: Colors.red.shade700,
          ),
        ],
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ingresos y egresos por mes',
              key: const Key('dashboard-monthly-chart'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Legend(color: Colors.green.shade700, label: 'Ingresos'),
                const SizedBox(width: 12),
                _Legend(color: Colors.red.shade700, label: 'Egresos'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 240,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  gridData: const FlGridData(drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  barGroups: groups,
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= data.months.length) {
                            return const SizedBox.shrink();
                          }
                          final month = data.months[index];
                          const names = [
                            '',
                            'Ene',
                            'Feb',
                            'Mar',
                            'Abr',
                            'May',
                            'Jun',
                            'Jul',
                            'Ago',
                            'Sep',
                            'Oct',
                            'Nov',
                            'Dic',
                          ];
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(names[month.month]),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class _EmptyChartCard extends StatelessWidget {
  const _EmptyChartCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(message),
          ],
        ),
      ),
    );
  }
}

class _DailyBalanceChart extends StatelessWidget {
  const _DailyBalanceChart({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    if (data.dailyBalances.isEmpty) {
      return const _EmptyChartCard(
        title: 'Saldo acumulado',
        message: 'No hay movimientos para calcular el saldo diario',
      );
    }

    final spots = data.dailyBalances.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.balance);
    }).toList();

    final balances = data.dailyBalances.map((point) => point.balance).toList();
    var minY = balances.reduce((a, b) => a < b ? a : b);
    var maxY = balances.reduce((a, b) => a > b ? a : b);
    if (minY == maxY) {
      minY -= 1;
      maxY += 1;
    } else {
      final margin = (maxY - minY) * 0.15;
      minY -= margin;
      maxY += margin;
    }

    return Card(
      key: const Key('dashboard-daily-balance-chart'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saldo acumulado',
              key: const Key('dashboard-daily-balance-title'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 240,
              child: LineChart(
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  gridData: const FlGridData(drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: false,
                      barWidth: 3,
                      color: Theme.of(context).colorScheme.primary,
                      dotData: FlDotData(show: data.dailyBalances.length < 20),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          final rounded = value.round();
                          if ((value - rounded).abs() > 0.01) {
                            return const SizedBox.shrink();
                          }
                          final index = rounded;
                          if (index < 0 || index >= data.dailyBalances.length) {
                            return const SizedBox.shrink();
                          }
                          final date = data.dailyBalances[index].date;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('${date.day}/${date.month}'),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseComparisonCard extends StatelessWidget {
  const _ExpenseComparisonCard({required this.comparison});

  final ExpenseMonthComparison comparison;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = switch (comparison.direction) {
      ExpenseComparisonDirection.increase => (
        Icons.trending_up,
        '${comparison.percentageChange?.toStringAsFixed(1) ?? '0'} %',
        Colors.red.shade700,
      ),
      ExpenseComparisonDirection.decrease => (
        Icons.trending_down,
        '${comparison.percentageChange?.toStringAsFixed(1) ?? '0'} %',
        Colors.green.shade700,
      ),
      ExpenseComparisonDirection.unchanged => (
        Icons.trending_flat,
        '${comparison.percentageChange?.toStringAsFixed(1) ?? '0'} %',
        Theme.of(context).colorScheme.primary,
      ),
      ExpenseComparisonDirection.newExpense => (
        Icons.new_releases_outlined,
        'Nuevo gasto',
        Colors.orange.shade700,
      ),
      ExpenseComparisonDirection.unavailable => (
        Icons.remove,
        'Sin comparación',
        Theme.of(context).colorScheme.outline,
      ),
    };

    return Card(
      key: const Key('dashboard-expense-comparison'),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          foregroundColor: color,
          child: Icon(icon),
        ),
        title: const Text('Egresos frente al mes anterior'),
        subtitle: Text(
          'Mes actual: ${MoneyFormat.soles(comparison.currentExpense)} · Mes anterior: ${MoneyFormat.soles(comparison.previousExpense)}',
        ),
        trailing: Text(
          label,
          key: const Key('dashboard-expense-comparison-value'),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class DailyBalanceChartEvidence extends StatelessWidget {
  const DailyBalanceChartEvidence({super.key, required this.data});
  final DashboardData data;
  @override
  Widget build(BuildContext context) => _DailyBalanceChart(data: data);
}
