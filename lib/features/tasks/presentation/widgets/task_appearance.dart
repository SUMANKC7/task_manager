// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/entities/task.dart';

const taskPageMaxWidth = 530.0;
const taskLightBackground = Color(0xfff3f3f5);
const taskPeach = Color(0xfff8c4b0);
const taskLightPeach = Color(0xfffce0d4);
const taskOnPeach = Color(0xff252327);
const taskPeachGradient = LinearGradient(colors: [taskLightPeach, taskPeach]);
const taskCharcoalGradient = LinearGradient(
  begin: Alignment(-.8, -1),
  end: Alignment(.8, 1),
  colors: [
    Color(0xff303030),
    Color(0xff3f3f3f),
    Color(0xff303030),
    Color(0xff303030),
    Color(0xff484848),
    Color(0xff363636),
  ],
  stops: [0, .19, .34, .60, .79, 1],
);

({Color background, Color foreground, Color border}) priorityColors(
  BuildContext context,
  TaskPriority priority,
) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch ((priority, dark)) {
    (TaskPriority.low, false) => (
      background: const Color(0xffe3f3da),
      foreground: const Color(0xff3b6525),
      border: const Color(0xffafcea1),
    ),
    (TaskPriority.medium, false) => (
      background: const Color(0xfffde9d4),
      foreground: const Color(0xff884713),
      border: const Color(0xffe9b880),
    ),
    (TaskPriority.high, false) => (
      background: const Color(0xfff9dce4),
      foreground: const Color(0xff922341),
      border: const Color(0xffb44562),
    ),
    (TaskPriority.low, true) => (
      background: const Color(0xff47332f),
      foreground: taskPeach,
      border: const Color(0xffa47566),
    ),
    (TaskPriority.medium, true) => (
      background: const Color(0xff4a3426),
      foreground: const Color(0xffffd5ab),
      border: const Color(0xff9e704c),
    ),
    (TaskPriority.high, true) => (
      background: const Color(0xff542d3b),
      foreground: const Color(0xffffbacb),
      border: const Color(0xffb76780),
    ),
  };
}

class TaskBackdropTheme extends ThemeExtension<TaskBackdropTheme> {
  const TaskBackdropTheme({required this.opacity});

  final double opacity;

  @override
  TaskBackdropTheme copyWith({double? opacity}) =>
      TaskBackdropTheme(opacity: opacity ?? this.opacity);

  @override
  TaskBackdropTheme lerp(TaskBackdropTheme? other, double t) {
    if (other == null) return this;
    return TaskBackdropTheme(opacity: opacity + (other.opacity - opacity) * t);
  }
}

class TaskBackdrop extends StatelessWidget {
  const TaskBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final opacity =
        theme.extension<TaskBackdropTheme>()?.opacity ??
        (theme.brightness == Brightness.dark ? 0.0 : 1.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 410,
          child: opacity == 0
              ? const SizedBox.shrink()
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(.24, -1),
                      radius: .92,
                      colors: [
                        taskPeach.withValues(alpha: opacity),
                        taskPeach.withValues(alpha: 0),
                      ],
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-.96, -.57),
                        radius: .87,
                        colors: [
                          taskLightPeach.withValues(alpha: opacity),
                          taskLightPeach.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
        child,
      ],
    );
  }
}
