import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/data/caldav.dart';
import 'package:zhonka/ui/screens/account_screen.dart';

import '../helpers.dart';

Future<void> _type(WidgetTester tester, String label, String text) =>
    tester.enterText(find.descendant(of: field(label), matching: find.byType(EditableText)), text);

void main() {
  testWidgets('connects to a server', (tester) async {
    final env = await widgetEnv(tester);
    env.server.addCalendar('${testHomeHref}tasks/', displayName: 'Tasks');
    await pumpScreen(tester, env, const AccountScreen());
    await expectLater(find.byType(AccountScreen), matchesGoldenFile('goldens/account.png'));

    env.server.discoveryFailure = const CalDavException(CalDavFailure.unauthorised, 'The server refused the password.');
    await _type(tester, 'Server', testServerUrl);
    await _type(tester, 'Username', 'kees');
    await _type(tester, 'Password', 'wrong');
    await tester.tap(button('Connect'));
    await settleIO(tester);
    expect(find.text('The server refused the password.'), findsOneWidget);

    env.server.discoveryFailure = null;
    await _type(tester, 'Password', 'secret');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settleIO(tester);
    expect(find.text('kees'), findsOneWidget);
    expect(find.text('Synced 9:00 am'), findsOneWidget);
    expect(env.listNamed('Tasks').remoteHref, '${testHomeHref}tasks/');

    await tester.tap(button('Sync now'));
    await settleIO(tester);
    expect(find.text('Synced 9:00 am'), findsOneWidget);
  });

  testWidgets('signs out after confirming', (tester) async {
    final env = await widgetEnv(tester, seed: (env) => env.connect());
    await pumpScreen(tester, env, const AccountScreen());
    await expectLater(find.byType(AccountScreen), matchesGoldenFile('goldens/account_connected.png'));
    await tester.tap(button('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(button('Sign out').last);
    await settleIO(tester);
    expect(button('Connect'), findsOneWidget);
    expect(env.services.account.current(), isNull);
  });
}
