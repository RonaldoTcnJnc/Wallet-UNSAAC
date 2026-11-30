import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';

class MovementDetailPage extends StatelessWidget {
  const MovementDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Detalle del movimiento'),
      ),
      body: BlocBuilder<MovementsBloc, MovementsState>(
        builder: (context, state) {
          final movements = switch (state) {
            MovementsReady(:final summary) => summary.movements,
            MovementsFailure(:final summary) => summary?.movements ?? const [],
            _ => const [],
          };
          final movement = movements.where((item) => item.id == id).firstOrNull;
          if (movement == null) {
            return const Center(
              child: Text('No se encontró el movimiento solicitado.'),
            );
          }
          final accent = movement.isIncome
              ? Colors.green
              : Theme.of(context).colorScheme.error;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: accent.withValues(alpha: 0.12),
                child: Icon(
                  movement.isIncome ? Icons.south_west : Icons.north_east,
                  color: accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                movement.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                MoneyFormat.soles(movement.amount),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(color: accent),
              ),
              const SizedBox(height: 24),
              ListTile(
                title: const Text('Categoría'),
                subtitle: Text(movement.category),
              ),
              ListTile(
                title: const Text('Tipo'),
                subtitle: Text(movement.isIncome ? 'Ingreso' : 'Egreso'),
              ),
              ListTile(
                title: const Text('Fecha'),
                subtitle: Text(formatShortDate(movement.date)),
              ),
              ListTile(
                title: const Text('Identificador'),
                subtitle: Text(movement.id),
              ),
            ],
          );
        },
      ),
    );
  }
}
