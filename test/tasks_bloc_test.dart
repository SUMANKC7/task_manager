import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_management_application/features/tasks/domain/entities/task.dart';
import 'package:task_management_application/features/tasks/domain/repositories/task_repository.dart';
import 'package:task_management_application/features/tasks/domain/use_cases/task_use_cases.dart';
import 'package:task_management_application/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:task_management_application/features/tasks/presentation/bloc/tasks_state.dart';

class _Repository extends Mock implements TaskRepository {}

Task _task(
  int id,
  String title, {
  int day = 14,
  TaskPriority priority = TaskPriority.medium,
  TaskStatus status = TaskStatus.pending,
}) => Task(
  id: id,
  title: title,
  dueDate: DateTime(2026, 12, day),
  priority: priority,
  status: status,
);

Future<TasksState> _send(
  TasksBloc bloc,
  TasksEvent event, [
  bool Function(TasksState)? where,
]) {
  final next = bloc.stream.firstWhere(where ?? (_) => true);
  bloc.add(event);
  return next;
}

List<int> _ids(TasksState state) =>
    state.page.tasks.map((task) => task.id).toList();

void main() {
  late _Repository repository;
  late TasksBloc bloc;
  final report = _task(
    1,
    'Quarterly report',
    priority: TaskPriority.high,
    day: 17,
  );
  final audit = _task(
    2,
    'Audit',
    priority: TaskPriority.low,
    day: 13,
    status: TaskStatus.completed,
  );
  final draft = TaskDraft(
    title: 'Quarterly report',
    dueDate: report.dueDate,
    priority: report.priority,
  );

  setUpAll(() => registerFallbackValue(const TaskDraft(title: 'Fallback')));

  setUp(() {
    repository = _Repository();
    when(repository.list)
        .thenAnswer((_) async => (tasks: [report, audit], unreadableCount: 0));
    bloc = TasksBloc(TaskUseCases(repository));
  });

  tearDown(() => bloc.close());

  Future<TasksState> load() =>
      _send(bloc, const TasksLoaded(), (state) => !state.busy);

  test('starts without a loaded list', () {
    expect(bloc.state.phase, TasksPhase.initial);
    expect(bloc.state.saved, isEmpty);
  });

  test('loads tasks and derives totals from storage', () async {
    final states = expectLater(
      bloc.stream.map((state) => state.phase),
      emitsInOrder([TasksPhase.loading, TasksPhase.ready]),
    );
    final loaded = await load();
    await states;
    expect(_ids(loaded), [2, 1]);
    expect(loaded.pending, 1);
    expect(loaded.completed, 1);
  });

  test('handles initial load failure and retries', () async {
    when(repository.list).thenThrow(const TaskFailure('Try again'));
    final failed = await load();
    expect(failed.phase, TasksPhase.failed);
    expect(failed.loadError, 'Try again');
    when(repository.list)
        .thenAnswer((_) async => (tasks: [report], unreadableCount: 0));
    final retry = TasksRefreshed();
    bloc.add(retry);
    await retry.done;
    expect(_ids(bloc.state), [1]);
  });

  test('adds the saved task to the list', () async {
    when(repository.list)
        .thenAnswer((_) async => (tasks: <Task>[], unreadableCount: 0));
    when(() => repository.create(any())).thenAnswer((_) async => report);
    await load();
    final event = TaskCreated(draft);
    bloc.add(event);
    expect(await event.error, isNull);
    expect(_ids(bloc.state), [1]);
  });

  test('edits the existing task', () async {
    final edited = _task(1, 'Revised report');
    when(() => repository.edit(1, any())).thenAnswer((_) async => edited);
    await load();
    final event = TaskEdited(
      1,
      TaskDraft(title: edited.title, dueDate: edited.dueDate),
    );
    bloc.add(event);
    expect(await event.error, isNull);
    expect(bloc.state.taskById(1)?.title, 'Revised report');
  });

  test('deletes a saved task', () async {
    when(() => repository.delete(1)).thenAnswer((_) async {});
    await load();
    final event = TaskDeleted(1);
    bloc.add(event);
    expect(await event.error, isNull);
    expect(_ids(bloc.state), [2]);
  });

  test('filters by status without changing the totals', () async {
    await load();
    final state = await _send(
      bloc,
      const TasksStatusFiltered(TaskStatus.pending),
    );
    expect(_ids(state), [1]);
    expect(state.completed, 1);
    expect(_ids(await _send(bloc, const TasksStatusFiltered(null))), [2, 1]);
  });

  test('filters by priority', () async {
    await load();
    expect(
      _ids(await _send(bloc, const TasksPriorityFiltered(TaskPriority.low))),
      [2],
    );
  });

  test('searches for a trimmed, case-insensitive title substring', () async {
    await load();
    expect(_ids(await _send(bloc, const TasksSearched('  REPORT '))), [1]);
  });

  test('combines title search and both filters', () async {
    await load();
    await _send(bloc, const TasksSearched('report'));
    await _send(bloc, const TasksPriorityFiltered(TaskPriority.high));
    expect(
      _ids(await _send(bloc, const TasksStatusFiltered(TaskStatus.pending))),
      [1],
    );
    expect(
      _ids(await _send(bloc, const TasksStatusFiltered(TaskStatus.completed))),
      isEmpty,
    );
  });

  test('marks a task completed and returns it to pending', () async {
    when(() => repository.setStatus(1, TaskStatus.completed))
        .thenAnswer((_) async => report.withStatus(TaskStatus.completed));
    when(() => repository.setStatus(1, TaskStatus.pending))
        .thenAnswer((_) async => report);
    await load();
    for (final status in [TaskStatus.completed, TaskStatus.pending]) {
      final event = TaskStatusChanged(1, status);
      bloc.add(event);
      expect(await event.error, isNull);
      expect(bloc.state.taskById(1)?.status, status);
    }
  });

  test(
    'sorts by due date or priority, with dates and IDs breaking ties',
    () async {
      when(repository.list).thenAnswer(
        (_) async => (
          tasks: [
            report,
            audit,
            _task(4, 'C', priority: TaskPriority.high),
            _task(3, 'B', priority: TaskPriority.high),
          ],
          unreadableCount: 0,
        ),
      );
      expect(_ids(await load()), [2, 3, 4, 1]);
      expect(_ids(await _send(bloc, const TasksSorted(TaskSort.priority))), [
        3,
        4,
        1,
        2,
      ]);
    },
  );

  test('paginates after filtering and resets when the sort changes', () async {
    when(repository.list).thenAnswer(
      (_) async => (
        tasks: [
          for (var i = 0; i < 45; i++)
            _task(
              i,
              'Task $i',
              priority: i.isEven ? TaskPriority.high : TaskPriority.low,
            ),
        ],
        unreadableCount: 0,
      ),
    );
    await load();
    final first = await _send(
      bloc,
      const TasksPriorityFiltered(TaskPriority.low),
    );
    expect(_ids(first), [for (var i = 1; i < 40; i += 2) i]);
    expect(first.page.hasMore, isTrue);
    final second = await _send(
      bloc,
      MoreTasksRequested(first.limit, first.query),
    );
    expect(_ids(second).length, 22);
    expect(second.page.hasMore, isFalse);
    expect(
      _ids(await _send(bloc, const TasksSorted(TaskSort.priority))).length,
      20,
    );
  });

  test('retains the saved list after a failed write', () async {
    when(() => repository.delete(1))
        .thenThrow(const TaskFailure('Retry delete'));
    await load();
    final event = TaskDeleted(1);
    bloc.add(event);
    expect(await event.error, 'Retry delete');
    expect(_ids(bloc.state), [2, 1]);
    expect(bloc.state.busy, isFalse);
  });

  test('refresh waits for writes and preserves the query', () async {
    final write = Completer<void>();
    when(() => repository.delete(2)).thenAnswer((_) => write.future);
    await load();
    await _send(bloc, const TasksSearched('report'));
    await _send(bloc, const TasksStatusFiltered(TaskStatus.pending));
    await _send(bloc, const TasksPriorityFiltered(TaskPriority.high));
    await _send(bloc, const TasksSorted(TaskSort.priority));
    final query = bloc.state.query;
    final deleted = TaskDeleted(2);
    final refreshed = TasksRefreshed();
    await _send(bloc, deleted, (state) => state.busy);
    bloc.add(refreshed);
    verify(repository.list).called(1);
    when(repository.list)
        .thenAnswer((_) async => (tasks: [report], unreadableCount: 0));
    write.complete();
    await refreshed.done;
    expect(bloc.state.query, query);
    expect(_ids(bloc.state), [1]);
    verify(repository.list).called(1);
  });

  test(
    'overdue means pending and strictly before the current calendar day',
    () {
      final now = DateTime(2026, 12, 14, 23, 59);
      expect(_task(3, 'Yesterday', day: 13).isOverdue(now), isTrue);
      expect(_task(4, 'Today').isOverdue(now), isFalse);
      expect(_task(5, 'Tomorrow', day: 15).isOverdue(now), isFalse);
      expect(audit.isOverdue(now), isFalse);
    },
  );
}
