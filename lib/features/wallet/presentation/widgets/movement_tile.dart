import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Fila de un movimiento financiero.
class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    this.hideAmount = false,
    this.onEdit,
    this.onDelete,
    this.onRestore,
    this.restoreEnabled = true,
  });

  final Movement movement;
  final bool hideAmount;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onRestore;
  final bool restoreEnabled;

  static const Color _incomeLight = Color(0xFF2E7D32);
  static const Color _incomeDark = Color(0xFF81C784);

  String _displayAmount() {
    if (hideAmount) {
      return '${movement.isIncome ? '+' : '-'} ••••';
    }
    return '${movement.isIncome ? '+' : '-'} ${MoneyFormat.soles(movement.amount)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = movement.isIncome
        ? (isDark ? _incomeDark : _incomeLight)
        : scheme.error;

    return Card(
      key: ValueKey('movement-${movement.id}'),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(
            movement.isIncome
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color: accent,
            size: 20,
          ),
        ),
        title: Text(
          movement.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${movement.category} · ${formatShortDate(movement.date)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _displayAmount(),
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: 'Editar movimiento',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Eliminar movimiento',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            if (onRestore != null)
              IconButton(
                key: ValueKey('restore-${movement.id}'),
                tooltip: 'Restaurar movimiento',
                onPressed: restoreEnabled ? onRestore : null,
                icon: const Icon(Icons.restore_rounded),
              ),
          ],
        ),
      ),
    );
  }
}
