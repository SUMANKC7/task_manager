import 'dart:async';

// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_management_application/features/tasks/domain/entities/task.dart';
import 'package:task_management_application/features/tasks/domain/repositories/task_repository.dart';
import 'package:task_management_application/features/tasks/domain/use_cases/task_use_cases.dart';
import 'package:task_management_application/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:task_management_application/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:task_management_application/main.dart';
import 'package:task_management_application/features/tasks/presentation/widgets/task_bottom_bar.dart';

import 'support/task_ui.dart';

class _Repository extends Mock implements TaskRepository {}

class _Preferences extends Mock implements ThemePreferences {}

void main() {
  late _Repository repository;
  late _Preferences preferences;
  final task = Task(
    id: 1,
    title: 'Review onboarding',
    description: 'Check the new flow and send feedback to the team.',
    priority: TaskPriority.high,
    dueDate: DateTime(2026, 12, 14),
    status: TaskStatus.pending,
  );

  setUpAll(() => registerFallbackValue(const TaskDraft(title: 'Fallback')));

  setUp(() {
    repository = _Repository();
    preferences = _Preferences();
    when(repository.list)
        .thenAnswer((_) async => (tasks: [task], unreadableCount: 0));
    when(preferences.read).thenAnswer((_) async => ThemeMode.light);
  });

  Future<void> showApp(
    WidgetTester tester, {
    Size? size,
    double devicePixelRatio = 1,
  }) async {
    if (size != null) {
      tester.view.devicePixelRatio = devicePixelRatio;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }
    await tester.pumpWidget(
      TaskApp(
        createTasks: () => TasksBloc(TaskUseCases(repository)),
        createTheme: () => ThemeBloc(preferences),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the task, metadata, and statistics on a phone', (
    tester,
  ) async {
    await showApp(tester, size: const Size(393, 852));
    expect(find.text(task.title), findsOneWidget);
    expect(find.text(task.description!), findsOneWidget);
    expect(find.text('High priority'), findsOneWidget);
    expect(find.text('Pending'), findsNWidgets(3));
    expect(find.text('DEC'), findsOneWidget);
    expect(find.text('Total tasks'), findsOneWidget);

    final filters = find.byTooltip('Filter and sort tasks');
    Finder filterOption(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (widget) => widget is CheckedPopupMenuItem,
      ),
    );

    await tester.tap(filters);
    await tester.pumpAndSettle();
    await tester.tap(filterOption('Low'));
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(filters);
    await tester.pumpAndSettle();
    await tester.tap(filterOption('All priorities'));
    await tester.pumpAndSettle();
    expect(find.text(task.title), findsOneWidget);
  });

  testWidgets('opens Home and Calendar at a fractional phone width', (
    tester,
  ) async {
    await showApp(
      tester,
      size: const Size(1080, 2400),
      devicePixelRatio: 2.625,
    );
    expect(find.text(task.title), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TaskBottomBar),
        matching: find.text('Calendar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
    final pager = tester.widget<PageView>(find.byType(PageView)).controller!;
    final today = calendarDay(DateTime.now());
    final currentMonday = today.subtract(Duration(days: today.weekday - 1));
    final edgeMonday = currentMonday.add(const Duration(days: 26 * 7));
    Finder day(DateTime date) =>
        find.byKey(ValueKey('calendar-day-${calendarDateKey(date)}'));

    pager.jumpToPage(52);
    await tester.pumpAndSettle();
    expect(day(edgeMonday).hitTestable(), findsOneWidget);
    await tester.fling(day(edgeMonday), const Offset(-230, 0), 650);
    await tester.pumpAndSettle();
    expect(
      day(edgeMonday.add(const Duration(days: 7))).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('warns about unreadable tasks and clears the warning on retry', (
    tester,
  ) async {
    when(repository.list)
        .thenAnswer((_) async => (tasks: [task], unreadableCount: 1));
    await showApp(tester);
    final warning = find.text(
      'One saved task could not be read. Its data is still stored.',
    );
    expect(warning, findsOneWidget);
    expect(find.text(task.title), findsOneWidget);

    when(repository.list).thenThrow(const TaskFailure('Could not load tasks.'));
    await tapText(tester, 'Retry');
    expect(find.textContaining('Could not load tasks.'), findsOneWidget);
    expect(find.text(task.title), findsOneWidget);

    when(repository.list)
        .thenAnswer((_) async => (tasks: [task], unreadableCount: 0));
    await tapText(tester, 'Retry');
    expect(warning, findsNothing);
    expect(find.textContaining('Could not load tasks.'), findsNothing);
  });

  testWidgets('distinguishes all unreadable tasks from empty storage', (
    tester,
  ) async {
    when(repository.list)
        .thenAnswer((_) async => (tasks: <Task>[], unreadableCount: 2));
    await showApp(tester);
    expect(find.text('No readable tasks'), findsOneWidget);
    expect(find.text('No tasks yet'), findsNothing);
    expect(find.byTooltip('Add task'), findsOneWidget);
  });

  testWidgets('shows the year and keeps overdue tasks labeled Pending', (
    tester,
  ) async {
    final overdue = Task(
      id: 2,
      title: 'Overdue report',
      priority: TaskPriority.high,
      dueDate: DateTime(2000, 1, 1),
      status: TaskStatus.pending,
    );
    when(repository.list)
        .thenAnswer((_) async => (tasks: [overdue], unreadableCount: 0));
    await showApp(tester);
    final card = find.widgetWithText(Card, overdue.title);
    for (final label in ['2000', 'Pending', 'Overdue']) {
      expect(
        find.descendant(of: card, matching: find.text(label)),
        findsOneWidget,
      );
    }
  });

  testWidgets('distinguishes empty storage from an empty search', (
    tester,
  ) async {
    when(repository.list)
        .thenAnswer((_) async => (tasks: <Task>[], unreadableCount: 0));
    await showApp(tester, size: const Size(393, 852));
    expect(find.text('No tasks yet'), findsOneWidget);
    final emptyIllustration = tester.widget<Image>(find.byType(Image)).image;
    await tester.tap(find.widgetWithText(FilledButton, 'Add Task'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsWidgets);
    await tester.tap(find.byTooltip('Close task form'));
    await tester.pumpAndSettle();

    when(repository.list)
        .thenAnswer((_) async => (tasks: [task], unreadableCount: 0));
    expect(find.byTooltip('Refresh tasks'), findsNothing);
    await tester.drag(
      find.byKey(const PageStorageKey('home')),
      const Offset(0, 360),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nothing here');
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks'), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).image, emptyIllustration);
    expect(find.widgetWithText(FilledButton, 'Add Task'), findsNothing);
    expect(find.text('No tasks yet'), findsNothing);
  });

  testWidgets('switches theme while saving and keeps the task screen mounted', (
    tester,
  ) async {
    final darkWrite = Completer<void>();
    addTearDown(() {
      if (!darkWrite.isCompleted) darkWrite.complete();
    });
    when(() => preferences.write(ThemeMode.dark))
        .thenAnswer((_) => darkWrite.future);
    when(() => preferences.write(ThemeMode.light)).thenAnswer((_) async {});
    await showApp(tester);

    ThemeMode? mode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;

    final homeScroll = find.descendant(
      of: find.byKey(const PageStorageKey('home')),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    final scrollState = tester.state<ScrollableState>(homeScroll);

    void expectPeachFilter(String label) {
      final chip = find.widgetWithText(ChoiceChip, label);
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      final fill = find.descendant(of: chip, matching: find.byType(Ink));
      final decoration =
          tester.widget<Ink>(fill).decoration! as ShapeDecoration;
      expect(decoration.color, const Color(0xfff8c4b0));
    }

    expect(mode(), ThemeMode.light);
    expectPeachFilter('All');
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(mode(), ThemeMode.dark);
    expectPeachFilter('All');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Pending'));
    await tester.pumpAndSettle();
    expectPeachFilter('Pending');
    expect(tester.state<ScrollableState>(homeScroll), same(scrollState));
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();
    expect(mode(), ThemeMode.light);
    expect(tester.state<ScrollableState>(homeScroll), same(scrollState));
    verifyNever(() => preferences.write(ThemeMode.light));

    darkWrite.complete();
    await tester.pumpAndSettle();
    verifyInOrder([
      () => preferences.write(ThemeMode.dark),
      () => preferences.write(ThemeMode.light),
    ]);
  });

  testWidgets('validates a blank title and missing date', (tester) async {
    await showApp(tester);
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await saveTask(tester);
    expect(find.text('Enter a title.'), findsOneWidget);
    expect(find.text('Choose a due date.'), findsOneWidget);
    verifyNever(() => repository.create(any()));
  });

  testWidgets('prefills the edit form with the task fields', (tester) async {
    await showApp(tester);
    await tapText(tester, task.title);
    await tester.tap(find.byTooltip('Edit task'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, task.title), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, task.description!),
      findsOneWidget,
    );
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Dec 14, 2026'), findsOneWidget);
  });

  testWidgets('retains the draft across a failed save and can retry', (
    tester,
  ) async {
    when(() => repository.create(any()))
        .thenThrow(const TaskFailure('Could not create the task. Try again.'));
    await showApp(tester);
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Draft title');
    await pickDueDate(tester);
    await saveTask(tester);
    expect(find.text('Draft title'), findsOneWidget);
    expect(find.text('Could not create the task. Try again.'), findsOneWidget);
    expect(find.text('Choose a date'), findsNothing);
    final persisted = Task(
      id: 2,
      title: 'Draft title',
      priority: TaskPriority.medium,
      dueDate: task.dueDate,
      status: TaskStatus.pending,
    );
    when(() => repository.create(any())).thenAnswer((_) async => persisted);
    await saveTask(tester);
    expect(find.text('All Tasks'), findsOneWidget);
    final homeScroll = find
        .descendant(
          of: find.byKey(const PageStorageKey('home')),
          matching: find.byType(Scrollable),
        )
        .first;
    final savedTask = find.text('Draft title');
    await tester.scrollUntilVisible(savedTask, 100, scrollable: homeScroll);
    expect(savedTask, findsOneWidget);
  });

  testWidgets('toggles completion from the list and shows completed styling', (
    tester,
  ) async {
    when(() => repository.setStatus(1, TaskStatus.completed))
        .thenAnswer((_) async => task.withStatus(TaskStatus.completed));
    when(() => repository.setStatus(1, TaskStatus.pending))
        .thenAnswer((_) async => task);
    await showApp(tester);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(
      tester.widget<Text>(find.text(task.title)).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(find.text('Completed'), findsNWidgets(3));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
  });

  testWidgets('Calendar filters by due day and reflects completion on Home', (
    tester,
  ) async {
    final today = calendarDay(DateTime.now());
    final adjacent = today.add(
      Duration(days: today.weekday == DateTime.sunday ? -1 : 1),
    );
    final scheduled = Task(
      id: 2,
      title: 'Check the schedule',
      priority: TaskPriority.medium,
      dueDate: today,
      status: TaskStatus.pending,
    );
    final later = Task(
      id: 3,
      title: 'Send the release notes',
      priority: TaskPriority.low,
      dueDate: adjacent,
      status: TaskStatus.pending,
    );
    when(
      repository.list,
    ).thenAnswer((_) async => (tasks: [scheduled, later], unreadableCount: 0));
    when(() => repository.setStatus(scheduled.id, TaskStatus.completed))
        .thenAnswer((_) async => scheduled.withStatus(TaskStatus.completed));
    await showApp(tester, size: const Size(393, 852));

    final calendar = find.descendant(
      of: find.byType(TaskBottomBar),
      matching: find.text('Calendar'),
    );
    await tester.tap(calendar);
    await tester.pumpAndSettle();
    expect(find.text(scheduled.title), findsOneWidget);
    expect(find.text(later.title), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Completed'));
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks for this day'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add Task'));
    await tester.pumpAndSettle();
    final filteredDayLabel = MaterialLocalizations.of(
      tester.element(find.byKey(const ValueKey('choose-date'))),
    ).formatShortDate(today);
    expect(find.text(filteredDayLabel), findsOneWidget);
    await tester.tap(find.byTooltip('Close task form'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(ValueKey('calendar-day-${calendarDateKey(adjacent)}')),
    );
    await tester.pumpAndSettle();
    expect(find.text(scheduled.title), findsNothing);
    expect(find.text(later.title), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey('calendar-day-${calendarDateKey(today)}')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    final formattedDate = MaterialLocalizations.of(
      tester.element(find.byKey(const ValueKey('choose-date'))),
    ).formatShortDate(today);
    expect(find.text(formattedDate), findsOneWidget);
    await tester.tap(find.byTooltip('Close task form'));
    await tester.pumpAndSettle();

    final emptyDay = today.add(
      Duration(days: today.weekday <= DateTime.friday ? 2 : -2),
    );
    await tester.tap(
      find.byKey(ValueKey('calendar-day-${calendarDateKey(emptyDay)}')),
    );
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks for this day'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add Task'));
    await tester.pumpAndSettle();
    final emptyDayLabel = MaterialLocalizations.of(
      tester.element(find.byKey(const ValueKey('choose-date'))),
    ).formatShortDate(emptyDay);
    expect(find.text(emptyDayLabel), findsOneWidget);
    await tester.tap(find.byTooltip('Close task form'));
    await tester.pumpAndSettle();

    await tapText(tester, 'Tasks');
    expect(find.text(scheduled.title), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(scheduled.title)).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(find.text(later.title), findsOneWidget);
  });

  testWidgets('swipes weeks, selects a date, and keeps dates pinned', (
    tester,
  ) async {
    final today = calendarDay(DateTime.now());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final nextMonday = monday.add(const Duration(days: 7));
    when(repository.list).thenAnswer(
      (_) async => (
        tasks: [
          for (var index = 1; index <= 12; index++)
            Task(
              id: index,
              title: 'Scheduled task $index',
              priority: TaskPriority.medium,
              dueDate: nextMonday,
              status: TaskStatus.pending,
            ),
        ],
        unreadableCount: 0,
      ),
    );
    await showApp(tester, size: const Size(320, 640));
    await tester.tap(
      find.descendant(
        of: find.byType(TaskBottomBar),
        matching: find.text('Calendar'),
      ),
    );
    await tester.pumpAndSettle();

    Finder dateChip(DateTime date) =>
        find.byKey(ValueKey('calendar-day-${calendarDateKey(date)}'));

    final midweek = dateChip(monday.add(const Duration(days: 3)));
    expect(midweek.hitTestable(), findsOneWidget);
    await tester.fling(midweek, const Offset(-200, 0), 650);
    await tester.pumpAndSettle();

    final dates = [
      for (var index = 0; index < 7; index++)
        dateChip(nextMonday.add(Duration(days: index))),
    ];
    for (final date in dates) {
      expect(date.hitTestable(), findsOneWidget);
    }
    expect(find.text('Scheduled task 1'), findsNothing);

    await tester.tap(dates.first);
    await tester.pumpAndSettle();
    expect(find.text('Scheduled task 1'), findsOneWidget);

    await tester.drag(
      find.byKey(const PageStorageKey('calendar')),
      const Offset(0, -450),
    );
    await tester.pumpAndSettle();
    for (final date in dates) {
      expect(date.hitTestable(), findsOneWidget);
    }
  });

  testWidgets('centers the details card and header on a wide screen', (
    tester,
  ) async {
    await showApp(tester, size: const Size(1440, 900));
    final listCard = tester.getRect(find.widgetWithText(Card, task.title));
    await tapText(tester, task.title);

    final detailsCard = tester.getRect(find.byType(Card));
    final backButton = tester.getRect(find.byType(BackButton));
    final editButton = tester.getRect(find.byTooltip('Edit task'));
    expect(detailsCard.left, listCard.left);
    expect(detailsCard.right, listCard.right);
    expect(backButton.left, detailsCard.left);
    expect(editButton.right, detailsCard.right);

    await tester.tap(find.byTooltip('Edit task'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
  });

  testWidgets('cancels and then confirms deletion', (tester) async {
    when(() => repository.delete(task.id)).thenAnswer((_) async {});
    await showApp(tester);
    await tapText(tester, task.title);
    await tapText(tester, 'Delete task');
    expect(find.text('Delete task?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Task details'), findsOneWidget);
    verifyNever(() => repository.delete(task.id));
    await tapText(tester, 'Delete task');
    await tapText(tester, 'Delete');
    expect(find.text('No tasks yet'), findsOneWidget);
    verify(() => repository.delete(task.id)).called(1);
  });
}
