// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/task.dart';
import '../bloc/tasks_bloc.dart';
import '../pages/task_details_page.dart';
import 'task_appearance.dart';
import 'task_widgets.dart';

class TaskListCard extends StatelessWidget {
  const TaskListCard({super.key, required this.task, required this.busy});

  final Task task;
  final bool busy;

  Future<void> _toggle(
    TasksBloc bloc,
    ScaffoldMessengerState messenger,
    TaskStatus status,
  ) async {
    final event = TaskStatusChanged(task.id, status);
    bloc.add(event);
    final error = await event.error;
    if (messenger.mounted && error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(error),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _toggle(bloc, messenger, status),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final dateForeground = dark ? Colors.white : colors.onSurface;
    final complete = task.status == TaskStatus.completed;
    final overdue = task.isOverdue(DateTime.now());
    final date = MaterialLocalizations.of(context);
    final statusLabel = enumLabel(task.status);
    const completedColor = Color(0xff126538);
    final statusBackground = complete
        ? completedColor
        : const Color(0xff1b1b1b);

    final checkbox = Checkbox(
      value: complete,
      shape: const CircleBorder(),
      side: BorderSide(color: colors.outline, width: 1.6),
      activeColor: completedColor,
      checkColor: Colors.white,
      semanticLabel: complete
          ? 'Mark ${task.title} pending'
          : 'Complete ${task.title}',
      onChanged: busy
          ? null
          : (_) => _toggle(
              context.read<TasksBloc>(),
              ScaffoldMessenger.of(context),
              complete ? TaskStatus.pending : TaskStatus.completed,
            ),
    );
    final priorityLabel = Text(
      '${enumLabel(task.priority)} priority',
      style: theme.textTheme.labelMedium?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w600,
      ),
    );
    final status = _CardBadge(
      background: statusBackground,
      child: Text(
        statusLabel,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          task.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            decoration: complete ? TextDecoration.lineThrough : null,
          ),
        ),
        if (task.description case final description?) ...[
          const SizedBox(height: 3),
          Text(
            description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 7),
        _CardBadge(
          background: colors.surfaceContainerHigh,
          child: priorityLabel,
        ),
      ],
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surfaceContainerLowest,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openTaskPage<void>(context, TaskDetailsPage(id: task.id)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 68,
                decoration: BoxDecoration(
                  color: const Color(0xff1b1b1b),
                  gradient: dark ? null : taskPeachGradient,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(
                  label: date.formatFullDate(task.dueDate),
                  excludeSemantics: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          date.formatDecimal(task.dueDate.day),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: dateForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        date
                            .formatShortMonthDay(task.dueDate)
                            .split(' ')
                            .first
                            .toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: dateForeground,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          date.formatYear(task.dueDate),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: dateForeground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 10, 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: details),
                      const SizedBox(width: 6),
                      Flexible(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              status,
                              if (overdue)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    'Overdue',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              checkbox,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardBadge extends StatelessWidget {
  const _CardBadge({required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      child: child,
    ),
  );
}
