import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

Widget _app(Widget child, {Size size = const Size(390, 844)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(home: Scaffold(body: Center(child: child))),
);

const _years = [
  HOption(value: 5, label: 'Year 5'),
  HOption(value: 6, label: 'Year 6'),
  HOption(value: 7, label: 'Year 7'),
  HOption(value: 8, label: 'Year 8'),
  HOption(value: 9, label: 'Year 9'),
  HOption(value: 10, label: 'Year 10'),
];

void main() {
  testWidgets('HTextField reports typing and follows a value set from outside', (tester) async {
    var value = '';
    late StateSetter set;
    await tester.pumpWidget(StatefulBuilder(builder: (context, setState) {
      set = setState;
      return _app(SizedBox(width: 358, child: HTextField(label: 'Session title', value: value, onChanged: (v) => setState(() => value = v))));
    }));
    await tester.enterText(find.byType(CupertinoTextField), 'Kapa haka');
    await tester.pump();
    expect(value, 'Kapa haka');
    set(() => value = 'Swimming');
    await tester.pump();
    expect(find.text('Swimming'), findsOneWidget);
    final controller = tester.widget<CupertinoTextField>(find.byType(CupertinoTextField)).controller!;
    expect(controller.selection, const TextSelection.collapsed(offset: 8));
  });

  testWidgets('HTextField validates after interaction, inside a Form, and an explicit error wins', (tester) async {
    final form = GlobalKey<FormState>();
    String? error;
    late StateSetter set;
    await tester.pumpWidget(StatefulBuilder(builder: (context, setState) {
      set = setState;
      return _app(SizedBox(
        width: 358,
        child: Form(
          key: form,
          child: HTextField(label: 'Session title', helper: 'Shown on the timetable', error: error, validator: HValidators.required('Enter a session title')),
        ),
      ));
    }));
    expect(find.text('Enter a session title'), findsNothing);
    expect(find.text('Shown on the timetable'), findsOneWidget);
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter a session title'), findsOneWidget);
    expect(find.text('Shown on the timetable'), findsNothing);
    await tester.enterText(find.byType(CupertinoTextField), 'Kapa haka');
    await tester.pump();
    expect(find.text('Enter a session title'), findsNothing);
    set(() => error = 'That title is already on the timetable');
    await tester.pump();
    expect(find.text('That title is already on the timetable'), findsOneWidget);
  });

  testWidgets('HTextField is a 48 box at lg and a 44 target at md', (tester) async {
    await tester.pumpWidget(_app(const SizedBox(width: 358, child: HTextField(label: 'Name', hideLabel: true))));
    expect(tester.getSize(find.byType(HFieldBox)).height, HeroSpacing.s12);
    await tester.pumpWidget(_app(const SizedBox(width: 358, child: HTextField(label: 'Name', hideLabel: true, size: HFieldSize.md))));
    expect(tester.getSize(find.byType(HFieldBox)).height, HeroSpacing.s10);
    expect(tester.getSize(find.byType(HTextField)).height, greaterThanOrEqualTo(HeroSpacing.targetMin));
  });

  testWidgets('HTextarea counts characters and stops at maxLength', (tester) async {
    await tester.pumpWidget(_app(const SizedBox(width: 358, child: HTextarea(label: 'Teacher comment', maxLength: 10))));
    expect(find.text('0 / 10'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), 'Aroha shared her ideas');
    await tester.pump();
    expect(find.text('10 / 10'), findsOneWidget);
    expect(find.text('Teacher comment'), findsOneWidget);
  });

  testWidgets('HSearch shows a clear button once there is text; clear and Escape empty it', (tester) async {
    var value = '';
    var cleared = 0;
    await tester.pumpWidget(StatefulBuilder(builder: (context, setState) => _app(SizedBox(
      width: 358,
      child: HSearch(label: 'Search students', value: value, onChanged: (v) => setState(() => value = v), onClear: () => cleared++),
    ))));
    expect(find.bySemanticsLabel('Clear search'), findsNothing);
    await tester.enterText(find.byType(CupertinoTextField), 'Aroha');
    await tester.pump();
    expect(find.bySemanticsLabel('Clear search'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear search'));
    await tester.pumpAndSettle();
    expect(value, '');
    expect(cleared, 1);
    expect(find.bySemanticsLabel('Clear search'), findsNothing);

    await tester.enterText(find.byType(CupertinoTextField), 'Mere');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(value, '');
    expect(cleared, 2);
  });

  testWidgets('HSelect opens a sheet on a phone; picking closes it and reports the value', (tester) async {
    int? value;
    await tester.pumpWidget(StatefulBuilder(builder: (context, setState) => _app(SizedBox(
      width: 358,
      child: HSelect<int>(label: 'Year level', placeholder: 'Choose a year level', options: _years, value: value, onChanged: (v) => setState(() => value = v)),
    ))));
    expect(find.text('Choose a year level'), findsOneWidget);
    expect(tester.getSemantics(find.byType(FocusableActionDetector).first), matchesSemantics(isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true, value: 'Choose a year level', isFocusable: true));
    await tester.tap(find.text('Choose a year level'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsOneWidget);
    expect(find.byType(HListRow), findsNWidgets(_years.length));
    await tester.tap(find.text('Year 7'));
    await tester.pumpAndSettle();
    expect(value, 7);
    expect(find.byType(HListRow), findsNothing);
    expect(find.text('Year 7'), findsOneWidget);
  });

  testWidgets('HSelect is a centred panel on a tablet, is disabled without onChanged, and validates in a Form', (tester) async {
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(_app(
      Form(
        key: form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 358, child: HSelect<int>(label: 'Year level', placeholder: 'Choose a year level', options: _years, onChanged: (_) {}, validator: HValidators.requiredValue('Choose a year level to continue'))),
          const SizedBox(width: 358, child: HSelect<int>(label: 'Class', placeholder: 'Choose a class', options: _years)),
        ]),
      ),
      size: const Size(1024, 768),
    ));
    await tester.tap(find.text('Choose a class'));
    await tester.pumpAndSettle();
    expect(find.byType(HListRow), findsNothing);

    await tester.tap(find.text('Choose a year level'));
    await tester.pumpAndSettle();
    expect(find.byType(HListRow), findsNWidgets(_years.length));
    expect(find.byType(HSheetHandle), findsNothing);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(find.byType(HListRow), findsNothing);

    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Choose a year level to continue'), findsOneWidget);
  });
}
