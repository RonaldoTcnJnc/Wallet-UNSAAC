import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/weather/weather_bloc.dart';
import '../blocs/weather/weather_event.dart';
import '../blocs/weather/weather_state.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  String _formatObservedAt(DateTime observedAt) {
    final localDate = observedAt.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');
    return '$day/$month/${localDate.year} · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WeatherBloc, WeatherState>(
      builder: (context, state) {
        final theme = Theme.of(context);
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
                      Icons.cloud_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Clima de Cusco',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                switch (state) {
                  WeatherInitial() => FilledButton.tonalIcon(
                    key: const Key('weather-consult-button'),
                    onPressed: () => context.read<WeatherBloc>().add(
                      const WeatherRequested(),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Consultar clima'),
                  ),
                  WeatherLoading() => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  WeatherReady(
                    :final weather,
                    :final isCached,
                    :final cachedAt,
                  ) =>
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isCached)
                          Container(
                            key: const Key('weather-stale-banner'),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Datos en caché · desactualizados'
                              '${cachedAt == null ? '' : ' · ${cachedAt.toLocal()}'}',
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                '${weather.temperatureC.toStringAsFixed(1)} °C',
                                key: const Key('weather-temperature'),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: 'Actualizar clima',
                              key: const Key('weather-refresh-button'),
                              onPressed: () => context.read<WeatherBloc>().add(
                                const WeatherRequested(),
                              ),
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(weather.condition),
                        const SizedBox(height: 8),
                        Text(
                          'Humedad: ${weather.relativeHumidityPercent.toStringAsFixed(0)}%',
                        ),
                        Text(
                          'Viento: ${weather.windSpeedKmh.toStringAsFixed(1)} km/h',
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Observado: ${_formatObservedAt(weather.observedAt)}',
                          key: const Key('weather-observed-at'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (isCached) ...[
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            key: const Key('weather-retry-button'),
                            onPressed: () => context.read<WeatherBloc>().add(
                              const WeatherRetryRequested(),
                            ),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ],
                    ),
                  WeatherFailure(:final failure) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        failure.message,
                        key: const Key('weather-error-message'),
                        style: TextStyle(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('weather-retry-button'),
                        onPressed: () => context.read<WeatherBloc>().add(
                          const WeatherRetryRequested(),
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
