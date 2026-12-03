import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

Widget _app(Widget child, {HeroPalette palette = HeroPalette.light}) => HeroTheme(
  palette: palette,
  child: MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 220, child: child)))),
);

/// A slider that keeps its own value, recording every report.
class _Host extends StatefulWidget {
  final double initial;
  final double? step;
  final List<double> changes;
  final List<double> ends;
  const _Host({this.initial = 0.5, this.step, required this.changes, required this.ends});

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late double value = widget.initial;

  @override
  Widget build(BuildContext context) => HSlider(
    label: 'Volume',
    value: value,
    step: widget.step,
    valueLabel: '${(value * 100).round()}%',
    onChanged: (v) {
      widget.changes.add(v);
      setState(() => value = v);
    },
    onChangeEnd: widget.ends.add,
  );
}

void main() {
  testWidgets('shows the label and value, and is announced as a slider', (tester) async {
    await tester.pumpWidget(_app(_Host(changes: [], ends: [])));
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    final node = tester.getSemantics(find.byType(HSlider));
    expect(node.label, 'Volume');
    expect(node.value, '50%');
  });

  testWidgets('a tap on the track jumps there and reports the end', (tester) async {
    final changes = <double>[], ends = <double>[];
    await tester.pumpWidget(_app(_Host(initial: 0, changes: changes, ends: ends)));
    final box = tester.getRect(find.byType(GestureDetector).last);
    // The track is inset by half the 20 thumb, so its end is 10 in from the right.
    await tester.tapAt(Offset(box.right - 10, box.center.dy));
    await tester.pump();
    expect(changes.last, closeTo(1, 0.001));
    expect(ends.single, closeTo(1, 0.001));
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('dragging follows the pointer and reports the end once', (tester) async {
    final changes = <double>[], ends = <double>[];
    await tester.pumpWidget(_app(_Host(initial: 0, changes: changes, ends: ends)));
    final box = tester.getRect(find.byType(GestureDetector).last);
    final gesture = await tester.startGesture(Offset(box.left + 10, box.center.dy));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(60, 0));
    await gesture.up();
    await tester.pump();
    expect(changes.length, greaterThan(1));
    expect(changes.last, closeTo(0.5, 0.01)); // 100 of the 200 usable
    expect(ends.length, 1);
  });

  testWidgets('step snaps the value', (tester) async {
    final changes = <double>[];
    await tester.pumpWidget(_app(_Host(initial: 0, step: 0.25, changes: changes, ends: [])));
    final box = tester.getRect(find.byType(GestureDetector).last);
    await tester.tapAt(Offset(box.left + 10 + 200 * 0.3, box.center.dy));
    await tester.pump();
    expect(changes.last, 0.25);
  });

  testWidgets('keys step, page, and jump to the ends', (tester) async {
    final changes = <double>[], ends = <double>[];
    await tester.pumpWidget(_app(_Host(changes: changes, ends: ends)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(changes.last, closeTo(0.55, 0.001)); // a twentieth of the range
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    expect(changes.last, closeTo(0.45, 0.001));
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(changes.last, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(changes.last, 0);
    expect(ends, hasLength(4));
  });

  testWidgets('screen reader increase and decrease step it', (tester) async {
    final changes = <double>[];
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(_Host(changes: changes, ends: [])));
    final slider = find.semantics.byLabel('Volume');
    tester.semantics.increase(slider);
    await tester.pump();
    expect(changes.last, closeTo(0.55, 0.001));
    tester.semantics.decrease(slider);
    await tester.pump();
    expect(changes.last, closeTo(0.5, 0.001));
    handle.dispose();
  });

  testWidgets('without onChanged it is disabled and ignores taps', (tester) async {
    await tester.pumpWidget(_app(const HSlider(label: 'Volume', value: 0.2, onChanged: null)));
    final box = tester.getRect(find.byType(GestureDetector).last);
    await tester.tapAt(Offset(box.right - 10, box.center.dy));
    await tester.pump();
    final opacity = tester.widget<Opacity>(find.descendant(of: find.byType(HSlider), matching: find.byType(Opacity)).first);
    expect(opacity.opacity, HeroOpacity.disabled);
  });

  testWidgets('hideLabel keeps the label for screen readers only', (tester) async {
    await tester.pumpWidget(_app(HSlider(label: 'Volume', hideLabel: true, value: 0.2, onChanged: (_) {})));
    expect(find.text('Volume'), findsNothing);
    expect(tester.getSemantics(find.byType(HSlider)).label, 'Volume');
  });

  testWidgets('dark mode paints the dark track and primary', (tester) async {
    await tester.pumpWidget(_app(HSlider(value: 0.5, onChanged: (_) {}), palette: HeroPalette.dark));
    final fills = tester
        .widgetList<Container>(find.descendant(of: find.byType(HSlider), matching: find.byType(Container)))
        .map((c) => (c.decoration as BoxDecoration?)?.color)
        .toSet();
    expect(fills, containsAll([HeroPalette.dark.track, HeroPalette.dark.primary]));
  });
}
