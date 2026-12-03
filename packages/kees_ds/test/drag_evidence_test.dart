import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

Widget _app(Widget child, {Size size = const Size(1000, 800)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  group('HDraggable and HDropZone', () {
    Widget board({required ValueChanged<String> onDrop, bool Function(String)? accepts, Size? size}) => _app(
      size: size ?? const Size(1000, 800),
      Column(
        children: [
          HDropZone<String>(
            onDrop: onDrop,
            accepts: accepts,
            label: 'Drop to add',
            child: const SizedBox(width: 300, height: 120, child: Text('Field')),
          ),
          const SizedBox(height: 200),
          const HDraggable<String>(
            data: 'moment-1',
            semanticLabel: 'Moment, Mon 13 Oct',
            child: SizedBox(width: 200, height: 60, child: Text('Card')),
          ),
        ],
      ),
    );

    testWidgets('on touch, a hold then a drag drops the data on the zone', (tester) async {
      String? dropped;
      await tester.pumpWidget(board(onDrop: (d) => dropped = d));
      final from = tester.getCenter(find.text('Card'));
      final to = tester.getCenter(find.text('Field'));
      final gesture = await tester.startGesture(from);
      await tester.pump(HDraggable.touchDelay + const Duration(milliseconds: 50));
      await gesture.moveTo(Offset.lerp(from, to, 0.5)!);
      await tester.pump();
      expect(HDraggable.active.value, 'moment-1');
      await gesture.moveTo(to);
      await tester.pump();
      expect(find.text('Drop to add'), findsOneWidget, reason: 'the hovered zone names itself');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(dropped, 'moment-1');
      expect(HDraggable.active.value, isNull);
    });

    testWidgets('a zone that refuses the data stays idle and does not drop', (tester) async {
      String? dropped;
      await tester.pumpWidget(board(onDrop: (d) => dropped = d, accepts: (_) => false));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Card')));
      await tester.pump(HDraggable.touchDelay + const Duration(milliseconds: 50));
      await gesture.moveTo(tester.getCenter(find.text('Field')));
      await tester.pump();
      expect(find.text('Drop to add'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(dropped, isNull);
    });

    testWidgets('touch below md is off unless asked for: the child is plain', (tester) async {
      await tester.pumpWidget(board(onDrop: (_) {}, size: const Size(390, 800)));
      expect(find.byType(LongPressDraggable<String>), findsNothing);
      expect(find.byType(Draggable<String>), findsNothing);
    });
  });

  group('HEvidenceCard', () {
    testWidgets('shows the meta, the words, the source when there is no photo, and taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          HEvidenceCard(
            meta: 'Tue 30 Sep · Reading',
            text: 'Said reading is hard when the words jump.',
            source: 'Typed',
            tone: HEvidenceTone.negative,
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('Tue 30 Sep · Reading'), findsOneWidget);
      expect(find.text('Typed'), findsOneWidget);
      await tester.tap(find.text('Said reading is hard when the words jump.'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(taps, 1);
    });

    testWidgets('a photo replaces the source line, and added shows a check', (tester) async {
      await tester.pumpWidget(
        _app(
          const HEvidenceCard(
            meta: 'Mon 13 Oct',
            text: 'asked for ear defenders',
            source: 'Typed',
            image: ColoredBox(color: HeroColors.chalk100, key: Key('photo')),
            added: true,
          ),
        ),
      );
      expect(find.byKey(const Key('photo')), findsOneWidget);
      expect(find.text('Typed'), findsNothing);
      expect(find.byIcon(PhosphorIconsBold.check), findsOneWidget);
    });

    testWidgets('compact with onRemove puts a remove button in place of the handle', (tester) async {
      var removed = false;
      await tester.pumpWidget(
        _app(HEvidenceCard(meta: 'Mon', text: 'Words', compact: true, draggable: true, onRemove: () => removed = true)),
      );
      expect(find.byIcon(PhosphorIconsRegular.dotsSixVertical), findsNothing);
      await tester.tap(find.byIcon(PhosphorIconsRegular.x));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(removed, isTrue);
    });
  });

  group('HProgressRing', () {
    testWidgets('reports its value and colours the label green when done', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(const HProgressRing(value: 1, semanticLabel: 'Section A', child: Text('A'))));
      await tester.pumpAndSettle();
      final style = tester.widget<DefaultTextStyle>(
        find.ancestor(of: find.text('A'), matching: find.byType(DefaultTextStyle)).first,
      );
      expect(style.style.color, HeroColors.successText);
      expect(tester.getSemantics(find.bySemanticsLabel('Section A')).value, '100%');
      semantics.dispose();
    });
  });
}
