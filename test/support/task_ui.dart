// The approved assignment uses the SDK Material widgets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> pickDueDate(WidgetTester tester) async {
  final date = find.byKey(const ValueKey('choose-date'));
  await tester.ensureVisible(date);
  await tester.tap(date);
  await tester.pumpAndSettle();
  await tapText(tester, 'OK');
}

Future<void> saveTask(WidgetTester tester) async {
  final save = find.byKey(const ValueKey('save-task'));
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
}
