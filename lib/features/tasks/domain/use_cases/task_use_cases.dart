import '../entities/task.dart';
import '../repositories/task_repository.dart';

class TaskUseCases {
  const TaskUseCases(this._repository);

  final TaskRepository _repository;

  Future<TaskLoadResult> list() => _repository.list();
  Future<Task> create(TaskDraft draft) => _repository.create(_validate(draft));
  Future<Task> edit(int id, TaskDraft draft) =>
      _repository.edit(id, _validate(draft));
  Future<void> delete(int id) => _repository.delete(id);
  Future<Task> setStatus(int id, TaskStatus status) =>
      _repository.setStatus(id, status);

  TaskDraft _validate(TaskDraft draft) {
    final error =
        TaskDraft.titleError(draft.title) ?? TaskDraft.dateError(draft.dueDate);
    if (error != null) throw TaskFailure(error);
    final description = draft.description?.trim();
    return TaskDraft(
      title: draft.title.trim(),
      description: description == '' ? null : description,
      priority: draft.priority,
      dueDate: calendarDay(draft.dueDate!),
    );
  }
}
