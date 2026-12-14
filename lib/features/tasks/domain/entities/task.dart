enum TaskPriority { low, medium, high }

enum TaskStatus { pending, completed }

final firstTaskDate = DateTime.utc(1900);
final lastTaskDate = DateTime.utc(9999, 12, 31);

DateTime calendarDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

String calendarDateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

class TaskDraft {
  const TaskDraft({
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.dueDate,
  });

  final String title;
  final String? description;
  final TaskPriority priority;
  final DateTime? dueDate;

  static String? titleError(String? title) =>
      title == null || title.trim().isEmpty ? 'Enter a title.' : null;

  static String? dateError(DateTime? date) {
    if (date == null) return 'Choose a due date.';
    final day = calendarDay(date);
    if (day.isBefore(firstTaskDate) || day.isAfter(lastTaskDate)) {
      return 'Choose a date between 1900 and 9999.';
    }
    return null;
  }
}

class Task {
  Task({
    required this.id,
    required this.title,
    this.description,
    required this.priority,
    required DateTime dueDate,
    required this.status,
  }) : dueDate = calendarDay(dueDate);

  final int id;
  final String title;
  final String? description;
  final TaskPriority priority;
  final DateTime dueDate;
  final TaskStatus status;

  bool isOverdue(DateTime now) =>
      status == TaskStatus.pending && dueDate.isBefore(calendarDay(now));

  Task withStatus(TaskStatus status) => Task(
    id: id,
    title: title,
    description: description,
    priority: priority,
    dueDate: dueDate,
    status: status,
  );
}
