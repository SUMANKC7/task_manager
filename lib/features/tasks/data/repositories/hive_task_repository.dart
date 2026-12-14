import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/task.dart';
import '../../domain/repositories/task_repository.dart';
import '../data_sources/task_local_data_source.dart';

@LazySingleton(as: TaskRepository)
class HiveTaskRepository implements TaskRepository {
  const HiveTaskRepository(this._source);

  final TaskLocalDataSource _source;

  @override
  Future<TaskLoadResult> list() => _withBox('load tasks', (box) async {
    final tasks = <Task>[];
    var unreadableCount = 0;
    for (final entry in box.toMap().entries) {
      try {
        tasks.add(_decode(entry.key, entry.value));
      } on FormatException {
        unreadableCount++;
      }
    }
    return (tasks: tasks, unreadableCount: unreadableCount);
  });

  @override
  Future<Task> create(TaskDraft draft) =>
      _withBox('create the task', (box) async {
        final record = _encode(draft, TaskStatus.pending);
        final id = await box.add(record);
        return _decode(id, record);
      });

  @override
  Future<Task> edit(int id, TaskDraft draft) =>
      _withBox('save the task', (box) async {
        final current = _read(box, id);
        final record = _encode(draft, current.status);
        await box.put(id, record);
        return _decode(id, record);
      });

  @override
  Future<void> delete(int id) =>
      _withBox('delete the task', (box) => box.delete(id));

  @override
  Future<Task> setStatus(int id, TaskStatus status) =>
      _withBox('change the task status', (box) async {
        final current = _read(box, id);
        final record = Map.of(box.get(id) as Map)..['status'] = status.name;
        await box.put(id, record);
        return current.withStatus(status);
      });

  Future<T> _withBox<T>(
    String action,
    Future<T> Function(Box<dynamic>) run,
  ) async {
    try {
      return await run(await _source.open());
    } on TaskFailure {
      rethrow;
    } catch (error) {
      throw TaskFailure('Could not $action. Try again.', error);
    }
  }

  Task _read(Box<dynamic> box, int id) {
    final record = box.get(id);
    if (record == null) throw const TaskFailure('This task no longer exists.');
    return _decode(id, record);
  }

  Map<String, Object?> _encode(TaskDraft draft, TaskStatus status) {
    final error =
        TaskDraft.titleError(draft.title) ?? TaskDraft.dateError(draft.dueDate);
    if (error != null) throw TaskFailure(error);
    return {
      'title': draft.title,
      'description': draft.description,
      'priority': draft.priority.name,
      'dueDate': calendarDateKey(draft.dueDate!),
      'status': status.name,
    };
  }

  Task _decode(Object? id, Object? record) {
    if (id is! int || id < 0 || record is! Map) {
      throw const FormatException('Invalid task record.');
    }
    final title = record['title'];
    final description = record['description'];
    final dateKey = record['dueDate'];
    final date = dateKey is String
        ? DateTime.tryParse('${dateKey}T00:00:00Z')
        : null;
    final priority = _priorities[record['priority']];
    final status = _statuses[record['status']];
    if (title is! String ||
        TaskDraft.titleError(title) != null ||
        (description != null && description is! String) ||
        date == null ||
        calendarDateKey(date) != dateKey ||
        TaskDraft.dateError(date) != null ||
        priority == null ||
        status == null) {
      throw const FormatException('Invalid task fields.');
    }
    return Task(
      id: id,
      title: title,
      description: description as String?,
      priority: priority,
      dueDate: date,
      status: status,
    );
  }

  static final _priorities = TaskPriority.values.asNameMap();
  static final _statuses = TaskStatus.values.asNameMap();
}
