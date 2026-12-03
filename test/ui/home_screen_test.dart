import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/ui/screens/account_screen.dart';
import 'package:zhonka/ui/screens/home_screen.dart';
import 'package:zhonka/ui/screens/task_detail_screen.dart';
import 'package:zhonka/ui/screens/task_list_screen.dart';

import '../helpers.dart';

Future<void> _seedHome(TestEnv env) async {
  final work = await env.services.listEditing.createList(name: 'Work', colour: ListColour.orange);
  final today = env.services.today();
  await env.addTask('Ring the plumber', due: TaskDue.day(today));
  await env.addTask('Send invoice', listId: work.id, isFlagged: true);
  await env.addTask('Plan the week', listId: work.id, due: TaskDue.day(today.add(const Duration(days: 2))));
}

void main() {
  testWidgets('shows smart list counts and lists', (tester) async {
    final env = await widgetEnv(tester, seed: _seedHome);
    await pumpScreen(tester, env, const HomeScreen());
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('On this phone only'), findsOneWidget);
    await expectLater(find.byType(HomeScreen), matchesGoldenFile('goldens/home.png'));
  });

  testWidgets('home in dark mode', (tester) async {
    final env = await widgetEnv(tester, seed: _seedHome);
    await pumpScreen(tester, env, const HomeScreen(), palette: HeroPalette.dark);
    await expectLater(find.byType(HomeScreen), matchesGoldenFile('goldens/home_dark.png'));
  });

  testWidgets('opens smart lists, lists, the account and a new task', (tester) async {
    final env = await widgetEnv(tester, seed: _seedHome);
    await pumpScreen(tester, env, const HomeScreen());

    await tester.tap(find.text('Flagged'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskListScreen), findsOneWidget);
    expect(find.text('Send invoice'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expect(find.text('Plan the week'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(iconButton('Account and sync'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(button('New task'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailScreen), findsOneWidget);
  });

  testWidgets('adds a list through the dialog', (tester) async {
    final env = await widgetEnv(tester);
    await pumpScreen(tester, env, const HomeScreen());
    await tester.tap(button('Add list'));
    await tester.pumpAndSettle();
    await tester.tap(button('Save'));
    await settleIO(tester);
    expect(find.text('Give the list a name'), findsOneWidget);
    await tester.enterText(find.descendant(of: field('Name'), matching: find.byType(EditableText)), 'Garden');
    await tester.tap(find.bySemanticsLabel('green'));
    await tester.pump();
    await tester.tap(button('Save'));
    await settleIO(tester);
    expect(find.text('Garden'), findsOneWidget);
    expect(env.listNamed('Garden').colour, ListColour.green);
  });

  testWidgets('pulling down syncs', (tester) async {
    final env = await widgetEnv(tester, seed: (env) => env.connect());
    await pumpScreen(tester, env, const HomeScreen());
    expect(find.text('Synced 9:00 am'), findsOneWidget);
    env.server.calendars.clear();
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await settleIO(tester);
    expect(find.text('Tasks'), findsNothing, reason: 'the calendar went on the server');
  });

  testWidgets('with no lists, says so and offers no new task', (tester) async {
    final env = await widgetEnv(tester);
    await tester.runAsync(() => env.services.lists.delete(env.starterList.id));
    await pumpScreen(tester, env, const HomeScreen());
    expect(find.text('No lists yet'), findsOneWidget);
    expect(button('New task'), findsNothing);
  });

  testWidgets('a failed sync shows its message', (tester) async {
    final env = await widgetEnv(
      tester,
      seed: (env) async {
        await env.connect();
        await env.services.settings.saveSyncStatus(const SyncStatus().failedWith('Could not reach the server'));
      },
    );
    await pumpScreen(tester, env, const HomeScreen());
    expect(find.text('Could not reach the server'), findsOneWidget);
    await tester.tap(find.text('Could not reach the server'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
  });
}
