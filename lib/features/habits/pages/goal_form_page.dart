import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/goal.dart';
import '../services/habit_service.dart';
import '../widgets/habit_ui.dart';

/// Form "Buat goal". Hasil pop: Goal yang baru dibuat.
class GoalFormPage extends StatefulWidget {
  const GoalFormPage({super.key});

  @override
  State<GoalFormPage> createState() => _GoalFormPageState();
}

class _GoalFormPageState extends State<GoalFormPage> {
  final _title = TextEditingController();
  final _target = TextEditingController();
  final _checklist = [TextEditingController()];
  String? _category;
  String _unit = Goal.units.keys.first;
  DateTime? _deadline;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _target, ..._checklist]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? today,
      firstDate: today,
      lastDate: DateTime(today.year + 5),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final target = num.tryParse(_target.text.trim().replaceAll(',', '.'));
    final category = _category;
    final deadline = _deadline;
    final missing = [
      if (title.isEmpty) 'Nama goal wajib diisi.',
      if (category == null) 'Pilih kategori goal.',
      if (target == null || target <= 0) 'Target harus angka lebih dari 0.',
      if (deadline == null) 'Deadline wajib diisi.',
    ];
    if (missing.isNotEmpty) {
      setState(() => _error = missing.join('\n'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final goal = await HabitService.of(context).createGoal(
        title: title,
        category: category!,
        targetValue: target!,
        unit: _unit,
        deadline: deadline!,
        // Label kosong dibuang server; dikirim apa adanya cukup
        checklist: [for (final c in _checklist) c.text],
      );
      if (mounted) Navigator.pop(context, goal);
    } on HabitServiceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: habitsTheme(context),
      child: Builder(builder: _buildPage),
    );
  }

  Widget _buildPage(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final deadline = _deadline;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: scheme.surface,
        leading: Padding(
          padding: const EdgeInsets.only(left: MosslySpace.s2),
          child: IconButton.outlined(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        title: Text('Buat goal', style: habitsHeading(20)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(MosslySpace.s6),
        children: [
          const FieldLabel('Nama goal'),
          TextField(
            controller: _title,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Naik transportasi umum',
              counterText: '',
            ),
          ),
          const FieldLabel('Kategori'),
          DropdownButtonFormField<String>(
            initialValue: _category,
            hint: const Text('Pilih kategori'),
            items: [
              for (final MapEntry(:key, :value) in Goal.categories.entries)
                DropdownMenuItem(value: key, child: Text(value)),
            ],
            onChanged: (value) => setState(() => _category = value),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FieldLabel('Target'),
                    TextField(
                      controller: _target,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(hintText: '20'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MosslySpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FieldLabel('Satuan'),
                    DropdownButtonFormField<String>(
                      initialValue: _unit,
                      items: [
                        for (final MapEntry(:key, :value) in Goal.units.entries)
                          DropdownMenuItem(value: key, child: Text(value)),
                      ],
                      onChanged: (value) =>
                          setState(() => _unit = value ?? _unit),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const FieldLabel('Deadline'),
          InkWell(
            onTap: _pickDeadline,
            borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
            child: InputDecorator(
              decoration: const InputDecoration(
                suffixIcon: Icon(Icons.calendar_today_outlined),
              ),
              child: Text(
                deadline == null ? 'Pilih tanggal' : dateLong(deadline),
                style: deadline == null
                    ? text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)
                    : text.bodyLarge,
              ),
            ),
          ),
          const FieldLabel('Checklist (opsional)'),
          for (final controller in _checklist)
            Padding(
              padding: const EdgeInsets.only(bottom: MosslySpace.s2),
              child: TextField(
                controller: controller,
                maxLength: 120,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.check_box_outline_blank),
                  hintText: 'Langkah kecil, misalnya isi saldo kartu',
                  counterText: '',
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () =>
                  setState(() => _checklist.add(TextEditingController())),
              icon: const Icon(Icons.add),
              label: const Text('Tambah item'),
            ),
          ),
          const SizedBox(height: MosslySpace.s2),
          Text(
            'Goal yang selesai otomatis masuk ke ringkasan pencapaian Dashboard.',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (_error != null) ...[
            const SizedBox(height: MosslySpace.s4),
            Text(
              _error!,
              style: text.bodyMedium?.copyWith(color: scheme.error),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            MosslySpace.s6,
            0,
            MosslySpace.s6,
            MosslySpace.s4,
          ),
          child: FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? 'Menyimpan...' : 'Buat goal'),
          ),
        ),
      ),
    );
  }
}
