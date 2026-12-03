import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

Widget _app(Widget child, {Size size = const Size(390, 844)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(home: Scaffold(body: Center(child: child))),
);

void main() {
  testWidgets('HButton shows loading while an async onPressed runs', (tester) async {
    final done = Completer<void>();
    await tester.pumpWidget(_app(HButton(onPressed: () => done.future, loadingLabel: 'Saving', child: const Text('Save'))));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Saving'), findsOneWidget);
    done.complete();
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('HButton is at least 44 tall at every size', (tester) async {
    for (final size in HButtonSize.values) {
      await tester.pumpWidget(_app(HButton(size: size, onPressed: () {}, child: const Text('Go'))));
      expect(tester.getSize(find.byType(HButton)).height, greaterThanOrEqualTo(HeroSpacing.targetMin));
    }
  });

  testWidgets('a disabled HButton ignores taps', (tester) async {
    await tester.pumpWidget(_app(const HButton(child: Text('Off'))));
    await tester.tap(find.text('Off'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('HSegmented changes, and clears on a second tap', (tester) async {
    String? value;
    await tester.pumpWidget(StatefulBuilder(
      builder: (context, setState) => _app(SizedBox(
        width: 300,
        child: HSegmented<String>(
          value: value,
          onChanged: (v) => setState(() => value = v),
          onCleared: () => setState(() => value = null),
          options: const [HSegmentedOption(value: 'a', label: 'Concern'), HSegmentedOption(value: 'b', label: 'Progress')],
        ),
      )),
    ));
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(value, 'b');
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(value, isNull);
  });

  testWidgets('HPersonTag never renders an empty pill', (tester) async {
    await tester.pumpWidget(_app(const HPersonTag(name: '')));
    expect(find.text('Unknown staff'), findsOneWidget);
  });

  testWidgets('HAvatar falls back to initials', (tester) async {
    await tester.pumpWidget(_app(const HAvatar(name: 'Amara Obi', size: HAvatarSize.lg)));
    expect(find.text('AO'), findsOneWidget);
  });

  testWidgets('HListRow navigation rows show a caret only when they open something', (tester) async {
    await tester.pumpWidget(_app(HListGroup(children: [
      HListRow(title: 'Opens', onTap: () {}),
      const HListRow(title: 'Static'),
    ])));
    expect(find.byIcon(PhosphorIconsRegular.caretRight), findsOneWidget);
  });

  testWidgets('a new HToast replaces the current one and the action runs', (tester) async {
    var undone = false;
    await tester.pumpWidget(_app(Builder(
      builder: (context) => Column(mainAxisSize: MainAxisSize.min, children: [
        TextButton(onPressed: () => HToast.show(context, message: 'First'), child: const Text('one')),
        TextButton(
          onPressed: () => HToast.show(context, message: 'Note enhanced', action: HToastAction(label: 'Undo', onPressed: () => undone = true)),
          child: const Text('two'),
        ),
      ]),
    )));
    await tester.tap(find.text('one'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('two'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('First'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, isTrue);
    expect(find.text('Note enhanced'), findsNothing);
  });

  testWidgets('HDialog.confirm returns true on confirm and false on cancel', (tester) async {
    bool? result;
    await tester.pumpWidget(_app(Builder(
      builder: (context) => TextButton(
        onPressed: () async => result = await HDialog.confirm(context, title: 'Delete this session?', confirmLabel: 'Delete session', destructive: true),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete session'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('HBanner failed is the only coloured state', (tester) async {
    await tester.pumpWidget(_app(const HBanner(state: HBannerState.failed, title: "Couldn't generate 1 moment")));
    final box = tester.widget<AnimatedContainer>(find.descendant(of: find.byType(HBanner), matching: find.byType(AnimatedContainer)).first);
    expect((box.decoration as BoxDecoration).color, HeroColors.dangerBg);
  });
}
