import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_management_application/features/tasks/data/repositories/hive_task_repository.dart';
import 'package:task_management_application/features/tasks/data/data_sources/task_local_data_source.dart';
import 'package:task_management_application/features/tasks/domain/entities/task.dart';
import 'package:task_management_application/features/tasks/domain/repositories/task_repository.dart';
import 'package:task_management_application/features/tasks/domain/use_cases/task_use_cases.dart';

class _TestBox implements TaskLocalDataSource {
  @override
  Future<Box<dynamic>> open() => Hive.openBox<dynamic>('tasks_test');
}

class _ThrowingSource extends Mock implements TaskLocalDataSource {}

void main() {
  late Directory directory;
  late _TestBox source;
  late HiveTaskRepository repository;
  late TaskUseCases useCases;
  final draft = TaskDraft(
    title: '  Send report  ',
    description: '  Quarterly results ',
    dueDate: DateTime(2026, 12, 14, 23, 59),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('taskroom_hive_test_');
    Hive.init(directory.path);
    source = _TestBox();
    repository = HiveTaskRepository(source);
    useCases = TaskUseCases(repository);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('returns an empty list for a new box', () async {
    expect((await repository.list()).tasks, isEmpty);
  });

  test(
    'creates and fetches a normalized task with an explicit calendar date',
    () async {
      final task = await useCases.create(draft);
      final saved = (await repository.list()).tasks.single;
      expect(saved.id, task.id);
      expect(saved.title, 'Send report');
      expect(saved.description, 'Quarterly results');
      expect(saved.priority, TaskPriority.medium);
      expect(saved.status, TaskStatus.pending);
      expect((await source.open()).get(saved.id)!['dueDate'], '2026-12-14');
    },
  );

  test('reopens the box with the same saved task and ID', () async {
    final task = await useCases.create(draft);
    await (await source.open()).close();
    final reopened = (await HiveTaskRepository(_TestBox()).list()).tasks.single;
    expect(reopened.id, task.id);
    expect(reopened.dueDate, DateTime.utc(2026, 12, 14));
    expect(reopened.title, task.title);
  });

  test(
    'loads valid tasks and preserves malformed records across reopen',
    () async {
      final first = await useCases.create(draft);
      final box = await source.open();
      final valid = Map.of(box.get(first.id) as Map);
      final malformed = <Object, Object>{
        50: {'title': 'Missing fields'},
        51: {...valid, 'dueDate': '2026-02-30'},
        52: {...valid, 'priority': 'urgent'},
        53: 'not a task map',
        'wrong key': valid,
      };
      await box.putAll(malformed);
      await box.close();

      final recovered = await repository.list();
      expect(recovered.tasks.map((task) => task.id), [first.id]);
      expect(recovered.unreadableCount, malformed.length);

      await useCases.setStatus(first.id, TaskStatus.completed);
      final second = await useCases.create(draft);
      final saved = await repository.list();
      expect(
        saved.tasks.map((task) => task.id),
        containsAll([first.id, second.id]),
      );
      expect(saved.tasks.first.status, TaskStatus.completed);
      final reopened = await source.open();
      for (final entry in malformed.entries) {
        expect(reopened.get(entry.key), entry.value);
      }
    },
  );

  test('updates fields and preserves completion', () async {
    final task = await useCases.create(draft);
    await useCases.setStatus(task.id, TaskStatus.completed);
    final edited = await useCases.edit(
      task.id,
      TaskDraft(
        title: 'Changes',
        priority: TaskPriority.high,
        dueDate: DateTime(2026, 1, 1),
      ),
    );
    final saved = (await repository.list()).tasks.single;
    expect(edited.id, task.id);
    expect(saved.title, 'Changes');
    expect(saved.description, isNull);
    expect(saved.priority, TaskPriority.high);
    expect(saved.dueDate, DateTime.utc(2026, 1, 1));
    expect(saved.status, TaskStatus.completed);
  });

  test('deletes a task from storage', () async {
    final task = await useCases.create(draft);
    await repository.delete(task.id);
    expect((await repository.list()).tasks, isEmpty);
  });

  test('reports a storage exception as a repository failure', () async {
    final source = _ThrowingSource();
    final cause = StateError('Storage unavailable');
    when(source.open).thenThrow(cause);
    final repository = HiveTaskRepository(source);
    final failure = isA<TaskFailure>().having(
      (failure) => failure.cause,
      'cause',
      cause,
    );
    await expectLater(repository.list(), throwsA(failure));
    await expectLater(repository.create(draft), throwsA(failure));
  });

  test('rejects a blank title and a missing due date', () async {
    expect(
      () => useCases.create(TaskDraft(title: '  ', dueDate: draft.dueDate)),
      throwsA(isA<TaskFailure>()),
    );
    expect(
      () => useCases.create(const TaskDraft(title: 'Title')),
      throwsA(isA<TaskFailure>()),
    );
    expect((await repository.list()).tasks, isEmpty);
  });

  test('rejects an out-of-range due date before writing', () async {
    final invalid = TaskDraft(
      title: 'Invalid date',
      dueDate: DateTime(1899, 12, 31),
    );
    await expectLater(repository.create(invalid), throwsA(isA<TaskFailure>()));
    expect((await repository.list()).tasks, isEmpty);
    expect((await source.open()).isEmpty, isTrue);
  });
}
