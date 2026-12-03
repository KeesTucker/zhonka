import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

Widget _app(Widget child, {Size size = const Size(390, 844)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(home: Scaffold(body: Center(child: child))),
);

/// Sizes the test view too, so routes lay out in the same space MediaQuery reports.
void _view(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _opener({bool allowSidePeek = true, required void Function(String?) onResult}) => Builder(
  builder: (context) => TextButton(
    onPressed: () async => onResult(await showHSidePeek<String>(
      context,
      allowSidePeek: allowSidePeek,
      builder: (context) => HSidePeek(
        title: 'Aroha Tane',
        description: 'Year 6 · Room 12 Kōwhai',
        footer: [
          HButton(variant: HButtonVariant.ghost, onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          HButton(onPressed: () => Navigator.pop(context, 'saved'), child: const Text('Save')),
        ],
        child: const Text('Support plan'),
      ),
    )),
    child: const Text('open'),
  ),
);

void main() {
  testWidgets('a dismissible HAlert fades out, removes itself and calls onDismiss', (tester) async {
    var dismissed = 0;
    await tester.pumpWidget(_app(HAlert(title: 'Reports open on Monday', body: 'Teachers can start drafting.', dismissible: true, onDismiss: () => dismissed++)));
    await tester.tap(find.bySemanticsLabel('Dismiss'));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
    expect(find.text('Reports open on Monday'), findsNothing);
  });

  testWidgets('a collapsible HAlert folds to its title and reports expanded state', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const HAlert(tone: HAlertTone.warning, title: '3 students missing a guardian contact', body: 'Add details before reports are sent home.', collapsible: true, initiallyCollapsed: true)));
    expect(find.bySemanticsLabel('Show more'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Show more')), containsSemantics(label: 'Show more', isButton: true, hasExpandedState: true, isExpanded: false));
    expect(find.bySemanticsLabel('Add details before reports are sent home.'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Show more'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.bySemanticsLabel('Show less')), containsSemantics(hasExpandedState: true, isExpanded: true));
    expect(find.bySemanticsLabel('Add details before reports are sent home.'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('HAlert actions are 44 tall, fire, and the warning primary is cone700', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(SizedBox(
      width: 358,
      child: HAlert(
        tone: HAlertTone.warning,
        title: '3 students missing a guardian contact',
        primaryAction: HAlertAction(label: 'Add contacts', onPressed: () => taps.add('primary')),
        secondaryAction: HAlertAction(label: 'See who', onPressed: () => taps.add('secondary')),
      ),
    )));
    for (final label in ['Add contacts', 'See who']) {
      expect(tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(HPressable))).height, greaterThanOrEqualTo(HeroSpacing.targetMin));
    }
    final face = tester.widget<AnimatedContainer>(find.ancestor(of: find.text('Add contacts'), matching: find.byType(AnimatedContainer)).first);
    expect((face.decoration as BoxDecoration).color, HeroColors.cone700);
    await tester.tap(find.text('Add contacts'));
    await tester.tap(find.text('See who'));
    await tester.pumpAndSettle();
    expect(taps, ['primary', 'secondary']);
  });

  testWidgets('an announced danger HAlert is read assertively; a static one is not announced', (tester) async {
    final events = <Map<Object?, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (message) async {
      events.add(message! as Map<Object?, Object?>);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, null));
    await tester.pumpWidget(_app(const HAlert(tone: HAlertTone.info, title: 'Reports open on Monday')));
    await tester.pump();
    expect(events.where((e) => e['type'] == 'announce'), isEmpty);
    await tester.pumpWidget(_app(const HAlert(key: ValueKey('b'), tone: HAlertTone.danger, title: 'Sync with the Ministry failed', announce: true)));
    await tester.pump();
    final announce = events.singleWhere((e) => e['type'] == 'announce');
    final data = announce['data']! as Map<Object?, Object?>;
    expect(data['message'], 'Sync with the Ministry failed');
    expect(data['assertiveness'], Assertiveness.assertive.index);
  });

  testWidgets('HPanel pads 24 by default, fills a bounded space and scrolls', (tester) async {
    await tester.pumpWidget(_app(const SizedBox(width: 300, height: 200, child: HPanel(child: SizedBox(height: 600, child: Text('Room 12 Kōwhai'))))));
    expect(tester.getSize(find.byType(HPanel)), const Size(300, 200));
    expect(tester.getTopLeft(find.text('Room 12 Kōwhai')) - tester.getTopLeft(find.byType(HPanel)), const Offset(HeroSpacing.s6, HeroSpacing.s6));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('below 1024 the SidePeek is a full-height sheet with a handle; Save resolves the route', (tester) async {
    _view(tester, const Size(390, 844));
    String? result;
    await tester.pumpWidget(_app(_opener(onResult: (r) => result = r)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsOneWidget);
    final sheet = tester.getRect(find.byType(HSidePeek));
    expect(sheet.top, HeroSpacing.s16);
    expect(sheet.width, 390);
    // Close on the left in the sheet.
    expect(tester.getCenter(find.bySemanticsLabel('Close').last).dx, lessThan(195));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result, 'saved');
    expect(find.byType(HSidePeek), findsNothing);
  });

  testWidgets('from 1024 the SidePeek is a side peek 8 from the right; tapping the scrim closes it', (tester) async {
    const size = Size(1280, 800);
    _view(tester, size);
    String? result = 'unset';
    await tester.pumpWidget(_app(_opener(onResult: (r) => result = r), size: size));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsNothing);
    final peek = tester.getRect(find.byType(HSidePeek));
    expect(peek.width, HeroLayout.sidePeek);
    expect(peek.right, size.width - HeroSpacing.s2);
    expect(peek.top, HeroSpacing.s2);
    expect(tester.getCenter(find.bySemanticsLabel('Close').last).dx, greaterThan(peek.center.dx));
    await tester.tapAt(const Offset(100, 400));
    await tester.pumpAndSettle();
    expect(find.byType(HSidePeek), findsNothing);
    expect(result, isNull);
  });

  testWidgets('allowSidePeek false keeps the sheet at every width', (tester) async {
    const size = Size(1280, 800);
    _view(tester, size);
    await tester.pumpWidget(_app(_opener(allowSidePeek: false, onResult: (_) {}), size: size));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(HSheetHandle), findsOneWidget);
    expect(tester.getRect(find.byType(HSidePeek)).width, size.width);
  });
}
