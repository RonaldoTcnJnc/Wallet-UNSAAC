import 'dart:async';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Implementación de demostración con datos en memoria.
///
/// Simula latencia de red para que la interfaz muestre un estado de carga real.
/// No guarda cambios: los datos se reinician al cerrar la aplicación.
class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository({
    this.latency = const Duration(milliseconds: 350),
    List<Movement>? movements,
  }) : _movements = List<Movement>.of(movements ?? _demoMovements);

  final Duration latency;
  final List<Movement> _movements;
  final StreamController<WalletSummary> _changes =
      StreamController<WalletSummary>.broadcast(sync: true);

  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  @override
  Stream<WalletSummary> watchSummary() => _watchSummary();

  @override
  Stream<List<Movement>> watchTrash() => _watchTrash();

  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      _watchSummary(MonthRange.forDate(month));

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();
    _movements.add(movement);
    return _publishSnapshot();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    await _simulateNetwork();
    _movements.removeWhere((movement) => movement.id == movementId);
    return _publishSnapshot();
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere(
      (movement) => movement.id == movementId,
    );
    if (index < 0) {
      throw StateError('No existe el movimiento "$movementId".');
    }

    final movement = _movements[index];
    if (movement.deletedAt != null) return _snapshot();

    final now = DateTime.now();
    _movements[index] = movement.copyWith(deletedAt: now, updatedAt: now);
    return _publishSnapshot();
  }

  @override
  Future<WalletSummary> restoreMovement(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere(
      (movement) => movement.id == movementId,
    );
    if (index < 0) {
      throw StateError('No existe el movimiento "$movementId".');
    }

    final movement = _movements[index];
    if (movement.deletedAt == null) return _snapshot();

    _movements[index] = Movement(
      id: movement.id,
      title: movement.title,
      category: movement.category,
      amount: movement.amount,
      type: movement.type,
      date: movement.date,
      createdAt: movement.createdAt,
      updatedAt: DateTime.now(),
      createdBy: movement.createdBy,
    );
    return _publishSnapshot();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();
    _movements.clear();
    return _publishSnapshot();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movement.id);
    if (index >= 0) {
      final existing = _movements[index];
      _movements[index] = Movement(
        id: movement.id,
        title: movement.title,
        category: movement.category,
        amount: movement.amount,
        type: movement.type,
        date: movement.date,
        deletedAt: existing.deletedAt,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
        createdBy: existing.createdBy,
      );
    }
    return _publishSnapshot();
  }

  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  Stream<WalletSummary> _watchSummary([MonthRange? range]) =>
      Stream<WalletSummary>.multi((controller) {
        controller.add(_snapshot(range));
        final subscription = _changes.stream.listen(
          (_) => controller.add(_snapshot(range)),
        );
        controller.onCancel = subscription.cancel;
      });

  Stream<List<Movement>> _watchTrash() =>
      Stream<List<Movement>>.multi((controller) {
        controller.add(_trashSnapshot());
        final subscription = _changes.stream.listen(
          (_) => controller.add(_trashSnapshot()),
        );
        controller.onCancel = subscription.cancel;
      });

  List<Movement> _trashSnapshot() => List<Movement>.unmodifiable(
    _movements.where((movement) => movement.deletedAt != null),
  );

  WalletSummary _snapshot([MonthRange? range]) {
    final activeMovements = _movements.where(
      (movement) => movement.deletedAt == null,
    );
    if (range == null) {
      return WalletSummary(
        movements: List<Movement>.unmodifiable(activeMovements),
      );
    }

    final movements = activeMovements.where((movement) {
      return range.contains(movement.date);
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
    return WalletSummary(movements: List<Movement>.unmodifiable(movements));
  }

  WalletSummary _publishSnapshot() {
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  static final List<Movement> _demoMovements = <Movement>[
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
    Movement(
      id: 'tx-002',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    ),
    Movement(
      id: 'tx-003',
      title: 'Venta de apuntes',
      category: 'Ingreso extra',
      amount: 120,
      type: MovementType.income,
      date: DateTime(2026, 11, 5),
    ),
    Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
    ),
    Movement(
      id: 'tx-005',
      title: 'Pasajes al campus',
      category: 'Transporte',
      amount: 48,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-006',
      title: 'Almuerzo en el comedor',
      category: 'Alimentación',
      amount: 7.50,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-007',
      title: 'Plan de internet',
      category: 'Servicios',
      amount: 89.90,
      type: MovementType.expense,
      date: DateTime(2026, 11, 7),
    ),
  ];
}
