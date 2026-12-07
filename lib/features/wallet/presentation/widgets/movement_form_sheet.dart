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
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEditing ? 'Editar movimiento' : 'Registrar movimiento',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: ValueKey(
                        isEditing
                            ? 'edit-movement-title'
                            : 'new-movement-title',
                      ),
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Título'),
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
                      decoration: const InputDecoration(labelText: 'Categoría'),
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
                      decoration: const InputDecoration(labelText: 'Monto'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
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
                      onSelectionChanged: (selection) =>
                          setState(() => _type = selection.first),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const Key('movement-date-button'),
                      onPressed: _selectDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_dateLabel(_date)),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 120,
                          child: FilledButton(
                            onPressed: _save,
                            child: const Text('Guardar'),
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
