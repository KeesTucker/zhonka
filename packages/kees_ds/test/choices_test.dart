import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

Widget _app(Widget child, {Size size = const Size(390, 844)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(home: Scaffold(body: Center(child: child))),
);

/// Rebuilds [build] with fresh state on every setState, so controlled widgets can be tapped.
Widget _stateful(Widget Function(StateSetter setState) build) => StatefulBuilder(builder: (context, setState) => build(setState));

void main() {
  testWidgets('HCheckbox toggles from its label, is 44 tall, and reports checked and mixed', (tester) async {
    final handle = tester.ensureSemantics();
    bool? value = false;
    await tester.pumpWidget(_app(_stateful((set) => HCheckbox(value: value, tristate: true, label: 'Notify whānau', onChanged: (v) => set(() => value = v)))));
    expect(tester.getSize(find.byType(HCheckbox)).height, greaterThanOrEqualTo(HeroSpacing.targetMin));
    await tester.tap(find.text('Notify whānau'));
    await tester.pump();
    expect(value, isTrue);
    expect(tester.getSemantics(find.byType(HCheckbox)), containsSemantics(hasCheckedState: true, isChecked: true, isEnabled: true, label: 'Notify whānau'));

    // Mixed reads as mixed, and a tap turns it on (as a native indeterminate checkbox).
    value = null;
    await tester.pumpWidget(_app(_stateful((set) => HCheckbox(value: value, tristate: true, label: 'All students', onChanged: (v) => set(() => value = v)))));
    expect(tester.getSemantics(find.byType(HCheckbox)), containsSemantics(isCheckStateMixed: true, isChecked: false));
    await tester.tap(find.text('All students'));
    await tester.pump();
    expect(value, isTrue);
    handle.dispose();
  });

  testWidgets('a disabled HCheckbox ignores taps and reads as disabled', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const HCheckbox(value: false, onChanged: null, label: 'Attendance', description: 'Only admins can change this')));
    await tester.tap(find.text('Attendance'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getSemantics(find.byType(HCheckbox)), containsSemantics(isEnabled: false, label: 'Attendance, Only admins can change this'));
    handle.dispose();
  });

  testWidgets('HRadioGroup picks one, reads as a mutually exclusive group, and validates in a Form', (tester) async {
    final handle = tester.ensureSemantics();
    final form = GlobalKey<FormState>();
    String? term;
    await tester.pumpWidget(_app(_stateful((set) => Form(
      key: form,
      child: HRadioGroup<String>(
        label: 'Report period',
        options: const [HOption(value: 't2', label: 'Term 2'), HOption(value: 't3', label: 'Term 3')],
        value: term,
        onChanged: (v) => set(() => term = v),
        validator: HValidators.requiredValue('Choose a report period'),
      ),
    ))));
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Choose a report period'), findsOneWidget);

    await tester.tap(find.text('Term 3'));
    await tester.pump();
    expect(term, 't3');
    expect(find.text('Choose a report period'), findsNothing);
    expect(form.currentState!.validate(), isTrue);
    expect(
      tester.getSemantics(find.widgetWithText(HRadio<String>, 'Term 3')),
      containsSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: true),
    );
    handle.dispose();
  });

  testWidgets('HSwitch toggles from anywhere on its row and reads as toggled', (tester) async {
    final handle = tester.ensureSemantics();
    var on = false;
    await tester.pumpWidget(_app(_stateful((set) => HSwitch(value: on, label: 'Show in portal', description: 'Families see this in the app', onChanged: (v) => set(() => on = v)))));
    expect(tester.getSize(find.byType(HSwitch)).height, greaterThanOrEqualTo(HeroSpacing.targetMin));
    await tester.tap(find.text('Families see this in the app'));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    expect(tester.getSemantics(find.byType(HSwitch)), containsSemantics(hasToggledState: true, isToggled: true));
    handle.dispose();
  });

  testWidgets('a filter HChip is 32 tall, answers taps 6px outside it, and labels its count', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(_app(HChip(label: 'Concern', count: 3, selected: true, onTap: () => taps++)));
    final rect = tester.getRect(find.byType(HChip));
    expect(rect.height, HeroSpacing.s8);
    await tester.tapAt(rect.topCenter - const Offset(0, 5));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.getSemantics(find.bySemanticsLabel('Concern, 3')), containsSemantics(isButton: true, isSelected: true, isEnabled: true));
    handle.dispose();
  });

  testWidgets('HChip.input removes only from its X, labelled "Remove <name>"', (tester) async {
    final handle = tester.ensureSemantics();
    var removed = 0;
    await tester.pumpWidget(_app(HChip.input(label: 'Aroha Ngata', avatar: const HAvatar(name: 'Aroha Ngata', size: HAvatarSize.sm), onRemove: () => removed++)));
    await tester.tap(find.text('Aroha Ngata'));
    await tester.pumpAndSettle();
    expect(removed, 0);
    expect(find.bySemanticsLabel('Remove Aroha Ngata'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Remove Aroha Ngata'));
    await tester.pumpAndSettle();
    expect(removed, 1);
    handle.dispose();
  });

  testWidgets('HChipGroup toggles a set, clears in single mode, and validates after a change', (tester) async {
    var areas = <String>{'comm'};
    const options = [HChipOption(value: 'comm', label: 'Communication'), HChipOption(value: 'sensory', label: 'Sensory')];
    await tester.pumpWidget(_app(_stateful((set) => HChipGroup<String>(
      label: 'Areas of need',
      options: options,
      selected: areas,
      onChanged: (next) => set(() => areas = next),
      validator: HValidators.requiredSet('Choose at least one area of need'),
    ))));
    await tester.tap(find.text('Sensory'));
    await tester.pumpAndSettle();
    expect(areas, {'comm', 'sensory'});
    await tester.tap(find.text('Communication'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sensory'));
    await tester.pumpAndSettle();
    expect(areas, isEmpty);
    expect(find.text('Choose at least one area of need'), findsOneWidget);

    String? filter;
    await tester.pumpWidget(_app(_stateful((set) => HChipGroup<String>(
      label: 'Show',
      single: true,
      options: options,
      selected: {?filter},
      onChanged: (next) => set(() => filter = next.isEmpty ? null : next.first),
    ))));
    await tester.tap(find.text('Sensory'));
    await tester.pumpAndSettle();
    expect(filter, 'sensory');
    await tester.tap(find.text('Sensory'));
    await tester.pumpAndSettle();
    expect(filter, isNull);
  });
}
