import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/task_rows.dart';
import '../../domain/models.dart';
import '../theme.dart';
import 'common.dart';

/// The round tick-off button. It fills with the list's colour once done, as Reminders' does.
class CompletionCircle extends StatelessWidget {
  const CompletionCircle({super.key, required this.isCompleted, required this.colour, required this.onChanged});
  final bool isCompleted;
  final ListColour colour;
  final ValueChanged<bool> onChanged;

  static const _diameter = HeroSpacing.s6;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final fill = colour.crayon.of(hero).c500;
    return Semantics(
      checked: isCompleted,
      button: true,
      label: isCompleted ? 'Mark as not done' : 'Mark as done',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!isCompleted),
        child: Padding(
          padding: const EdgeInsets.all(HeroSpacing.s2),
          child: AnimatedContainer(
            duration: HeroMotion.dash,
            width: _diameter,
            height: _diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted ? fill : null,
              border: Border.all(color: isCompleted ? fill : hero.borderStrong, width: 1.5),
            ),
            child: isCompleted ? Icon(PhosphorIconsBold.check, size: HeroIconSize.sm, color: onCrayonFill) : null,
          ),
        ),
      ),
    );
  }
}

class TaskRow extends StatelessWidget {
  const TaskRow({
    super.key,
    required this.row,
    required this.onCompletedChanged,
    required this.onOpen,
    required this.onDelete,
  });

  final TaskRowState row;
  final ValueChanged<bool> onCompletedChanged;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  static const _subtaskIndent = HeroSpacing.s8;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final task = row.task;
    final priorityMarks = switch (task.priority) {
      TaskPriority.none => '',
      TaskPriority.low => '! ',
      TaskPriority.medium => '!! ',
      TaskPriority.high => '!!! ',
    };
    final details = [?row.dueText, ?row.listName];
    final firstNotesLine = task.notes.split('\n').first.trim();

    return HPressable(
      onTap: onOpen,
      semanticLabel: task.title,
      builder: (context, pressState) => AnimatedContainer(
        duration: HeroMotion.dash,
        color: pressState.pressed || pressState.hovered ? hero.surfaceHover : hero.surface,
        padding: EdgeInsets.only(
          left: HeroSpacing.s2 + (row.isSubtask ? _subtaskIndent : 0),
          right: HeroSpacing.s4,
          top: HeroSpacing.s1,
          bottom: HeroSpacing.s1,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompletionCircle(isCompleted: task.isCompleted, colour: row.colour, onChanged: onCompletedChanged),
            Gap.s1,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: HeroSpacing.s2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          if (priorityMarks.isNotEmpty)
                            TextSpan(
                              text: priorityMarks,
                              style: HeroType.textBaseStrong.c(row.colour.crayon.of(hero).c700),
                            ),
                          TextSpan(text: task.title),
                        ],
                      ),
                      style: HeroType.textBase.c(task.isCompleted ? hero.textMuted : hero.text),
                    ),
                    if (firstNotesLine.isNotEmpty)
                      Text(
                        firstNotesLine,
                        style: HeroType.textSm.c(hero.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (details.isNotEmpty)
                      Text(
                        details.join(' · '),
                        style: HeroType.textSm.tabular.c(row.isOverdue ? hero.dangerText : hero.textMuted),
                      ),
                  ],
                ),
              ),
            ),
            if (task.isFlagged)
              Padding(
                padding: const EdgeInsets.only(top: HeroSpacing.s3),
                child: Icon(PhosphorIconsFill.flag, size: HeroIconSize.md, color: HCrayon.orange.of(hero).c500),
              ),
          ],
        ),
      ),
    );
  }

  /// The row with swipe-to-delete behind it.
  Widget swipeable() => SwipeToDelete(id: row.task.id, onDelete: onDelete, child: this);
}
