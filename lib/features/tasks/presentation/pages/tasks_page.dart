// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/presentation/bloc/theme_bloc.dart';
import '../../domain/entities/task.dart';
import 'task_calendar.dart';
import '../widgets/task_appearance.dart';
import '../widgets/task_bottom_bar.dart';
import '../widgets/task_list_card.dart';
import 'task_form_page.dart';
import '../widgets/task_widgets.dart';
import '../bloc/tasks_bloc.dart';
import '../bloc/tasks_state.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  bool _calendar = false;
  DateTime _day = calendarDay(DateTime.now());
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showCalendar(bool show) {
    FocusScope.of(context).unfocus();
    setState(() => _calendar = show);
  }

  void _addTask() {
    openTaskPage<void>(
      context,
      TaskFormPage(initialDueDate: _calendar ? _day : null),
    );
  }

  Future<void> _refresh(BuildContext context) {
    final event = TasksRefreshed();
    context.read<TasksBloc>().add(event);
    return event.done;
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<ThemeBloc, ThemeState>(
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.error!)));
          }
        },
      ),
      BlocListener<TasksBloc, TasksState>(
        listenWhen: (previous, current) =>
            current.phase == TasksPhase.ready &&
            current.loadError != null &&
            previous.loadError != current.loadError,
        listener: (context, state) =>
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.loadError!),
                action: SnackBarAction(
                  label: 'Retry',
                  onPressed: () => _refresh(context),
                ),
              ),
            ),
      ),
    ],
    child: BlocBuilder<TasksBloc, TasksState>(builder: _buildPage),
  );

  Widget _buildPage(BuildContext context, TasksState state) {
    final add = state.phase == TasksPhase.ready && !state.busy
        ? _addTask
        : null;
    return Scaffold(
      backgroundColor:
          _calendar && Theme.of(context).brightness == Brightness.light
          ? Colors.white
          : null,
      bottomNavigationBar: TaskBottomBar(
        calendarSelected: _calendar,
        onHome: () => _showCalendar(false),
        onAdd: add,
        onCalendar: () => _showCalendar(true),
      ),
      body: TaskBackdrop(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 530),
              child: IndexedStack(
                index: _calendar ? 1 : 0,
                children: [
                  _buildHome(context, state, onAdd: add),
                  TaskCalendar(
                    state: state,
                    day: _day,
                    onDay: (day) => setState(() => _day = day),
                    onHome: () => _showCalendar(false),
                    onAdd: add,
                    onRefresh: () => _refresh(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHome(
    BuildContext context,
    TasksState state, {
    required VoidCallback? onAdd,
  }) {
    final bloc = context.read<TasksBloc>();
    final page = state.page;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollUpdateNotification &&
            notification.metrics.extentAfter < 280 &&
            page.hasMore) {
          bloc.add(MoreTasksRequested(state.limit, state.query));
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: CustomScrollView(
          key: const PageStorageKey('home'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            'Let’s Make Today Productive',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  height: 1.06,
                                  letterSpacing: -1,
                                ),
                          ),
                        ),
                        const _ThemeToggle(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _Overview(state: state),
                    if (state.phase == TasksPhase.ready) ...[
                      const SizedBox(height: 12),
                      _TaskControls(state: state, search: _search),
                      const SizedBox(height: 9),
                    ],
                    if (state.busy) const LinearProgressIndicator(),
                    if (state.phase == TasksPhase.failed)
                      TaskMessage(
                        icon: Icons.error_outline,
                        title: state.loadError!,
                        action: OutlinedButton(
                          onPressed: () => _refresh(context),
                          child: const Text('Retry'),
                        ),
                      )
                    else if (state.phase == TasksPhase.ready &&
                        page.tasks.isEmpty)
                      if (state.saved.isEmpty)
                        EmptyTasksMessage(title: 'No tasks yet', onAdd: onAdd)
                      else
                        const EmptyTasksMessage(
                          title: 'No matching tasks',
                          showAddButton: false,
                        ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverList.builder(
                itemCount: page.tasks.length,
                itemBuilder: (context, index) => TaskListCard(
                  key: ValueKey(page.tasks[index].id),
                  task: page.tasks[index],
                  busy: state.busy,
                ),
              ),
            ),
            if (page.hasMore)
              SliverToBoxAdapter(
                child: Center(
                  child: TextButton(
                    onPressed: () =>
                        bloc.add(MoreTasksRequested(state.limit, state.query)),
                    child: const Text('Load more'),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
          ],
        ),
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final dark = context.select((ThemeBloc bloc) => bloc.state.mode.isDark);
    return IconButton(
      tooltip: dark ? 'Switch to light mode' : 'Switch to dark mode',
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => context.read<ThemeBloc>().add(
        ThemeSelected(dark ? ThemeMode.light : ThemeMode.dark),
      ),
    );
  }
}

const _overviewBorder = Color(0xff4a4a4a);

class _Overview extends StatelessWidget {
  const _Overview({required this.state});

  final TasksState state;

  @override
  Widget build(BuildContext context) {
    final total = state.saved.length;
    final progress = total == 0 ? 0.0 : state.completed / total;
    final percent = '${(progress * 100).round()}%';
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _overviewBorder),
        gradient: taskCharcoalGradient,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Task Progress',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
            if (state.phase == TasksPhase.ready) ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 8,
                                    strokeCap: StrokeCap.round,
                                    strokeAlign: CircularProgressIndicator
                                        .strokeAlignInside,
                                    trackGap: 0,
                                    color: const Color(0xffa4f77c),
                                    backgroundColor: Colors.transparent,
                                    semanticsLabel: 'Tasks completed',
                                    semanticsValue: percent,
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        percent,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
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
                  Container(
                    height: 104,
                    width: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: _overviewBorder,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _Count(
                          icon: Icons.list,
                          label: 'Total tasks',
                          value: total,
                        ),
                        _Count(
                          icon: Icons.check,
                          label: 'Completed',
                          value: state.completed,
                        ),
                        _Count(
                          icon: Icons.schedule,
                          label: 'Pending',
                          value: state.pending,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Row(
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            color: _overviewBorder,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, size: 15, color: Colors.white),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Color(0xffc5c5c5), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TaskControls extends StatelessWidget {
  const _TaskControls({required this.state, required this.search});

  final TasksState state;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TasksBloc>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = state.query;
    final total = state.saved.length;
    final dark = theme.brightness == Brightness.dark;
    final filterActive =
        query.priority != null || query.sort != TaskSort.dueDate;
    final filterBackground = filterActive
        ? taskPeach
        : dark
        ? colors.surfaceContainerHigh
        : taskLightPeach;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'All Tasks',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '$total ${total == 1 ? 'task' : 'tasks'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 7,
          runSpacing: 3,
          children: [
            for (final (status, label, count) in [
              (null, 'All', total),
              (TaskStatus.pending, 'Pending', state.pending),
              (TaskStatus.completed, 'Completed', state.completed),
            ])
              _StatusFilter(
                count: count,
                label: label,
                selected: query.status == status,
                onSelected: (_) => bloc.add(TasksStatusFiltered(status)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Material(
                color: dark
                    ? colors.surfaceContainerHigh
                    : colors.surfaceContainerLowest,
                elevation: 4,
                shadowColor: Colors.black38,
                shape: const StadiumBorder(),
                child: TextField(
                  controller: search,
                  decoration: InputDecoration(
                    hintText: 'Search tasks...',
                    hintStyle: TextStyle(color: colors.onSurfaceVariant),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: false,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (text) => bloc.add(TasksSearched(text)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<({TaskPriority? priority, TaskSort? sort})>(
              tooltip: 'Filter and sort tasks',
              icon: const Icon(Icons.filter_alt_outlined, size: 22),
              style: IconButton.styleFrom(
                backgroundColor: filterBackground,
                foregroundColor: filterActive || !dark
                    ? taskOnPeach
                    : colors.onSurface,
              ),
              onSelected: (option) {
                if (option.sort case final sort?) {
                  bloc.add(TasksSorted(sort));
                } else {
                  bloc.add(TasksPriorityFiltered(option.priority));
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  enabled: false,
                  child: Text('Filter by priority'),
                ),
                for (final priority in [null, ...TaskPriority.values])
                  CheckedPopupMenuItem(
                    value: (priority: priority, sort: null),
                    checked: query.priority == priority,
                    child: Text(
                      priority == null ? 'All priorities' : enumLabel(priority),
                    ),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem(enabled: false, child: Text('Sort by')),
                for (final sort in TaskSort.values)
                  CheckedPopupMenuItem(
                    value: (priority: null, sort: sort),
                    checked: query.sort == sort,
                    child: Text(
                      sort == TaskSort.dueDate ? 'Due date' : 'Priority',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({
    required this.count,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final int count;
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final foreground = selected || !dark
        ? const Color(0xff4a4548)
        : colors.onSurfaceVariant;

    return ChoiceChip(
      showCheckmark: false,
      selected: selected,
      backgroundColor: colors.surfaceContainerLowest,
      selectedColor: taskPeach,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: selected ? taskLightPeach : colors.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Text('$count', style: TextStyle(color: foreground)),
          ),
          const SizedBox(width: 5),
          Text(label),
        ],
      ),
      labelStyle: TextStyle(
        color: foreground,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      onSelected: onSelected,
    );
  }
}
