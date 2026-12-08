import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/habit.dart';
import '../services/habit_service.dart';
import '../widgets/habit_ui.dart';

/// Form "Tambah habit" (habit null) atau "Edit habit".
///
/// Hasil pop: Habit baru saat menambah; true saat habit diubah atau dihapus.
class HabitFormPage extends StatefulWidget {
  const HabitFormPage({super.key, this.habit});

  final Habit? habit;

  @override
  State<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends State<HabitFormPage> {
  late final _name = TextEditingController(text: widget.habit?.name);
  late String _icon = widget.habit?.icon ?? habitIcons.keys.first;
  late String _time = widget.habit?.timeOfDay ?? 'kapan_saja';
  // Habit harian punya weekdays null di server, artinya ketujuh hari
  late final Set<int> _days = {...?widget.habit?.weekdays};
  bool _saving = false;
  String? _error;

  bool get _editing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    if (_days.isEmpty) _days.addAll(List.generate(7, (i) => i));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama habit wajib diisi.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final service = HabitService.of(context);
    final days = _days.toList()..sort();
    try {
      final Object result = _editing
          ? await service
                .updateHabit(widget.habit!.id, {
                  'name': name,
                  'icon': _icon,
                  'time_of_day': _time,
                  'weekdays': days,
                })
                .then((_) => true)
          : await service.createHabit(
              name: name,
              icon: _icon,
              timeOfDay: _time,
              weekdays: days,
            );
      if (mounted) Navigator.pop(context, result);
    } on HabitServiceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final habit = widget.habit!;
    final ok = await confirmDelete(
      context,
      title: 'Hapus habit ini?',
      message:
          '“${habit.name}” akan dihapus beserta streak ${habit.currentStreak} '
          'harinya. Tindakan ini tidak dapat dibatalkan.',
      confirm: 'Ya, hapus habit',
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await HabitService.of(context).deleteHabit(habit.id);
      if (mounted) Navigator.pop(context, true);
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
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final days = _days.toList()..sort();
    final schedule = days.length == 7
        ? 'Senin–Minggu'
        : days.map(dayName).join(', ');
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
        title: Text(
          _editing ? 'Edit habit' : 'Tambah habit',
          style: habitsHeading(20),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(MosslySpace.s6),
        children: [
          const FieldLabel('Nama habit'),
          TextField(
            controller: _name,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Bawa tumblr',
              counterText: '',
            ),
          ),
          const FieldLabel('Ikon kebiasaan'),
          Wrap(
            spacing: MosslySpace.s3,
            runSpacing: MosslySpace.s3,
            children: [
              for (final MapEntry(key: key, value: (icon, label))
                  in habitIcons.entries)
                Tooltip(
                  message: label,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _icon = key),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: MosslyColors.moss100,
                        border: Border.all(
                          color: _icon == key
                              ? MosslyColors.moss600
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: MosslyColors.moss700,
                        semanticLabel: _icon == key ? '$label, dipilih' : label,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const FieldLabel('Ulangi setiap hari'),
          Row(
            children: [
              for (final (i, letter) in 'SSRKJSM'.split('').indexed) ...[
                if (i > 0) const SizedBox(width: MosslySpace.s1),
                Expanded(
                  child: _DayChip(
                    letter: letter,
                    label: dayName(i),
                    selected: _days.contains(i),
                    // Minimal satu hari, sama dengan validasi server
                    onTap: () => setState(() {
                      if (!_days.remove(i)) _days.add(i);
                      if (_days.isEmpty) _days.add(i);
                    }),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: MosslySpace.s2),
          Text(schedule, style: muted),
          // Tidak ada di Figma, tapi ada di PRD dan wajib di server
          const FieldLabel('Waktu'),
          Wrap(
            spacing: MosslySpace.s2,
            runSpacing: MosslySpace.s2,
            children: [
              for (final MapEntry(:key, :value) in Habit.timesOfDay.entries)
                ChoiceChip(
                  label: Text(value),
                  selected: _time == key,
                  onSelected: (_) => setState(() => _time = key),
                ),
            ],
          ),
          if (_editing) ...[
            // Info streak hanya di mode edit
            const SizedBox(height: MosslySpace.s6),
            Container(
              padding: const EdgeInsets.all(MosslySpace.s4),
              decoration: BoxDecoration(
                color: MosslyColors.moss100,
                borderRadius: BorderRadius.circular(MosslySpace.radiusLg),
              ),
              child: Text(
                'Streak saat ini: ${widget.habit!.currentStreak} hari',
                style: text.titleSmall?.copyWith(color: scheme.primary),
              ),
            ),
            const SizedBox(height: MosslySpace.s4),
            Center(
              child: TextButton.icon(
                onPressed: _saving ? null : _delete,
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus habit'),
              ),
            ),
          ],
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
            child: Text(
              _saving
                  ? 'Menyimpan...'
                  : _editing
                  ? 'Simpan perubahan'
                  : 'Buat habit',
            ),
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: Material(
        color: selected ? MosslyColors.moss600 : scheme.surfaceContainerLowest,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? MosslyColors.moss600 : scheme.outline,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Center(
              child: Text(
                letter,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
