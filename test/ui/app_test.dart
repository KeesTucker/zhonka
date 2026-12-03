import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/ui/app.dart';
import 'package:zhonka/ui/screens/home_screen.dart';

import '../helpers.dart';

void main() {
  testWidgets('the app opens on the home screen and syncs on resume', (tester) async {
    final env = await widgetEnv(tester, seed: (env) => env.connect());
    final putsBefore = env.server.puts;
    await tester.pumpWidget(ZhonkaApp(services: env.services));
    await settleIO(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);

    await tester.runAsync(() => env.addTask('From the phone', listId: env.listNamed('Tasks').id));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleIO(tester);
    expect(env.server.puts, greaterThan(putsBefore));
  });
}
