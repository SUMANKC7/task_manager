// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';
import 'package:integration_test/integration_test.dart';
import 'package:task_management_application/features/tasks/domain/repositories/task_repository.dart';
import 'package:task_management_application/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:task_management_application/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:task_management_application/main.dart' as app;

import '../test/support/task_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'creates, reopens, edits, completes, and deletes a task in Hive',
    (tester) async {
      final services = GetIt.instance;
      final title = 'Integration task ${DateTime.now().microsecondsSinceEpoch}';
      final updated = '$title revised';
      app.main();
      final preferences = services<ThemePreferences>();
      final originalMode = await preferences.read();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, title);
      await tester.enterText(
        find.byType(TextFormField).last,
        'Saved during the integration test.',
      );
      await pickDueDate(tester);
      await saveTask(tester);
      final repository = services<TaskRepository>();
      final created = (await repository.list()).tasks.singleWhere(
        (task) => task.title == title,
      );
      addTearDown(() async {
        await repository.delete(created.id);
        await preferences.write(originalMode);
        await Hive.close();
        await services.reset();
      });
      if (originalMode == ThemeMode.dark) {
        await tester.tap(find.byTooltip('Switch to light mode'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Switch to dark mode'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await Hive.close();
      await tester.pumpWidget(
        app.TaskApp(
          createTasks: () => services<TasksBloc>(),
          createTheme: () => services<ThemeBloc>(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      await tester.enterText(find.byType(TextField), title);
      await tester.pumpAndSettle();
      final row = find.widgetWithText(Card, title);
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Saved during the integration test.'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, updated);
      await saveTask(tester);
      expect(find.text(updated), findsOneWidget);

      await tapText(tester, 'Mark completed');
      expect(find.text('Completed'), findsOneWidget);
      await tapText(tester, 'Delete task');
      await tapText(tester, 'Delete');
      expect(find.text(updated), findsNothing);
      expect(
        (await repository.list()).tasks.any((task) => task.id == created.id),
        isFalse,
      );
    },
  );
}
