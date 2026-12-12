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
  Future<List<Task>> list() => _withBox('load tasks', (box) async {
    return [
      for (final entry in box.toMap().entries)
        _decode(entry.key as int, entry.value),
    ];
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
        final record = Map.of(box.get(id)!)..['status'] = status.name;
        await box.put(id, record);
        return current.withStatus(status);
      });

  Future<T> _withBox<T>(String action, Future<T> Function(Box<Map>) run) async {
    try {
      return await run(await _source.open());
    } on TaskFailure {
      rethrow;
    } catch (error) {
      throw TaskFailure('Could not $action. Try again.', error);
    }
  }

  Task _read(Box<Map> box, int id) {
    final record = box.get(id);
    if (record == null) throw const TaskFailure('This task no longer exists.');
    return _decode(id, record);
  }

  Map<String, Object?> _encode(TaskDraft draft, TaskStatus status) => {
    'title': draft.title,
    'description': draft.description,
    'priority': draft.priority.name,
    'dueDate': calendarDateKey(draft.dueDate!),
    'status': status.name,
  };

  Task _decode(int id, Map record) => Task(
    id: id,
    title: record['title'] as String,
    description: record['description'] as String?,
    priority: TaskPriority.values.byName(record['priority'] as String),
    dueDate: DateTime.parse('${record['dueDate']}T00:00:00Z'),
    status: TaskStatus.values.byName(record['status'] as String),
  );
}
