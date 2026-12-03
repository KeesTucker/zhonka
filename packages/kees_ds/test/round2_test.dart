import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

Widget _app(Widget child, {Size size = const Size(390, 844), EdgeInsets viewInsets = EdgeInsets.zero}) => MediaQuery(
  data: MediaQueryData(size: size, viewInsets: viewInsets),
  child: MaterialApp(home: Scaffold(body: Center(child: child))),
);

/// Sizes the test view too, so routes lay out in the same space MediaQuery reports.
void _view(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _stateful(Widget Function(StateSetter setState) build) => StatefulBuilder(builder: (context, setState) => build(setState));

/// Opens an "Add field" form dialog and reports what it resolves with.
Widget _opener({bool dismissible = true, HDialogSize size = HDialogSize.md, required void Function(String?) onResult}) => Builder(
  builder: (context) => TextButton(
    onPressed: () async => onResult(await showHDialog<String>(
      context: context,
      title: 'Add field',
      description: 'Fields appear on every student record.',
      size: size,
      dismissible: dismissible,
      builder: (context) => const SizedBox(height: 120, child: Text('Name')),
      footer: (context) => [
        HButton(variant: HButtonVariant.ghost, size: HDialog.buttonSize(context), onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        HButton(size: HDialog.buttonSize(context), onPressed: () => Navigator.pop(context, 'added'), child: const Text('Add field')),
      ],
    )),
    child: const Text('open'),
  ),
);

/// The row surface around a choice row's title.
BoxDecoration _rowDecoration(WidgetTester tester, String title) =>
    tester.widget<AnimatedContainer>(find.ancestor(of: find.text(title), matching: find.byType(AnimatedContainer)).first).decoration! as BoxDecoration;

Color _border(BoxDecoration d) => (d.border! as Border).top.color;

void main() {
  testWidgets('showHDialog on a phone: inset sheet, primary stacked on top, returns the popped value; close returns null', (tester) async {
    _view(tester, const Size(390, 844));
    String? result = 'unset';
    await tester.pumpWidget(_app(_opener(onResult: (r) => result = r)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    final primary = tester.getRect(find.widgetWithText(HButton, 'Add field'));
    final cancel = tester.getRect(find.widgetWithText(HButton, 'Cancel'));
    expect(primary.bottom, lessThan(cancel.top));
    expect(primary.width, cancel.width);
    // 8 in from the sides, about half the screen tall.
    expect(primary.left, greaterThan(HeroSpacing.s2));
    expect(tester.getRect(find.byType(HSheetHandle)).top, lessThan(844 / 2));
    await tester.tap(find.text('Add field').last);
    await tester.pumpAndSettle();
    expect(result, 'added');

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('showHDialog on a tablet: centred panel at the size width, Cancel then primary; Escape and the scrim close it', (tester) async {
    const size = Size(1024, 768);
    _view(tester, size);
    String? result = 'unset';
    await tester.pumpWidget(_app(_opener(onResult: (r) => result = r), size: size));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsNothing);
    final panel = find.ancestor(of: find.text('Add field').first, matching: find.byType(Container)).last;
    expect(tester.getSize(panel).width, HeroContainer.cXl);
    final cancel = tester.getRect(find.widgetWithText(HButton, 'Cancel'));
    final primary = tester.getRect(find.widgetWithText(HButton, 'Add field'));
    expect(cancel.right, lessThan(primary.left));
    expect(cancel.center.dy, primary.center.dy);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Fields appear on every student record.'), findsNothing);
    expect(result, isNull);

    result = 'unset';
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('a non-dismissible dialog has no close or handle, and ignores the scrim, Escape and back', (tester) async {
    _view(tester, const Size(390, 844));
    String? result = 'unset';
    await tester.pumpWidget(_app(_opener(dismissible: false, onResult: (r) => result = r)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsNothing);
    expect(find.bySemanticsLabel('Close'), findsNothing);
    await tester.tapAt(const Offset(195, 8));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Fields appear on every student record.'), findsOneWidget);
    expect(result, 'unset');
    await tester.tap(find.text('Add field').last);
    await tester.pumpAndSettle();
    expect(result, 'added');
  });

  testWidgets('the phone sheet rides above the keyboard', (tester) async {
    _view(tester, const Size(390, 844));
    const keyboard = 300.0;
    await tester.pumpWidget(_app(_opener(onResult: (_) {}), viewInsets: const EdgeInsets.only(bottom: keyboard)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final cancel = tester.getRect(find.widgetWithText(HButton, 'Cancel'));
    expect(cancel.bottom, lessThanOrEqualTo(844 - keyboard - HeroSpacing.s2));
  });

  testWidgets('HCheckbox.row: the whole row toggles, 48 tall, box leading, tinted when on, red in error, reads checked with its subtitle', (tester) async {
    final handle = tester.ensureSemantics();
    var on = false;
    await tester.pumpWidget(_app(SizedBox(
      width: 358,
      child: _stateful((set) => HCheckbox.row(value: on, label: 'Notify whānau', description: 'They get an email and an app notification', onChanged: (v) => set(() => on = v!))),
    )));
    expect(tester.getSize(find.byType(HCheckbox)).height, greaterThanOrEqualTo(HeroSpacing.s12));
    expect(tester.getCenter(find.byType(HCheckboxMark)).dx, lessThan(tester.getTopLeft(find.text('Notify whānau')).dx));
    expect(_border(_rowDecoration(tester, 'Notify whānau')), HeroColors.bg);
    await tester.tap(find.text('They get an email and an app notification'));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    expect(_border(_rowDecoration(tester, 'Notify whānau')), HeroColors.moss600);
    expect(_rowDecoration(tester, 'Notify whānau').color, HeroColors.surfaceSelected);
    expect(
      tester.getSemantics(find.byType(HCheckbox)),
      containsSemantics(hasCheckedState: true, isChecked: true, isEnabled: true, label: 'Notify whānau, They get an email and an app notification'),
    );

    await tester.pumpWidget(_app(const SizedBox(width: 358, child: HCheckbox.row(value: false, hasError: true, label: 'I have read the support plan', onChanged: null))));
    expect(_border(_rowDecoration(tester, 'I have read the support plan')), HeroColors.borderDanger);
    await tester.tap(find.text('I have read the support plan'));
    expect(tester.getSemantics(find.byType(HCheckbox)), containsSemantics(isEnabled: false));
    handle.dispose();
  });

  testWidgets('HRadioGroup row appearance: rows 8 apart, picks one, reads as a mutually exclusive group', (tester) async {
    final handle = tester.ensureSemantics();
    String? who = 'class';
    await tester.pumpWidget(_app(SizedBox(
      width: 358,
      child: _stateful((set) => HRadioGroup<String>(
        label: 'Who can see this story',
        appearance: HChoiceAppearance.row,
        options: const [
          HOption(value: 'class', label: 'Class', description: 'Students and whānau in Room 7'),
          HOption(value: 'school', label: 'Whole school', description: 'Everyone at Kōwhai School'),
          HOption(value: 'private', label: 'Just me', enabled: false),
        ],
        value: who,
        onChanged: (v) => set(() => who = v),
      )),
    )));
    final rows = find.byType(HRadio<String>);
    expect(rows, findsNWidgets(3));
    expect(tester.getTopLeft(rows.at(1)).dy - tester.getBottomLeft(rows.at(0)).dy, HeroSpacing.s2);
    await tester.tap(find.text('Everyone at Kōwhai School'));
    await tester.pumpAndSettle();
    expect(who, 'school');
    await tester.tap(find.text('Just me'));
    await tester.pumpAndSettle();
    expect(who, 'school');
    expect(
      tester.getSemantics(rows.at(1)),
      containsSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: true, label: 'Whole school, Everyone at Kōwhai School'),
    );
    expect(_border(_rowDecoration(tester, 'Whole school')), HeroColors.moss600);
    expect(_border(_rowDecoration(tester, 'Class')), HeroColors.bg);
    handle.dispose();
  });

  testWidgets('HSwitch.row: switch trailing, toggles from the row, reads toggled, border stays quiet when on', (tester) async {
    final handle = tester.ensureSemantics();
    var on = false;
    await tester.pumpWidget(_app(SizedBox(
      width: 358,
      child: _stateful((set) => HSwitch.row(value: on, label: 'Show attendance to whānau', description: "Families see today's attendance in the app", onChanged: (v) => set(() => on = v))),
    )));
    expect(tester.getCenter(find.byType(HSwitchTrack)).dx, greaterThan(tester.getTopRight(find.text('Show attendance to whānau')).dx));
    await tester.tap(find.text('Show attendance to whānau'));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    expect(tester.getSemantics(find.byType(HSwitch)), containsSemantics(hasToggledState: true, isToggled: true));
    expect(_border(_rowDecoration(tester, 'Show attendance to whānau')), HeroColors.bg);
    handle.dispose();
  });

  testWidgets('HListRow reads its title and subtitle once; static rows are not buttons; choice rows read checked', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(SizedBox(
      width: 358,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        HListGroup(children: [
          HListRow(title: 'Who can see this', subtitle: 'Teachers and the SENCO', onTap: () {}),
          const HListRow(title: 'Next review', trailing: Text('Overdue')),
        ]),
        HListRow.choice(title: 'Amara Obi', subtitle: 'SEN Support', selected: true, onTap: () {}),
      ]),
    )));
    // Exact labels: before the fix the text children were appended ("…SENCO\nWho can see this\nTeachers and the SENCO").
    expect(tester.getSemantics(find.bySemanticsLabel('Who can see this, Teachers and the SENCO')), containsSemantics(isButton: true, hasTapAction: true));
    expect(tester.getSemantics(find.bySemanticsLabel('Next review\nOverdue')), containsSemantics(isButton: false));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Amara Obi, SEN Support')),
      containsSemantics(hasCheckedState: true, isChecked: true, isInMutuallyExclusiveGroup: true, hasTapAction: true),
    );
    handle.dispose();
  });
}
