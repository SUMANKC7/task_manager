// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/entities/task.dart';
import '../bloc/tasks_bloc.dart';
import '../widgets/task_appearance.dart';
import '../widgets/task_widgets.dart';

class TaskFormPage extends StatefulWidget {
  const TaskFormPage({super.key, this.task, this.initialDueDate});

  final Task? task;
  final DateTime? initialDueDate;

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _form = GlobalKey<FormState>();
  final _dueDate = GlobalKey<FormFieldState<DateTime>>();
  late final _title = TextEditingController(text: widget.task?.title);
  late final _description = TextEditingController(
    text: widget.task?.description,
  );
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.medium;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    final draft = TaskDraft(
      title: _title.text,
      description: _description.text,
      priority: _priority,
      dueDate: _dueDate.currentState!.value,
    );
    final task = widget.task;
    final error = await dispatchTaskWrite(
      context,
      task == null ? TaskCreated(draft) : TaskEdited(task.id, draft),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
    if (error == null) Navigator.of(context).pop();
  }

  Future<void> _chooseDate(FormFieldState<DateTime> field) async {
    final date = await showDatePicker(
      context: field.context,
      initialDate: field.value ?? DateTime.now(),
      firstDate: firstTaskDate,
      lastDate: lastTaskDate,
    );
    if (field.mounted && date != null) field.didChange(date);
  }

  InputDecoration _fieldDecoration({required double radius, String? hint}) {
    final colors = Theme.of(context).colorScheme;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return InputDecoration(
      hintText: hint,
      fillColor: colors.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: shape,
      enabledBorder: shape.copyWith(borderSide: BorderSide.none),
      disabledBorder: shape.copyWith(borderSide: BorderSide.none),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.brightness == Brightness.dark
          ? theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                primary: taskPeach,
                onPrimary: taskOnPeach,
              ),
            )
          : theme,
      child: Builder(builder: _buildForm),
    );
  }

  Widget _buildForm(BuildContext context) {
    final editing = widget.task != null;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final headerStyle = IconButton.styleFrom(
      foregroundColor: colors.onSurface,
      backgroundColor: colors.surfaceContainerLowest,
      minimumSize: const Size.square(48),
    );
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        body: TaskBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: taskPageMaxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Close task form',
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: headerStyle,
                            icon: const Icon(Icons.close),
                          ),
                          Expanded(
                            child: Text(
                              editing ? 'Edit task' : 'Add New Task',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Save task',
                            onPressed: _saving ? null : _submit,
                            style: headerStyle,
                            icon: const Icon(Icons.check),
                          ),
                        ],
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 30, bottom: 12),
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _FieldLabel(
                                  title: 'Task Title',
                                  detail: 'Required',
                                ),
                                TextFormField(
                                  controller: _title,
                                  enabled: !_saving,
                                  textInputAction: TextInputAction.next,
                                  decoration: _fieldDecoration(
                                    radius: 30,
                                    hint: 'Enter a title',
                                  ),
                                  validator: TaskDraft.titleError,
                                ),
                                const SizedBox(height: 25),
                                const _FieldLabel(
                                  title: 'Description',
                                  detail: 'Optional',
                                ),
                                TextFormField(
                                  controller: _description,
                                  enabled: !_saving,
                                  minLines: 5,
                                  maxLines: 7,
                                  decoration: _fieldDecoration(
                                    radius: 19,
                                    hint: 'Add a description',
                                  ),
                                ),
                                const SizedBox(height: 25),
                                const _FieldLabel(
                                  title: 'Due Date',
                                  detail: 'Required',
                                ),
                                FormField<DateTime>(
                                  key: _dueDate,
                                  initialValue:
                                      widget.task?.dueDate ??
                                      widget.initialDueDate,
                                  validator: TaskDraft.dateError,
                                  builder: (field) => Material(
                                    color: colors.surfaceContainerLowest,
                                    borderRadius: BorderRadius.circular(30),
                                    child: InkWell(
                                      key: const ValueKey('choose-date'),
                                      borderRadius: BorderRadius.circular(30),
                                      onTap: _saving
                                          ? null
                                          : () => _chooseDate(field),
                                      child: InputDecorator(
                                        decoration: _fieldDecoration(radius: 30)
                                            .copyWith(
                                              filled: false,
                                              errorText: field.errorText,
                                              prefixIcon: const Icon(
                                                Icons.calendar_month_outlined,
                                                size: 19,
                                              ),
                                              suffixIcon: const Icon(
                                                Icons.expand_more,
                                                size: 18,
                                              ),
                                            ),
                                        child: Text(
                                          field.value == null
                                              ? 'Choose a date'
                                              : dueDateLabel(
                                                  context,
                                                  field.value!,
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 25),
                                const _FieldLabel(title: 'Priority'),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    const gap = 8.0;
                                    final width =
                                        (constraints.maxWidth - 2 * gap) / 3;
                                    final equalWidth =
                                        width >=
                                        MediaQuery.textScalerOf(context)
                                            .scale(105);
                                    return Wrap(
                                      spacing: gap,
                                      runSpacing: 6,
                                      children: [
                                        for (final priority
                                            in TaskPriority.values)
                                          SizedBox(
                                            width: equalWidth
                                                ? width.floorToDouble()
                                                : null,
                                            child: _PriorityOption(
                                              priority: priority,
                                              selected: _priority == priority,
                                              onSelected: _saving
                                                  ? null
                                                  : () => setState(
                                                      () =>
                                                          _priority = priority,
                                                    ),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            _error!,
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      FilledButton.icon(
                        key: const ValueKey('save-task'),
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(editing ? Icons.check : Icons.add),
                        label: Text(
                          _saving
                              ? 'Saving…'
                              : (editing ? 'Save changes' : 'Create Task'),
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 56),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.title, this.detail});

  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = this.detail;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (detail != null)
            Text(
              detail,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.priority,
    required this.selected,
    required this.onSelected,
  });

  final TaskPriority priority;
  final bool selected;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = priorityColors(context, priority);
    return ChoiceChip(
      label: Text(enumLabel(priority)),
      selected: selected,
      onSelected: onSelected == null ? null : (_) => onSelected!(),
      backgroundColor: colors.background,
      selectedColor: colors.background,
      checkmarkColor: colors.foreground,
      labelStyle: TextStyle(
        color: colors.foreground,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: colors.border, width: selected ? 1.5 : 1),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    );
  }
}
