// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import 'app/dependencies.dart';
import 'features/tasks/presentation/bloc/tasks_bloc.dart';
import 'features/tasks/presentation/pages/tasks_page.dart';
import 'features/tasks/presentation/widgets/task_appearance.dart';
import 'features/theme/presentation/bloc/theme_bloc.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final services = GetIt.instance;
  configureDependencies(services);
  runApp(
    TaskApp(
      createTasks: () => services<TasksBloc>(),
      createTheme: () => services<ThemeBloc>(),
    ),
  );
}

class TaskApp extends StatelessWidget {
  const TaskApp({
    super.key,
    required this.createTasks,
    required this.createTheme,
  });

  final TasksBloc Function() createTasks;
  final ThemeBloc Function() createTheme;

  static final _lightTheme = _theme(Brightness.light);
  static final _darkTheme = _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff637842),
          brightness: brightness,
          surface: dark ? const Color(0xff211f23) : taskLightBackground,
        ).copyWith(
          onSurface: dark ? const Color(0xfff6f2f4) : const Color(0xff211e21),
          onSurfaceVariant: dark
              ? const Color(0xffd3cad2)
              : const Color(0xff605b61),
          surfaceContainerLowest: dark ? const Color(0xff2d292e) : Colors.white,
          surfaceContainerLow: dark
              ? const Color(0xff363137)
              : const Color(0xfff4f2f4),
          surfaceContainerHigh: dark
              ? const Color(0xff464047)
              : taskLightBackground,
          primary: dark ? const Color(0xffc9eb92) : const Color(0xff252327),
          onPrimary: dark ? const Color(0xff252327) : Colors.white,
        );
    return ThemeData(
      colorScheme: colors,
      extensions: [TaskBackdropTheme(opacity: dark ? 0 : 1)],
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(backgroundColor: colors.surface),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createTheme()..add(const ThemeStarted()),
    child: BlocBuilder<ThemeBloc, ThemeState>(
      buildWhen: (previous, current) => previous.mode != current.mode,
      builder: (context, state) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Taskroom',
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeAnimationDuration: const Duration(milliseconds: 220),
        themeAnimationCurve: Curves.easeOutCubic,
        themeMode: state.mode,
        home: BlocProvider(
          create: (_) => createTasks()..add(const TasksLoaded()),
          child: const TasksPage(),
        ),
      ),
    ),
  );
}
