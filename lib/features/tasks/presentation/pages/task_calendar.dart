import 'dart:ui' show PointerDeviceKind;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/entities/task.dart';
import '../bloc/tasks_state.dart';
import '../widgets/task_list_card.dart';
import '../widgets/task_widgets.dart';

class TaskCalendar extends StatefulWidget {
  const TaskCalendar({
    super.key,
    required this.state,
    required this.day,
    required this.onDay,
    required this.onHome,
    required this.onAdd,
    required this.onRefresh,
  });

  final TasksState state;
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onHome;
  final VoidCallback? onAdd;
  final Future<void> Function() onRefresh;

  @override
  State<TaskCalendar> createState() => _TaskCalendarState();
}

class _TaskCalendarState extends State<TaskCalendar> {
  static const _windowSize = 53;
  static final _firstMonday = firstTaskDate.subtract(
    Duration(days: firstTaskDate.weekday - 1),
  );
  static final _lastWeek = _weekIndex(lastTaskDate);

  TaskStatus? _status;
  late int _startWeek = _windowStart(_weekIndex(widget.day));
  late final _weeks = PageController(
    initialPage: _weekIndex(widget.day) - _startWeek,
    keepPage: false,
  );

  static int _weekIndex(DateTime date) =>
      calendarDay(date).difference(_firstMonday).inDays ~/ 7;

  static int _windowStart(int week) =>
      (week - _windowSize ~/ 2).clamp(0, _lastWeek - _windowSize + 1);

  @override
  void dispose() {
    _weeks.dispose();
    super.dispose();
  }

  void _showDay(DateTime date) {
    _showWeek(_weekIndex(date));
    widget.onDay(date);
  }

  void _showWeek(int week) {
    if (week < _startWeek || week >= _startWeek + _windowSize) {
      setState(() => _startWeek = _windowStart(week));
    }
    if (_weeks.hasClients) _weeks.jumpToPage(week - _startWeek);
  }

  bool _recenterAtEdge(ScrollEndNotification notification) {
    if (notification.depth != 0 || notification.metrics is! PageMetrics) {
      return false;
    }
    final page = (notification.metrics as PageMetrics).page?.round();
    if (page != 0 && page != _windowSize - 1) return false;
    final week = _startWeek + page!;
    final start = _windowStart(week);
    if (start == _startWeek) return false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_weeks.hasClients ||
          _weeks.page?.round() != page ||
          _startWeek + page != week) {
        return;
      }
      setState(() => _startWeek = start);
      _weeks.jumpToPage(week - start);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
    return false;
  }

  void _moveWeek(int amount) {
    final page = _weeks.hasClients ? _weeks.page?.round() : null;
    final week = (_startWeek + (page ?? _weeks.initialPage) + amount).clamp(
      0,
      _lastWeek,
    );
    final date = _firstMonday.add(
      Duration(days: week * 7 + widget.day.weekday - 1),
    );
    _showDay(date.isAfter(lastTaskDate) ? lastTaskDate : date);
  }

  Future<void> _pickDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: widget.day,
      firstDate: firstTaskDate,
      lastDate: lastTaskDate,
    );
    if (mounted && date != null) _showDay(calendarDay(date));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final today = calendarDay(DateTime.now());
    final selected = widget.day;
    final textScaler = MediaQuery.textScalerOf(context);
    final scrollBehavior = ScrollConfiguration.of(context);
    final (:tasks, :dueDays) = widget.state.calendar(selected, _status);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: CustomScrollView(
        key: const PageStorageKey('calendar'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Back to Home',
                        onPressed: widget.onHome,
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surfaceContainerLowest,
                          foregroundColor: colors.onSurface,
                        ),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(localizations.formatMediumDate(selected)),
                      ),
                      PopupMenuButton<int>(
                        tooltip: 'Calendar options',
                        icon: const Icon(Icons.more_horiz),
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surfaceContainerLowest,
                        ),
                        onSelected: (value) {
                          if (value == 0) {
                            _showDay(today);
                          } else {
                            _moveWeek(value);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: -1,
                            child: Text('Previous week'),
                          ),
                          PopupMenuItem(value: 0, child: Text('Today')),
                          PopupMenuItem(value: 1, child: Text('Next week')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: 'Task\n',
                            children: const [
                              TextSpan(
                                text: 'Schedule',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            height: 1.05,
                            letterSpacing: -.8,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _pickDay,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 19,
                        ),
                        label: const Text('Calendar'),
                        style: TextButton.styleFrom(
                          backgroundColor: colors.surfaceContainerLowest,
                          foregroundColor: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 18)),
          SliverLayoutBuilder(
            builder: (context, constraints) => PinnedHeaderSliver(
              child: ColoredBox(
                color: constraints.scrollOffset == 0
                    ? Colors.transparent
                    : theme.brightness == Brightness.light
                    ? Colors.white
                    : colors.surface,
                child: SizedBox(
                  height: 64 + textScaler.scale(10) + textScaler.scale(14),
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: _recenterAtEdge,
                    child: PageView.builder(
                      controller: _weeks,
                      itemCount: _windowSize,
                      scrollBehavior: scrollBehavior.copyWith(
                        dragDevices: {
                          ...scrollBehavior.dragDevices,
                          PointerDeviceKind.mouse,
                        },
                      ),
                      itemBuilder: (context, index) {
                        final monday = _firstMonday.add(
                          Duration(days: (_startWeek + index) * 7),
                        );
                        final week = List.generate(
                          7,
                          (offset) => monday.add(Duration(days: offset)),
                        );
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Row(
                            children: [
                              for (final (offset, date) in week.indexed) ...[
                                if (offset > 0) const SizedBox(width: 5),
                                Expanded(
                                  child: _WeekDay(
                                    date: date,
                                    selected: date == selected,
                                    hasTasks: dueDays.contains(date),
                                    onPressed: widget.onDay,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final status in <TaskStatus?>[
                        null,
                        ...TaskStatus.values,
                      ])
                        ChoiceChip(
                          showCheckmark: false,
                          selected: _status == status,
                          backgroundColor: colors.surfaceContainerLowest,
                          selectedColor: colors.onSurface,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          label: Text(
                            status == null ? 'All' : enumLabel(status),
                          ),
                          labelStyle: TextStyle(
                            color: _status == status
                                ? colors.surface
                                : colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setState(() => _status = status),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        localizations.formatFullDate(selected),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${selected == today ? 'Today · ' : ''}${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (widget.state.busy) const LinearProgressIndicator(),
                  TaskLoadNotice(
                    state: widget.state,
                    onRetry: widget.onRefresh,
                  ),
                  if (widget.state.phase == TasksPhase.failed)
                    TaskMessage(
                      icon: Icons.error_outline,
                      title: widget.state.loadError!,
                      action: OutlinedButton(
                        onPressed: widget.onRefresh,
                        child: const Text('Retry'),
                      ),
                    )
                  else if (widget.state.phase == TasksPhase.ready &&
                      tasks.isEmpty)
                    EmptyTasksMessage(
                      title:
                          widget.state.saved.isEmpty &&
                              widget.state.unreadableCount > 0
                          ? 'No readable tasks'
                          : 'No matching tasks for this day',
                      onAdd: widget.onAdd,
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            sliver: SliverList.builder(
              itemCount: tasks.length,
              itemBuilder: (context, index) => TaskListCard(
                key: ValueKey(tasks[index].id),
                task: tasks[index],
                busy: widget.state.busy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.date,
    required this.selected,
    required this.hasTasks,
    required this.onPressed,
  });

  final DateTime date;
  final bool selected;
  final bool hasTasks;
  final ValueChanged<DateTime> onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final fullDate = localizations.formatFullDate(date);
    final weekday = fullDate.split(',').first;
    final enabled =
        !date.isBefore(firstTaskDate) && !date.isAfter(lastTaskDate);
    return Semantics(
      key: ValueKey('calendar-day-${calendarDateKey(date)}'),
      label: fullDate,
      selected: selected,
      button: true,
      enabled: enabled,
      onTap: enabled ? () => onPressed(date) : null,
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          onTap: enabled ? () => onPressed(date) : null,
          borderRadius: BorderRadius.circular(40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  weekday.length >= 3 ? weekday.substring(0, 3) : weekday,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 32,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? colors.onSurface
                        : colors.surfaceContainerHigh,
                  ),
                  child: Text(
                    localizations.formatDecimal(date.day),
                    style: TextStyle(
                      color: selected ? colors.surface : colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasTasks
                        ? colors.onSurfaceVariant
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
