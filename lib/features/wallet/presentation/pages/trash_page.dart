import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/privacy/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

class TrashPage extends StatefulWidget {
  const TrashPage({super.key});

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  late Stream<List<Movement>> _trashStream;
  bool _streamInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_streamInitialized) {
      _trashStream = context.read<WalletRepository>().watchTrash();
      _streamInitialized = true;
    }
  }

  void _retry() {
    setState(() {
      _trashStream = context.read<WalletRepository>().watchTrash();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.select<MovementsBloc, bool>(
      (bloc) => switch (bloc.state) {
        MovementsReady(:final isSaving) => isSaving,
        _ => false,
      },
    );
    final hideAmount = context.select<PrivacyCubit, bool>(
      (cubit) => cubit.state.isHidden,
    );

    return BlocListener<MovementsBloc, MovementsState>(
      listenWhen: (previous, current) =>
          current is MovementsFailure &&
          (previous is! MovementsFailure ||
              previous.message != current.message),
      listener: (context, state) {
        if (state is MovementsFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Papelera')),
        body: StreamBuilder<List<Movement>>(
          stream: _trashStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('No se pudo cargar la papelera.'),
                      const SizedBox(height: 8),
                      Text(
                        'Revisa la conexión y vuelve a intentarlo.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _retry,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final movements = snapshot.data!;
            if (movements.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 40),
                      SizedBox(height: 12),
                      Text('La papelera está vacía.'),
                      SizedBox(height: 4),
                      Text('Los movimientos eliminados aparecerán aquí.'),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              itemCount: movements.length,
              itemBuilder: (context, index) {
                final movement = movements[index];
                return MovementTile(
                  movement: movement,
                  hideAmount: hideAmount,
                  restoreEnabled: !isSaving,
                  onRestore: () => context.read<MovementsBloc>().add(
                    MovementRestored(movement.id),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
