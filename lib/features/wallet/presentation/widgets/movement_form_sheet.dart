import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({
    super.key,
    this.movement,
    this.initialType = MovementType.income,
  });

  final Movement? movement;
  final MovementType initialType;

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _categoryController;
  late final TextEditingController _amountController;
  late MovementType _type;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final movement = widget.movement;
    _titleController = TextEditingController(text: movement?.title ?? '');
    _categoryController = TextEditingController(text: movement?.category ?? '');
    _amountController = TextEditingController(
      text: movement?.amount.toStringAsFixed(2) ?? '',
    );
    _type = movement?.type ?? widget.initialType;
    _date = movement?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (selectedDate != null && mounted) {
      setState(() => _date = selectedDate);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final movement = widget.movement;
    final title = _titleController.text.trim();
    final category = _categoryController.text.trim();
    final amount = double.parse(_amountController.text.trim());
    Navigator.of(context).pop(
      movement == null
          ? Movement(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              title: title,
              category: category,
              amount: amount,
              type: _type,
              date: _date,
            )
          : movement.copyWith(
              title: title,
              category: category,
              amount: amount,
              type: _type,
              date: _date,
            ),
    );
  }

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.movement != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Material(
          color: theme.colorScheme.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isEditing
                                ? 'Editar movimiento'
                                : 'Registrar movimiento',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: ValueKey(
                        isEditing
                            ? 'edit-movement-title'
                            : 'new-movement-title',
                      ),
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        hintText: 'Ej. Pago de transporte',
                        prefixIcon: Icon(Icons.edit_outlined),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Escribe un título.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: ValueKey(
                        isEditing
                            ? 'edit-movement-category'
                            : 'new-movement-category',
                      ),
                      controller: _categoryController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Categoría',
                        hintText: 'Ej. Alimentación',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Escribe una categoría.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: ValueKey(
                        isEditing
                            ? 'edit-movement-amount'
                            : 'new-movement-amount',
                      ),
                      controller: _amountController,
                      decoration: const InputDecoration(
                        labelText: 'Monto',
                        hintText: '0.00',
                        prefixText: 'S/ ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        final amount = double.tryParse(value?.trim() ?? '');
                        if (amount == null || !amount.isFinite || amount <= 0) {
                          return 'Escribe un monto mayor que cero.';
                        }
                        if (amount > 1000000) {
                          return 'El monto no puede superar 1 000 000.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tipo de movimiento',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<MovementType>(
                      segments: const [
                        ButtonSegment(
                          value: MovementType.income,
                          label: Text('Ingreso'),
                          icon: Icon(Icons.add_rounded),
                        ),
                        ButtonSegment(
                          value: MovementType.expense,
                          label: Text('Egreso'),
                          icon: Icon(Icons.remove_rounded),
                        ),
                      ],
                      selected: {_type},
                      showSelectedIcon: true,
                      onSelectionChanged: (selection) =>
                          setState(() => _type = selection.first),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const Key('movement-date-button'),
                      onPressed: _selectDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_dateLabel(_date)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _save,
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Guardar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
