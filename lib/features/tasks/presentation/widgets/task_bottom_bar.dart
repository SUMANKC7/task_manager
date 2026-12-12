// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'task_appearance.dart';

class TaskBottomBar extends StatelessWidget {
  const TaskBottomBar({
    super.key,
    required this.calendarSelected,
    required this.onHome,
    required this.onAdd,
    required this.onCalendar,
  });

  final bool calendarSelected;
  final VoidCallback onHome;
  final VoidCallback? onAdd;
  final VoidCallback onCalendar;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xff353535) : Colors.white;
    final border = dark ? const Color(0xff505050) : const Color(0xffe5e5e5);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 530),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Material(
                  color: surface,
                  elevation: 5,
                  shadowColor: Colors.black26,
                  shape: StadiumBorder(side: BorderSide(color: border)),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Destination(
                            icon: calendarSelected
                                ? Icons.home_outlined
                                : Icons.home_rounded,
                            label: 'Tasks',
                            selected: !calendarSelected,
                            onPressed: onHome,
                          ),
                        ),
                        const SizedBox(width: 64),
                        Expanded(
                          child: _Destination(
                            icon: calendarSelected
                                ? Icons.calendar_month
                                : Icons.calendar_month_outlined,
                            label: 'Calendar',
                            selected: calendarSelected,
                            onPressed: onCalendar,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Material(
                color: taskCharcoalGradient.colors.first,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                elevation: 6,
                shadowColor: Colors.black38,
                child: Ink(
                  decoration: const ShapeDecoration(
                    shape: CircleBorder(),
                    gradient: taskCharcoalGradient,
                  ),
                  child: IconButton(
                    tooltip: 'Add task',
                    onPressed: onAdd,
                    color: Colors.white,
                    disabledColor: Colors.white54,
                    iconSize: 27,
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(52),
                    ),
                    icon: const Icon(Icons.add),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      selected: selected,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          gradient: selected ? taskCharcoalGradient : null,
        ),
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: selected || dark ? Colors.white : Colors.black,
            minimumSize: const Size(0, 54),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            shape: const StadiumBorder(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
