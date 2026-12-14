import '../../domain/entities/task.dart';

enum TasksPhase { initial, loading, ready, failed }

enum TaskSort { dueDate, priority }

typedef TaskQuery = ({
  String search,
  TaskStatus? status,
  TaskPriority? priority,
  TaskSort sort,
});

class TasksState {
  const TasksState({
    this.phase = TasksPhase.initial,
    this.saved = const [],
    this.query = (
      search: '',
      status: null,
      priority: null,
      sort: TaskSort.dueDate,
    ),
    this.limit = pageSize,
    this.busy = false,
    this.loadError,
    this.unreadableCount = 0,
  });

  static const pageSize = 20;
  final TasksPhase phase;
  final List<Task> saved;
  final TaskQuery query;
  final int limit;
  final bool busy;
  final String? loadError;
  final int unreadableCount;

  int get completed =>
      saved.where((task) => task.status == TaskStatus.completed).length;
  int get pending => saved.length - completed;

  Task? taskById(int id) {
    for (final task in saved) {
      if (task.id == id) return task;
    }
    return null;
  }

  ({List<Task> tasks, Set<DateTime> dueDays}) calendar(
    DateTime day,
    TaskStatus? status,
  ) {
    final dueDays = <DateTime>{};
    final tasks = <Task>[];
    for (final task in saved) {
      dueDays.add(task.dueDate);
      if (task.dueDate == day && (status == null || task.status == status)) {
        tasks.add(task);
      }
    }
    tasks.sort((a, b) => a.id.compareTo(b.id));
    return (tasks: tasks, dueDays: dueDays);
  }

  ({List<Task> tasks, bool hasMore}) get page {
    final search = query.search.trim().toLowerCase();
    final matches =
        saved
            .where(
              (task) =>
                  task.title.toLowerCase().contains(search) &&
                  (query.status == null || task.status == query.status) &&
                  (query.priority == null || task.priority == query.priority),
            )
            .toList()
          ..sort(_compare);
    return (
      tasks: matches.take(limit).toList(),
      hasMore: matches.length > limit,
    );
  }

  int _compare(Task a, Task b) {
    if (query.sort == TaskSort.priority) {
      final byPriority = b.priority.index.compareTo(a.priority.index);
      if (byPriority != 0) return byPriority;
    }
    final byDate = a.dueDate.compareTo(b.dueDate);
    return byDate == 0 ? a.id.compareTo(b.id) : byDate;
  }

  TasksState copyWith({
    TasksPhase? phase,
    List<Task>? saved,
    TaskQuery? query,
    int? limit,
    bool? busy,
    String? loadError,
    bool clearLoadError = false,
    int? unreadableCount,
  }) => TasksState(
    phase: phase ?? this.phase,
    saved: saved == null ? this.saved : List.unmodifiable(saved),
    query: query ?? this.query,
    limit: limit ?? this.limit,
    busy: busy ?? this.busy,
    loadError: clearLoadError ? null : loadError ?? this.loadError,
    unreadableCount: unreadableCount ?? this.unreadableCount,
  );
}
