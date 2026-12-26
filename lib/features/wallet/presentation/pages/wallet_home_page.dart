import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/navigation/app_routes.dart';
import 'package:wallet_unsaac/core/privacy/privacy_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';

/// Pantalla principal de Wallet UNSAAC (Sesión 1).
///
/// Muestra el resumen que entrega el repositorio y permite alternar el tema.
/// El cambio de tema lo resuelve `ThemeCubit`; la pantalla solo envía la
/// intención del usuario y se reconstruye cuando el estado cambia.
class WalletHomePage extends StatefulWidget {
  const WalletHomePage({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  State<WalletHomePage> createState() => _WalletHomePageState();
}

class _WalletHomePageState extends State<WalletHomePage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final bloc = context.read<MovementsBloc>();
    bloc.add(const MovementsStarted());
    await bloc.stream.firstWhere(
      (state) => state is MovementsReady || state is MovementsFailure,
    );
  }

  Future<void> _editMovement(Movement movement) async {
    final updatedMovement = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MovementFormSheet(movement: movement),
    );
    if (updatedMovement != null && mounted) {
      context.read<MovementsBloc>().add(MovementUpdated(updatedMovement));
    }
  }

  Future<void> _addMovement(MovementType type) async {
    final movement = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MovementFormSheet(initialType: type),
    );
    if (movement != null && mounted) {
      context.read<MovementsBloc>().add(MovementAdded(movement));
    }
  }

  Future<void> _confirmDelete(Movement movement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar movimiento'),
        content: Text(
          '¿Eliminar "${movement.title}"? Podrás restaurarlo desde la papelera.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<MovementsBloc>().add(MovementSoftDeleted(movement.id));
    }
  }

  Future<void> _clearMovements() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vaciar historial'),
        content: const Text('Se eliminarán todos los movimientos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (shouldClear == true && mounted) {
      context.read<MovementsBloc>().add(const MovementsCleared());
    }
  }

  static const List<Color> _seedPalette = [
    Color(0xFF7A1F2B),
    Color(0xFF3F51B5),
    Color(0xFF1E88E5),
    Color(0xFF2E7D32),
    Color(0xFFFB8C00),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = context.select((ThemeCubit cubit) => cubit.state.mode);
    final hideBalance = context.select(
      (PrivacyCubit cubit) => cubit.state.isHidden,
    );
    final themeTooltip = switch (themeMode) {
      ThemeMode.light => 'Tema claro. Cambiar a tema oscuro',
      ThemeMode.dark => 'Tema oscuro. Cambiar a tema del sistema',
      ThemeMode.system => 'Tema del sistema. Cambiar a tema claro',
    };
    final themeIcon = switch (themeMode) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.brightness_auto_outlined,
    };

    return BlocConsumer<MovementsBloc, MovementsState>(
      listenWhen: (previous, current) =>
          current is MovementsFailure &&
          (previous is! MovementsFailure ||
              previous.message != current.message),
      listener: (context, state) {
        if (state is MovementsFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message),
                action: SnackBarAction(
                  label: 'Reintentar',
                  onPressed: () => context.read<MovementsBloc>().add(
                    const MovementsStarted(),
                  ),
                ),
              ),
            );
        }
      },
      buildWhen: (previous, current) =>
          _WalletPageSelection.fromState(previous) !=
          _WalletPageSelection.fromState(current),
      builder: (context, state) {
        final pageState = switch (state) {
          MovementsInitial() => const _WalletPageSelection(isLoading: true),
          MovementsLoading() => const _WalletPageSelection(isLoading: true),
          MovementsReady(:final summary, :final isSaving, :final isSyncing) =>
            _WalletPageSelection(
              summary: summary,
              isSaving: isSaving,
              isSyncing: isSyncing,
            ),
          MovementsFailure(:final summary, :final message, :final isSyncing) =>
            _WalletPageSelection(
              summary: summary,
              errorMessage: message,
              isSyncing: isSyncing,
            ),
        };

        if (pageState.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (pageState.summary == null) {
          return _ErrorView(message: pageState.errorMessage!, onRetry: _reload);
        }

        final summary = pageState.summary!;
        final isSaving = pageState.isSaving;
        final isSyncing = pageState.isSyncing;
        final selection = _MovementSelection.fromState(state);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 20,
            title: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Wallet UNSAAC',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Más opciones',
                onSelected: (value) {
                  if (value == 'clear') _clearMovements();
                  if (value == 'trash') {
                    context.pushNamed(AppRoutes.trash.name);
                  }
                  if (value == 'profile') {
                    showDialog<void>(
                      context: context,
                      builder: (dialogContext) {
                        final bloc = context.read<AuthBloc>();
                        final authState = bloc.state;
                        final name = authState is AuthAuthenticated
                            ? authState.user.displayName ?? ''
                            : '';
                        final controller = TextEditingController(text: name);
                        return AlertDialog(
                          title: const Text('Nombre visible'),
                          content: TextField(
                            controller: controller,
                            decoration: const InputDecoration(
                              labelText: 'Nombre',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Cancelar'),
                            ),
                            FilledButton(
                              onPressed: () {
                                bloc.add(
                                  AuthUpdateDisplayNameRequested(
                                    controller.text,
                                  ),
                                );
                                Navigator.pop(dialogContext);
                              },
                              child: const Text('Guardar'),
                            ),
                          ],
                        );
                      },
                    );
                  }
                  if (value == 'logout') {
                    context.read<AuthBloc>().add(const AuthLogoutRequested());
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'profile', child: Text('Editar nombre')),
                  PopupMenuItem(value: 'trash', child: Text('Papelera')),
                  PopupMenuItem(
                    value: 'clear',
                    child: Text('Vaciar historial'),
                  ),
                  PopupMenuItem(value: 'logout', child: Text('Cerrar sesión')),
                ],
              ),
              IconButton(
                tooltip: themeTooltip,
                icon: Icon(themeIcon),
                onPressed: () => context.read<ThemeCubit>().toggle(),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              key: const Key('wallet-movements-list'),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: selection.movements.isEmpty
                  ? 2
                  : selection.movements.length + 2,
              findChildIndexCallback: (key) {
                if (key is ValueKey<String>) {
                  final index = selection.movements.indexWhere(
                    (movement) => 'movement-${movement.id}' == key.value,
                  );
                  return index < 0 ? null : index + 1;
                }
                return null;
              },
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, authState) {
                          final user = authState is AuthAuthenticated
                              ? authState.user
                              : null;
                          final name =
                              user?.displayName?.trim().isNotEmpty == true
                              ? user!.displayName!.trim()
                              : user?.email.split('@').first ?? 'Estudiante';
                          final initial = name.isNotEmpty
                              ? name.substring(0, 1).toUpperCase()
                              : 'E';
                          return Row(
                            children: [
                              CircleAvatar(child: Text(initial)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Hola, $name',
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Este es el resumen de tus finanzas en noviembre de 2026.',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (isSaving || isSyncing) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(
                          key: Key('movement-saving-progress'),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isSyncing ? 'Sincronizando…' : 'Guardando…',
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      BlocSelector<ThemeCubit, ThemeState, Color>(
                        selector: (state) => state.seedColor,
                        builder: (context, selectedSeed) => Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final color in _seedPalette)
                              GestureDetector(
                                onTap: () => context
                                    .read<ThemeCubit>()
                                    .setSeedColor(color),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selectedSeed == color
                                          ? theme.colorScheme.onSurface
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: selectedSeed == color
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      BalanceCard(
                        summary: summary,
                        hideBalance: hideBalance,
                        onToggle: () => context.read<PrivacyCubit>().toggle(),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () =>
                                  _addMovement(MovementType.income),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Ingreso'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _addMovement(MovementType.expense),
                              icon: const Icon(Icons.remove_rounded),
                              label: const Text('Egreso'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const ExchangeCard(),
                      const SizedBox(height: 12),
                      const WeatherCard(),
                      const SizedBox(height: 28),
                      Text(
                        'Últimos movimientos',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      BlocSelector<MovementsBloc, MovementsState, String>(
                        selector: (state) => switch (state) {
                          MovementsReady(:final query) => query,
                          MovementsFailure(:final query) => query,
                          _ => '',
                        },
                        builder: (context, query) => TextField(
                          key: const Key('movement-search-field'),
                          controller: _searchController,
                          onChanged: (value) => context
                              .read<MovementsBloc>()
                              .add(MovementsSearchChanged(value)),
                          decoration: InputDecoration(
                            hintText: 'Buscar por título o categoría',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    key: const Key('movement-search-clear'),
                                    tooltip: 'Limpiar búsqueda',
                                    onPressed: () {
                                      _searchController.clear();
                                      context.read<MovementsBloc>().add(
                                        const MovementsSearchChanged(''),
                                      );
                                    },
                                    icon: const Icon(Icons.clear),
                                  ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      BlocSelector<
                        MovementsBloc,
                        MovementsState,
                        MovementFilter
                      >(
                        selector: (state) => switch (state) {
                          MovementsReady(:final filter) => filter,
                          MovementsFailure(:final filter) => filter,
                          _ => MovementFilter.all,
                        },
                        builder: (context, filter) => Wrap(
                          key: const Key('movement-filter-control'),
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              key: const Key('movement-filter-all'),
                              label: const Text('Todos'),
                              selected: filter == MovementFilter.all,
                              onSelected: (selected) {
                                if (selected) {
                                  context.read<MovementsBloc>().add(
                                    const MovementsFilterChanged(
                                      MovementFilter.all,
                                    ),
                                  );
                                }
                              },
                            ),
                            ChoiceChip(
                              key: const Key('movement-filter-income'),
                              label: const Text('Ingresos'),
                              selected: filter == MovementFilter.income,
                              onSelected: (selected) {
                                if (selected) {
                                  context.read<MovementsBloc>().add(
                                    const MovementsFilterChanged(
                                      MovementFilter.income,
                                    ),
                                  );
                                }
                              },
                            ),
                            ChoiceChip(
                              key: const Key('movement-filter-expense'),
                              label: const Text('Egresos'),
                              selected: filter == MovementFilter.expense,
                              onSelected: (selected) {
                                if (selected) {
                                  context.read<MovementsBloc>().add(
                                    const MovementsFilterChanged(
                                      MovementFilter.expense,
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  );
                }

                final movementIndex = index - 1;
                if (movementIndex < selection.movements.length) {
                  final movement = selection.movements[movementIndex];
                  return Padding(
                    key: ValueKey('movement-${movement.id}'),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MovementTile(
                      movement: movement,
                      hideAmount: hideBalance,
                      onEdit: isSyncing ? null : () => _editMovement(movement),
                      onDelete: () => _confirmDelete(movement),
                    ),
                  );
                }
                if (selection.movements.isEmpty) {
                  return _EmptyMovements(
                    key: const Key('wallet-empty-state'),
                    message: selection.query.trim().isNotEmpty
                        ? 'No hay movimientos que coincidan con '
                              '"${selection.query.trim()}".'
                        : switch (selection.filter) {
                            MovementFilter.all =>
                              'Todavía no registraste movimientos.',
                            MovementFilter.income =>
                              'No hay ingresos para mostrar.',
                            MovementFilter.expense =>
                              'No hay egresos para mostrar.',
                          },
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    children: [
                      FirebaseStatusCard(status: widget.firebaseStatus),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          'Datos de demostración · Wallet UNSAAC 1.0.0',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _WalletPageSelection extends Equatable {
  const _WalletPageSelection({
    this.summary,
    this.errorMessage,
    this.isLoading = false,
    this.isSaving = false,
    this.isSyncing = false,
    this.filter = MovementFilter.all,
    this.query = '',
  });

  factory _WalletPageSelection.fromState(MovementsState state) =>
      switch (state) {
        MovementsInitial() ||
        MovementsLoading() => const _WalletPageSelection(isLoading: true),
        MovementsReady(
          :final summary,
          :final isSaving,
          :final isSyncing,
          :final filter,
          :final query,
        ) =>
          _WalletPageSelection(
            summary: summary,
            isSaving: isSaving,
            isSyncing: isSyncing,
            filter: filter,
            query: query,
          ),
        MovementsFailure(
          :final summary,
          :final message,
          :final isSyncing,
          :final filter,
          :final query,
        ) =>
          _WalletPageSelection(
            summary: summary,
            errorMessage: message,
            isSyncing: isSyncing,
            filter: filter,
            query: query,
          ),
      };

  final WalletSummary? summary;
  final String? errorMessage;
  final bool isLoading;
  final bool isSaving;
  final bool isSyncing;
  final MovementFilter filter;
  final String query;

  @override
  List<Object?> get props => [
    summary,
    errorMessage,
    isLoading,
    isSaving,
    isSyncing,
    filter,
    query,
  ];
}

class _MovementSelection extends Equatable {
  const _MovementSelection(this.filter, this.query, this.movements);

  factory _MovementSelection.fromState(MovementsState state) => switch (state) {
    MovementsReady(:final filter, :final visibleMovements) =>
      _MovementSelection(filter, state.query, visibleMovements),
    MovementsFailure(:final filter, :final visibleMovements) =>
      _MovementSelection(filter, state.query, visibleMovements),
    MovementsInitial() ||
    MovementsLoading() => const _MovementSelection(MovementFilter.all, '', []),
  };

  final MovementFilter filter;
  final String query;
  final List<Movement> movements;

  @override
  List<Object?> get props => [filter, query, movements];
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Revisa la conexión y vuelve a intentarlo.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(message),
          ],
        ),
      ),
    );
  }
}
