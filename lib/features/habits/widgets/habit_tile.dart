import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/habit.dart';
import 'habit_ui.dart';

/// Satu baris habit: ikon, nama, streak, dan lingkaran check-in.
/// Ketuk kartu (selain lingkaran) untuk edit; di bawahnya keterangan status.
class HabitTile extends StatelessWidget {
  const HabitTile({
    super.key,
    required this.habit,
    required this.onToggle,
    required this.onEdit,
  });

  final Habit habit;

  /// Ketuk lingkaran: check-in, atau batalkan kalau sudah check-in
  final VoidCallback onToggle;

  /// Ketuk bagian kartu lainnya: buka form edit
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final done = habit.isScheduledToday && habit.isDoneToday;
    final caption = !habit.isScheduledToday
        ? 'Tidak dijadwalkan hari ini'
        : done
        ? 'Sudah check-in'
        : 'Belum check-in';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Material + InkWell supaya ada efek ripple saat kartu diketuk
        Material(
          color: done ? MosslyColors.moss50 : scheme.surfaceContainerLowest,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
            side: done
                ? BorderSide.none
                : BorderSide(color: scheme.outlineVariant),
          ),
          child: Semantics(
            // Pengganti tooltip pensil untuk pembaca layar
            label: 'Edit ${habit.name}',
            child: InkWell(
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.all(MosslySpace.s4),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: MosslyColors.moss100,
                      child: Icon(
                        habitIcon(habit.icon),
                        color: MosslyColors.moss700,
                      ),
                    ),
                    const SizedBox(width: MosslySpace.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.name,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: done ? scheme.onSurfaceVariant : null,
                            ),
                          ),
                          const SizedBox(height: MosslySpace.s1),
                          Row(
                            children: [
                              Icon(
                                Icons.local_fire_department_outlined,
                                size: 16,
                                color: scheme.secondary,
                              ),
                              const SizedBox(width: MosslySpace.s1),
                              Flexible(
                                child: Text(
                                  habit.currentStreak > 0
                                      ? '${habit.currentStreak} hari berturut-turut'
                                      : 'Belum ada streak',
                                  style: text.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: MosslySpace.s3),
                    _CheckCircle(habit: habit, done: done, onTap: onToggle),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MosslySpace.s4,
            MosslySpace.s2,
            MosslySpace.s4,
            0,
          ),
          child: Text(
            caption,
            style: text.labelSmall?.copyWith(
              color: done ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({
    required this.habit,
    required this.done,
    required this.onTap,
  });

  final Habit habit;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = habit.isScheduledToday;
    return Tooltip(
      message: done
          ? 'Batalkan check-in ${habit.name}'
          : 'Check-in ${habit.name}',
      child: Material(
        color: done ? MosslyColors.moss600 : scheme.surfaceContainerLowest,
        shape: CircleBorder(
          side: done
              ? BorderSide.none
              : BorderSide(color: scheme.outline, width: 1.5),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              Icons.check,
              color: done
                  ? scheme.onPrimary
                  : enabled
                  ? scheme.onSurface
                  : scheme.outlineVariant,
            ),
          ),
        ),
      ),
    );
  }
}
