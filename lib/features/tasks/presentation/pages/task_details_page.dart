// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/task.dart';
import '../bloc/tasks_bloc.dart';
import '../widgets/task_appearance.dart';
import '../widgets/task_widgets.dart';
import 'task_form_page.dart';

class TaskDetailsPage extends StatefulWidget {
  const TaskDetailsPage({super.key, required this.id});

  final int id;

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  bool _working = false;
  String? _error;
  TaskWrite Function()? _retry;

  Future<void> _write(TaskWrite Function() makeEvent) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
      _retry = null;
    });
    final event = makeEvent();
    final error = await dispatchTaskWrite(context, event);
    if (!mounted) return;
    setState(() {
      _working = false;
      _error = error;
      if (error != null) _retry = makeEvent;
    });
    if (event is TaskDeleted && error == null) Navigator.of(context).pop();
  }

  Future<void> _confirmDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dark = Theme.of(dialogContext).brightness == Brightness.dark;
        return AlertDialog(
          title: const Text('Delete task?'),
          content: Text('“${task.title}” will be permanently deleted.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              style: dark
                  ? TextButton.styleFrom(foregroundColor: Colors.white)
                  : null,
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: dark
                  ? FilledButton.styleFrom(
                      backgroundColor: taskPeach,
                      foregroundColor: taskOnPeach,
                    )
                  : null,
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (mounted && confirmed == true) {
      await _write(() => TaskDeleted(task.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TasksBloc>().state;
    final task = state.taskById(widget.id);
    final theme = Theme.of(context);
    final busy = _working || state.busy;
    return PopScope(
      canPop: !_working,
      child: Scaffold(
        body: TaskBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: taskPageMaxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context, task, busy),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                        children: [
                          if (busy) const LinearProgressIndicator(),
                          if (task == null)
                            if (!_working)
                              const TaskMessage(
                                icon: Icons.inbox_outlined,
                                title: 'This task is unavailable.',
                              ),
                          if (task != null) ...[
                            Card(
                              margin: EdgeInsets.zero,
                              elevation: 0,
                              color: theme.colorScheme.surfaceContainerLowest,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                                side: BorderSide(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SelectableText(
                                      task.title,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 16),
                                    TaskMetadata(task: task),
                                    if (task.description
                                        case final description?) ...[
                                      const SizedBox(height: 24),
                                      const Divider(),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Description',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 8),
                                      SelectableText(description),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (_error != null)
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _error!,
                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () {
                                            _write(_retry!);
                                          },
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: busy
                                      ? null
                                      : () => _write(
                                          () => TaskStatusChanged(
                                            task.id,
                                            task.status == TaskStatus.pending
                                                ? TaskStatus.completed
                                                : TaskStatus.pending,
                                          ),
                                        ),
                                  icon: Icon(
                                    task.status == TaskStatus.pending
                                        ? Icons.check_circle_outline
                                        : Icons.undo,
                                  ),
                                  label: Text(
                                    task.status == TaskStatus.pending
                                        ? 'Mark completed'
                                        : 'Mark pending',
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: busy
                                      ? null
                                      : () => _confirmDelete(task),
                                  style: TextButton.styleFrom(
                                    foregroundColor: theme.colorScheme.error,
                                  ),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Delete task'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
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

  Widget _buildHeader(BuildContext context, Task? task, bool busy) {
    final theme = Theme.of(context);
    final headerStyle = IconButton.styleFrom(
      foregroundColor: theme.colorScheme.onSurface,
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      minimumSize: const Size.square(48),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
      child: Row(
        children: [
          BackButton(style: headerStyle),
          Expanded(
            child: Text(
              'Task details',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Edit task',
            onPressed: busy || task == null
                ? null
                : () => openTaskPage<void>(context, TaskFormPage(task: task)),
            style: headerStyle,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }
}
