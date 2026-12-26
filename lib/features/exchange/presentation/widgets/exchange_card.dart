import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/exchange/exchange_bloc.dart';
import '../blocs/exchange/exchange_event.dart';
import '../blocs/exchange/exchange_state.dart';

class ExchangeCard extends StatelessWidget {
  const ExchangeCard({super.key});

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
                      Text(
                        '1 PEN = ${rate.rate.toStringAsFixed(4)} USD',
                        key: const Key('exchange-rate'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Actualización: ${rate.updatedAt.toLocal()}'),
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
