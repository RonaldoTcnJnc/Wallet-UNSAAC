import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/exchange/exchange_bloc.dart';
import '../blocs/exchange/exchange_event.dart';
import '../blocs/exchange/exchange_state.dart';

class ExchangeCard extends StatelessWidget {
  const ExchangeCard({super.key});

  String _formatUpdatedAt(DateTime dateTime) {
    final localDate = dateTime.toLocal();
    final now = DateTime.now();
    final difference = now.difference(localDate);

    if (difference.inSeconds >= 0 && difference.inMinutes < 1) {
      return 'hace menos de un minuto';
    }
    if (difference.inMinutes >= 0 && difference.inHours < 1) {
      return 'hace ${difference.inMinutes} minutos';
    }
    if (difference.inHours >= 0 && difference.inHours < 24) {
      return 'hace ${difference.inHours} horas';
    }

    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');
    return 'el ${localDate.day}/${localDate.month}/${localDate.year} a las $hour:$minute';
  }

  String _formatExactUpdatedAt(DateTime dateTime) {
    final localDate = dateTime.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');
    return '${localDate.year}-$month-$day · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<ExchangeBloc, ExchangeState>(
      builder: (context, state) {
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.currency_exchange_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Tipo de cambio PEN → USD',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                switch (state) {
                  ExchangeInitial() => FilledButton.tonalIcon(
                    key: const Key('exchange-consult-button'),
                    onPressed: () => context.read<ExchangeBloc>().add(
                      const ExchangeRequested(),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Consultar tipo de cambio'),
                  ),
                  ExchangeLoading() => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  ExchangeReady(:final rate) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '1 PEN = ${rate.rate.toStringAsFixed(4)} USD',
                              key: const Key('exchange-rate'),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            tooltip: 'Actualizar tipo de cambio',
                            key: const Key('exchange-refresh-button'),
                            onPressed: () => context.read<ExchangeBloc>().add(
                              const ExchangeRequested(),
                            ),
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Actualización: ${_formatUpdatedAt(rate.updatedAt)}',
                        key: const Key('exchange-updated-at'),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Fuente: ExchangeRate-API · ${_formatExactUpdatedAt(rate.updatedAt)}',
                        key: const Key('exchange-source'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  ExchangeFailure(:final failure) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        failure.message,
                        key: const Key('exchange-error-message'),
                        style: TextStyle(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('exchange-retry-button'),
                        onPressed: () => context.read<ExchangeBloc>().add(
                          const ExchangeRetryRequested(),
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                },
              ],
            ),
          ),
        );
      },
    );
  }
}
