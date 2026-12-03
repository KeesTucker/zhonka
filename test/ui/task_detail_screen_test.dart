import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/ui/screens/task_detail_screen.dart';
import 'package:zhonka/ui/widgets/common.dart';

import '../helpers.dart';

/// Pushes [screen] over a blank page, so popping it can be checked.
Future<void> _pushScreen(WidgetTester tester, TestEnv env, Widget screen) async {
  await tester.pumpWidget(
    harness(
      env.services,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('creates a task with a date, time, flag and priority', (tester) async {
    final env = await widgetEnv(tester);
    await _pushScreen(tester, env, TaskDetailScreen.creating(listId: env.starterList.id));
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Subtasks'), findsNothing);

    await tester.tap(button('Done'));
    await settleIO(tester);
    expect(find.text('Give the task a title'), findsOneWidget);

    await tester.enterText(find.descendant(of: field('Title'), matching: find.byType(EditableText)), 'Mow the lawn');
    await tester.tap(find.widgetWithText(HSwitch, 'Date'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Monday'), findsOneWidget);

    await tester.tap(find.widgetWithText(HSwitch, 'Time'));
    await tester.pumpAndSettle();
    expect(find.text('10:00 am'), findsOneWidget);
    await tester.tap(find.text('10:00 am'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(HSwitch, 'Flag'));
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(TaskDetailScreen), matchesGoldenFile('goldens/task_detail.png'));

    await tester.tap(button('Done'));
    await settleIO(tester);
    expect(find.byType(TaskDetailScreen), findsNothing);
    final saved = env.taskTitled('Mow the lawn');
    expect(saved.due, TaskDue.at(DateTime(2026, 12, 7, 10)));
    expect(saved.isFlagged, isTrue);
    expect(saved.priority, TaskPriority.high);
  });

  testWidgets('edits subtasks and deletes the task', (tester) async {
    late TaskItem task;
    final env = await widgetEnv(tester, seed: (env) async => task = await env.addTask('Plan the trip'));
    await _pushScreen(tester, env, TaskDetailScreen.existing(taskId: task.id));
    expect(find.text('Details'), findsOneWidget);

    await typeAndSubmit(tester, 'Add subtask', 'Book ferry');
    await settleIO(tester);
    expect(find.text('Book ferry'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Mark as done'));
    await settleIO(tester);
    expect(env.taskTitled('Book ferry').isCompleted, isTrue);

    await tester.tap(find.text('Book ferry'));
    await tester.pumpAndSettle();
    expect(find.text('Subtasks'), findsNothing, reason: 'subtasks are one level deep');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Book ferry'));
    await tester.drag(find.text('Book ferry'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(SwipeToDelete), matching: iconButton('Delete')));
    await settleIO(tester);
    expect(env.services.tasks.all().map((task) => task.title), ['Plan the trip']);

    await tester.tap(iconButton('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(button('Delete'));
    await settleIO(tester);
    expect(find.byType(TaskDetailScreen), findsNothing);
    expect(env.services.tasks.all(), isEmpty);
  });

  testWidgets('moves a task to another list', (tester) async {
    late TaskItem task;
    final env = await widgetEnv(
      tester,
      seed: (env) async {
        await env.services.listEditing.createList(name: 'Work', colour: ListColour.orange);
        task = await env.addTask('Expense claim', listId: env.listNamed('Reminders').id);
      },
    );
    await _pushScreen(tester, env, TaskDetailScreen.existing(taskId: task.id));
    await tester.ensureVisible(find.byType(HSelect<String>));
    await tester.tap(find.byType(HSelect<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Work').last);
    await tester.pumpAndSettle();
    await tester.tap(button('Done'));
    await settleIO(tester);
    expect(env.taskTitled('Expense claim').listId, env.listNamed('Work').id);
  });
}
