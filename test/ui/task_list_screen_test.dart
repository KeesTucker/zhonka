import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/app/controllers/task_list_controller.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/ui/screens/task_detail_screen.dart';
import 'package:zhonka/ui/screens/task_list_screen.dart';
import 'package:zhonka/ui/widgets/task_row.dart';

import '../helpers.dart';

Future<void> _seedList(TestEnv env) async {
  final today = env.services.today();
  final parent = await env.addTask('Pack for the bach', due: TaskDue.at(DateTime(2026, 12, 4, 17)), isFlagged: true);
  await env.addTask('Togs', parentId: parent.id);
  await env.addTask('Pay rates', due: TaskDue.day(today.subtract(const Duration(days: 1))));
  final call = await env.addTask('Call Nana');
  await env.services.taskEditing.saveTask(call.copyWith(notes: 'Her birthday is Sunday', priority: TaskPriority.high));
  final finished = await env.addTask('Return library books');
  await env.services.taskEditing.setCompleted(finished, isCompleted: true);
}

void main() {
  testWidgets('a list shows its tasks, subtasks and details', (tester) async {
    final env = await widgetEnv(tester, seed: _seedList);
    await pumpScreen(tester, env, TaskListScreen(source: UserListSource(env.starterList.id)));
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Togs'), findsOneWidget);
    expect(find.text('Her birthday is Sunday'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Return library books'), findsNothing);
    expect(button('1 completed'), findsOneWidget);
    await expectLater(find.byType(TaskListScreen), matchesGoldenFile('goldens/task_list.png'));
  });

  testWidgets('shows completed tasks on request', (tester) async {
    final env = await widgetEnv(tester, seed: _seedList);
    await pumpScreen(tester, env, TaskListScreen(source: UserListSource(env.starterList.id)));
    await tester.tap(button('1 completed'));
    await tester.pumpAndSettle();
    expect(find.text('Return library books'), findsOneWidget);
    await tester.tap(iconButton('Hide completed'));
    await tester.pumpAndSettle();
    expect(find.text('Return library books'), findsNothing);
  });

  testWidgets('quick add, tick off and delete', (tester) async {
    final env = await widgetEnv(tester);
    await pumpScreen(tester, env, TaskListScreen(source: UserListSource(env.starterList.id)));
    expect(find.text('Nothing here'), findsOneWidget);

    await typeAndSubmit(tester, 'New task', 'Feed the cat');
    await settleIO(tester);
    expect(find.text('Feed the cat'), findsOneWidget);
    expect(find.descendant(of: field('New task'), matching: find.text('Feed the cat')), findsNothing);

    await tester.tap(find.bySemanticsLabel('Mark as done'));
    await settleIO(tester);
    expect(env.taskTitled('Feed the cat').isCompleted, isTrue);
    expect(find.text('Feed the cat'), findsOneWidget, reason: 'it stays until the screen closes');

    await tester.drag(find.byType(TaskRow), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(iconButton('Delete'));
    await settleIO(tester);
    expect(env.services.tasks.all(), isEmpty);
  });

  testWidgets('tapping a task opens it', (tester) async {
    final env = await widgetEnv(tester, seed: _seedList);
    await pumpScreen(tester, env, TaskListScreen(source: UserListSource(env.starterList.id)));
    // The title follows its priority marks in one rich text.
    await tester.tap(find.textContaining('Call Nana', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailScreen), findsOneWidget);
  });

  testWidgets('Scheduled groups by day with list names', (tester) async {
    final env = await widgetEnv(tester, seed: _seedList);
    await pumpScreen(tester, env, const TaskListScreen(source: SmartListSource(SmartList.scheduled)));
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Tomorrow, 5:00 pm · Reminders'), findsOneWidget);
    expect(field('New task'), findsNothing);
    await expectLater(find.byType(TaskListScreen), matchesGoldenFile('goldens/scheduled.png'));
  });

  testWidgets('editing the list renames it, and deleting it closes the screen', (tester) async {
    final env = await widgetEnv(tester);
    await tester.pumpWidget(
      harness(
        env.services,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TaskListScreen(source: UserListSource(env.starterList.id))),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(iconButton('Edit list'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: field('Name'), matching: find.byType(EditableText)), 'Chores');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleIO(tester);
    expect(find.text('Chores'), findsOneWidget);

    await tester.tap(iconButton('Edit list'));
    await tester.pumpAndSettle();
    await tester.tap(iconButton('Delete list'));
    await tester.pumpAndSettle();
    await tester.tap(button('Delete'));
    await settleIO(tester);
    expect(find.byType(TaskListScreen), findsNothing);
    expect(env.services.lists.all(), isEmpty);
  });
}
