// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/task.dart';
import '../bloc/tasks_bloc.dart';
import '../bloc/tasks_state.dart';
import 'task_appearance.dart';

String enumLabel(Enum value) =>
    '${value.name[0].toUpperCase()}${value.name.substring(1)}';

String dueDateLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortDate(date);

Future<T?> openTaskPage<T>(BuildContext context, Widget page) {
  final bloc = context.read<TasksBloc>();
  return Navigator.of(context).push<T>(
    MaterialPageRoute(
      builder: (_) => BlocProvider.value(value: bloc, child: page),
    ),
  );
}

Future<String?> dispatchTaskWrite(BuildContext context, TaskWrite event) {
  context.read<TasksBloc>().add(event);
  return event.error;
}

class TaskMetadata extends StatelessWidget {
  const TaskMetadata({super.key, required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final overdue = task.isOverdue(DateTime.now());
    final completed = task.status == TaskStatus.completed;
    final priority = switch (task.priority) {
      TaskPriority.high => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      TaskPriority.medium => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      TaskPriority.low => (
        colors.surfaceContainerHigh,
        colors.onSurfaceVariant,
      ),
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Badge(
          label: '${enumLabel(task.priority)} priority',
          background: priority.$1,
          foreground: priority.$2,
        ),
        _Badge(
          label: enumLabel(task.status),
          background: completed
              ? colors.primaryContainer
              : colors.surfaceContainerHigh,
          foreground: completed
              ? colors.onPrimaryContainer
              : colors.onSurfaceVariant,
        ),
        _Badge(
          label: dueDateLabel(context, task.dueDate),
          background: overdue
              ? colors.errorContainer
              : colors.surfaceContainerHigh,
          foreground: overdue
              ? colors.onErrorContainer
              : colors.onSurfaceVariant,
        ),
        if (overdue)
          Text(
            'Overdue',
            style: TextStyle(color: colors.error, fontWeight: FontWeight.w700),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    ),
  );
}

class TaskMessage extends StatelessWidget {
  const TaskMessage({
    super.key,
    required this.icon,
    required this.title,
    this.action,
  });

  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 34, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}

class TaskLoadNotice extends StatelessWidget {
  const TaskLoadNotice({super.key, required this.state, required this.onRetry});

  final TasksState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.phase != TasksPhase.ready) return const SizedBox.shrink();
    final count = state.unreadableCount;
    final messages = [
      ?state.loadError,
      if (count == 1)
        'One saved task could not be read. Its data is still stored.',
      if (count > 1)
        '$count saved tasks could not be read. Their data is still stored.',
    ];
    if (messages.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                messages.join('\n'),
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
          ),
          TextButton(
            onPressed: state.busy ? null : onRetry,
            style: TextButton.styleFrom(
              foregroundColor: colors.onErrorContainer,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class EmptyTasksMessage extends StatelessWidget {
  const EmptyTasksMessage({
    super.key,
    required this.title,
    this.onAdd,
    this.showAddButton = true,
  });

  final String title;
  final VoidCallback? onAdd;
  final bool showAddButton;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/no_task.png',
            width: 180,
            height: 127,
            fit: BoxFit.contain,
            cacheWidth: 540,
            excludeFromSemantics: true,
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (showAddButton) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: taskPeach,
                foregroundColor: taskOnPeach,
              ),
              child: const Text('Add Task'),
            ),
          ],
        ],
      ),
    ),
  );
}
