import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:task_management_application/features/tasks/domain/entities/task.dart';
import 'package:task_management_application/features/tasks/domain/repositories/task_repository.dart';
import 'package:task_management_application/features/tasks/domain/use_cases/task_use_cases.dart';
import 'package:task_management_application/features/tasks/presentation/bloc/tasks_state.dart';

sealed class TasksEvent {
  const TasksEvent();
}

final class TasksLoaded extends TasksEvent {
  const TasksLoaded();
}

final class TasksRefreshed extends TasksEvent {
  final _done = Completer<void>();
  Future<void> get done => _done.future;
}

sealed class TaskWrite extends TasksEvent {
  final _result = Completer<String?>();
  Future<String?> get error => _result.future;
}

final class TaskCreated extends TaskWrite {
  TaskCreated(this.draft);
  final TaskDraft draft;
}

final class TaskEdited extends TaskWrite {
  TaskEdited(this.id, this.draft);
  final int id;
  final TaskDraft draft;
}

final class TaskDeleted extends TaskWrite {
  TaskDeleted(this.id);
  final int id;
}

final class TaskStatusChanged extends TaskWrite {
  TaskStatusChanged(this.id, this.status);
  final int id;
  final TaskStatus status;
}

final class TasksSearched extends TasksEvent {
  const TasksSearched(this.text);
  final String text;
}

final class TasksStatusFiltered extends TasksEvent {
  const TasksStatusFiltered(this.status);
  final TaskStatus? status;
}

final class TasksPriorityFiltered extends TasksEvent {
  const TasksPriorityFiltered(this.priority);
  final TaskPriority? priority;
}

final class TasksSorted extends TasksEvent {
  const TasksSorted(this.sort);
  final TaskSort sort;
}

final class MoreTasksRequested extends TasksEvent {
  const MoreTasksRequested(this.limit, this.query);
  final int limit;
  final TaskQuery query;
}

@injectable
class TasksBloc extends Bloc<TasksEvent, TasksState> {
  TasksBloc(this._useCases) : super(const TasksState()) {
    on<TasksEvent>(
      _handle,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }

  final TaskUseCases _useCases;

  Future<void> _handle(TasksEvent event, Emitter<TasksState> emit) async {
    final query = state.query;
    switch (event) {
      case TasksLoaded():
        await _load(emit);
      case TasksRefreshed():
        try {
          await _load(emit);
        } finally {
          event._done.complete();
        }
      case TaskWrite():
        await _write(event, emit);
      case TasksSearched(:final text):
        emit(
          state.copyWith(
            query: (
              search: text,
              status: query.status,
              priority: query.priority,
              sort: query.sort,
            ),
            limit: TasksState.pageSize,
          ),
        );
      case TasksStatusFiltered(:final status):
        emit(
          state.copyWith(
            query: (
              search: query.search,
              status: status,
              priority: query.priority,
              sort: query.sort,
            ),
            limit: TasksState.pageSize,
          ),
        );
      case TasksPriorityFiltered(:final priority):
        emit(
          state.copyWith(
            query: (
              search: query.search,
              status: query.status,
              priority: priority,
              sort: query.sort,
            ),
            limit: TasksState.pageSize,
          ),
        );
      case TasksSorted(:final sort):
        emit(
          state.copyWith(
            query: (
              search: query.search,
              status: query.status,
              priority: query.priority,
              sort: sort,
            ),
            limit: TasksState.pageSize,
          ),
        );
      case MoreTasksRequested(:final limit, query: final previousQuery):
        if (limit == state.limit &&
            previousQuery == query &&
            state.page.hasMore) {
          emit(state.copyWith(limit: state.limit + TasksState.pageSize));
        }
    }
  }

  Future<void> _load(Emitter<TasksState> emit) async {
    final hasLoaded = state.phase == TasksPhase.ready;
    emit(
      state.copyWith(
        phase: hasLoaded ? TasksPhase.ready : TasksPhase.loading,
        busy: true,
      ),
    );
    try {
      final tasks = await _useCases.list();
      emit(state.copyWith(phase: TasksPhase.ready, saved: tasks, busy: false));
    } on TaskFailure catch (failure) {
      emit(
        state.copyWith(
          phase: hasLoaded ? TasksPhase.ready : TasksPhase.failed,
          busy: false,
          loadError: failure.message,
        ),
      );
    }
  }

  Future<void> _write(TaskWrite event, Emitter<TasksState> emit) async {
    emit(state.copyWith(busy: true));
    try {
      final List<Task> saved;
      switch (event) {
        case TaskCreated(:final draft):
          saved = [...state.saved, await _useCases.create(draft)];
        case TaskEdited(:final id, :final draft):
          saved = _replace(await _useCases.edit(id, draft));
        case TaskStatusChanged(:final id, :final status):
          saved = _replace(await _useCases.setStatus(id, status));
        case TaskDeleted(:final id):
          await _useCases.delete(id);
          saved = state.saved.where((task) => task.id != id).toList();
      }
      emit(state.copyWith(saved: saved, busy: false));
      event._result.complete(null);
    } on TaskFailure catch (failure) {
      emit(state.copyWith(busy: false));
      event._result.complete(failure.message);
    }
  }

  List<Task> _replace(Task saved) => [
    for (final task in state.saved) task.id == saved.id ? saved : task,
  ];
}
