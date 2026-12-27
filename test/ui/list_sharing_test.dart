import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/app/controllers/task_list_controller.dart';
import 'package:zhonka/data/caldav.dart';
import 'package:zhonka/domain/models.dart';
import 'package:zhonka/ui/screens/task_list_screen.dart';

import '../helpers.dart';

Future<void> _openSharing(WidgetTester tester, TestEnv env, {required String listName}) async {
  await pumpScreen(tester, env, TaskListScreen(source: UserListSource(env.listNamed(listName).id)));
  await tester.tap(iconButton('Share list'));
  await settleIO(tester);
}

void main() {
  testWidgets('shares a list, shows who has it and stops sharing', (tester) async {
    final env = await widgetEnv(tester, seed: (env) => env.connect());
    await _openSharing(tester, env, listName: 'Tasks');
    expect(find.text('Share Tasks'), findsOneWidget);
    expect(find.text('Shared with'), findsNothing);

    await typeAndSubmit(tester, 'Username', 'nobody');
    await settleIO(tester);
    expect(find.text('There\'s no one called nobody on this server'), findsOneWidget);

    await tester.enterText(find.descendant(of: field('Username'), matching: find.byType(EditableText)), 'nana');
    await tester.tap(button('Share'));
    await settleIO(tester);
    expect(find.text('Nana Tucker'), findsOneWidget);
    expect(find.descendant(of: field('Username'), matching: find.text('nana')), findsNothing);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/list_sharing.png'));

    Future<void> confirmStopSharing() async {
      await tester.tap(iconButton('Stop sharing with Nana Tucker'));
      await tester.pumpAndSettle();
      await tester.tap(button('Stop sharing'));
      await tester.pump();
    }

    env.server.nextFailure = const CalDavException(CalDavFailure.offline, 'Could not reach the server');
    await confirmStopSharing();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Could not reach the server'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Nana Tucker'), findsOneWidget);

    await confirmStopSharing();
    await settleIO(tester);
    expect(find.text('Nana Tucker'), findsNothing);
    expect(env.server.calendars['${testHomeHref}tasks/']!.shares, isEmpty);
  });

  testWidgets('says why a list cannot be shared without an account', (tester) async {
    final env = await widgetEnv(tester);
    await _openSharing(tester, env, listName: 'Reminders');
    expect(find.text('Connect an account under Account and sync to share lists.'), findsOneWidget);
    expect(field('Username'), findsNothing);
  });

  testWidgets('smart lists have no share button', (tester) async {
    final env = await widgetEnv(tester);
    await pumpScreen(tester, env, const TaskListScreen(source: SmartListSource(SmartList.today)));
    expect(iconButton('Share list'), findsNothing);
  });
}
