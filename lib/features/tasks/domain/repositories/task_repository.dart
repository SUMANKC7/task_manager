import '../entities/task.dart';

typedef TaskLoadResult = ({List<Task> tasks, int unreadableCount});

abstract interface class TaskRepository {
  Future<TaskLoadResult> list();
  Future<Task> create(TaskDraft draft);
  Future<Task> edit(int id, TaskDraft draft);
  Future<void> delete(int id);
  Future<Task> setStatus(int id, TaskStatus status);
}

class TaskFailure implements Exception {
  const TaskFailure(this.message, [this.cause]);

  final String message;
  final Object? cause;
}
