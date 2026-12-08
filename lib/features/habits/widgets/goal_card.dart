import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/goal.dart';
import 'habit_ui.dart';

/// Kartu satu goal: judul, target, progress bar, deadline, dan aksi.
class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.goal,
    this.onLogProgress,
    this.onChecklist,
  });

  final Goal goal;

  /// null kalau goal tidak aktif (selesai / lewat deadline)
  final VoidCallback? onLogProgress;

  /// null kalau goal tidak punya checklist
  final VoidCallback? onChecklist;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final expired = goal.status == GoalStatus.expired;
    // Goal tanpa item checklist tidak perlu tombol Checklist
    final showChecklist = onChecklist != null && goal.checklist.isNotEmpty;
    final day = dateShort(goal.deadline);
    final deadline = expired || goal.daysLeft < 0
        ? '$day · Lewat deadline'
        : goal.daysLeft == 0
        ? '$day · Hari ini'
        : '$day · ${goal.daysLeft} hari lagi';
    final deadlineColor = expired || goal.isNearDeadline
        ? scheme.secondary
        : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.all(MosslySpace.s4 + MosslySpace.s1),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: MosslyColors.moss100,
                  borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
                ),
                child: const Icon(goalIcon, color: MosslyColors.moss600),
              ),
              const SizedBox(width: MosslySpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title, style: habitsHeading(20)),
                    const SizedBox(height: MosslySpace.s1),
                    Text(
                      'Target ${formatGoalNumber(goal.targetValue)} '
                      '${goal.unitLabel} · ${monthName(goal.deadline)}',
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MosslySpace.s4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatGoalNumber(goal.progress)} / '
                  '${formatGoalNumber(goal.targetValue)} ${goal.unitLabel}',
                  style: text.labelLarge,
                ),
              ),
              Text(
                '${goal.percent}%',
                style: text.labelLarge?.copyWith(color: scheme.primary),
              ),
            ],
          ),
          const SizedBox(height: MosslySpace.s2),
          ClipRRect(
            borderRadius: BorderRadius.circular(MosslySpace.radiusSm),
            child: LinearProgressIndicator(
              value: goal.progressFraction,
              minHeight: MosslySpace.s2,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: MosslySpace.s3),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: deadlineColor,
              ),
              const SizedBox(width: MosslySpace.s2),
              Text(
                deadline,
                style: text.bodySmall?.copyWith(color: deadlineColor),
              ),
            ],
          ),
          if (showChecklist || onLogProgress != null) ...[
            const SizedBox(height: MosslySpace.s2),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (showChecklist)
                  TextButton.icon(
                    onPressed: onChecklist,
                    icon: const Icon(Icons.checklist, size: 18),
                    label: Text(
                      'Checklist ${goal.checklistDone}/${goal.checklist.length}',
                    ),
                  ),
                if (onLogProgress != null)
                  TextButton.icon(
                    onPressed: onLogProgress,
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const Text('Catat progres'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
