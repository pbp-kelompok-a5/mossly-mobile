import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/goal.dart';
import '../services/habit_service.dart';
import 'habit_ui.dart';

/// Bottom sheet "Tambah progres". Hasilnya `goal_completed` dari server,
/// atau null kalau ditutup tanpa menyimpan.
Future<bool?> showProgressSheet(BuildContext context, Goal goal) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ProgressSheet(goal: goal),
    );

/// Bottom sheet "Checklist goal". Selesai ketika ditutup.
Future<void> showChecklistSheet(BuildContext context, Goal goal) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ChecklistSheet(goal: goal),
    );

/// Isi sheet dengan jarak tepi dan ruang untuk keyboard.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      MosslySpace.s6,
      0,
      MosslySpace.s6,
      MosslySpace.s6 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _ProgressSheet extends StatefulWidget {
  const _ProgressSheet({required this.goal});

  final Goal goal;

  @override
  State<_ProgressSheet> createState() => _ProgressSheetState();
}

class _ProgressSheetState extends State<_ProgressSheet> {
  // kali/hari harus bilangan bulat (stepper); kg CO2e boleh desimal (kolom angka)
  num _amount = 1;
  late final bool _decimal = widget.goal.unit == 'kg_co2e';
  final _amountText = TextEditingController(text: '1');
  final _note = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amountText.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Batas minimum sama dengan server (0.01)
    if (_amount < 0.01) {
      setState(() => _error = 'Isi jumlah progres lebih dari 0.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await HabitService.of(
        context,
      ).logProgress(widget.goal.id, amount: _amount, note: _note.text.trim());
      if (mounted) Navigator.pop(context, result.goalCompleted);
    } on HabitServiceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final goal = widget.goal;
    final target = formatGoalNumber(goal.targetValue);
    final after = (goal.progress + _amount).toDouble();
    // Dibulatkan ke bawah, sama dengan goal_progress_percent di server
    final afterPercent = (after * 100 / goal.targetValue).floor().clamp(0, 100);
    return _SheetBody(
      children: [
        SheetHeader('Tambah progres: ${goal.title}'),
        const SizedBox(height: MosslySpace.s3),
        Text(
          'Progres saat ini: ${formatGoalNumber(goal.progress)} dari $target '
          '${goal.unitLabel} (${goal.percent}%).',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: MosslySpace.s4),
        if (_decimal)
          TextField(
            controller: _amountText,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Jumlah',
              suffixText: goal.unitLabel,
            ),
            onChanged: (value) => setState(() {
              _amount = num.tryParse(value.trim().replaceAll(',', '.')) ?? 0;
            }),
          )
        else
          Row(
            children: [
              IconButton.outlined(
                onPressed: _amount > 1 ? () => setState(() => _amount--) : null,
                tooltip: 'Kurangi',
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: Text(
                  '+$_amount ${goal.unitLabel}',
                  textAlign: TextAlign.center,
                  style: habitsHeading(24),
                ),
              ),
              IconButton.filled(
                onPressed: () => setState(() => _amount++),
                tooltip: 'Tambah',
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        const SizedBox(height: MosslySpace.s3),
        Text(
          'Setelah disimpan: ${formatGoalNumber(after)} dari $target '
          '${goal.unitLabel} ($afterPercent%)',
          style: text.bodyMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const FieldLabel('Catatan (opsional)'),
        TextField(
          controller: _note,
          maxLength: 200,
          decoration: const InputDecoration(
            hintText: 'Naik KRL ke kampus',
            helperText: 'Catatan singkat untuk progres yang kamu tambahkan.',
            counterText: '',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: MosslySpace.s3),
          Text(_error!, style: text.bodyMedium?.copyWith(color: scheme.error)),
        ],
        const SizedBox(height: MosslySpace.s6),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Menyimpan...' : 'Simpan progres'),
        ),
      ],
    );
  }
}

class _ChecklistSheet extends StatefulWidget {
  const _ChecklistSheet({required this.goal});

  final Goal goal;

  @override
  State<_ChecklistSheet> createState() => _ChecklistSheetState();
}

class _ChecklistSheetState extends State<_ChecklistSheet> {
  late final List<GoalChecklistItem> _items = [...widget.goal.checklist];
  int? _busyId;
  String? _error;

  Future<void> _toggle(int index) async {
    final item = _items[index];
    setState(() {
      _busyId = item.id;
      _error = null;
    });
    try {
      final updated = await HabitService.of(context)
          .toggleChecklistItem(widget.goal.id, item.id);
      if (mounted) setState(() => _items[index] = updated);
    } on HabitServiceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Sama dengan web: checklist hanya bisa dicentang selama goal aktif
    final active = widget.goal.status == GoalStatus.active;
    return _SheetBody(
      children: [
        const SheetHeader('Checklist goal'),
        const SizedBox(height: MosslySpace.s3),
        Text(widget.goal.title, style: text.titleSmall),
        const SizedBox(height: MosslySpace.s2),
        Text(
          active
              ? 'Centang langkah yang sudah selesai.'
              : 'Goal ini sudah tidak aktif, checklist hanya bisa dilihat.',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: MosslySpace.s4),
        for (final (index, item) in _items.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: MosslySpace.s2),
            child: CheckboxListTile(
              value: item.isDone,
              onChanged: active && _busyId == null
                  ? (_) => _toggle(index)
                  : null,
              title: Text(item.label),
              controlAffinity: ListTileControlAffinity.leading,
              tileColor: item.isDone
                  ? MosslyColors.moss50
                  : scheme.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
                side: BorderSide(color: scheme.outlineVariant),
              ),
            ),
          ),
        if (_error != null)
          Text(_error!, style: text.bodyMedium?.copyWith(color: scheme.error)),
      ],
    );
  }
}
