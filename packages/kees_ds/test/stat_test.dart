import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';

Widget _app(Widget child, {HeroPalette palette = HeroPalette.light}) => HeroTheme(
  palette: palette,
  child: MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 300, child: child)))),
);

Color? _colourOf(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('a stat is its label on its value, read as one item', (tester) async {
    await tester.pumpWidget(_app(const HStat(label: 'Ping', value: '12 ms')));
    expect(_colourOf(tester, 'Ping'), HeroPalette.light.textMuted);
    expect(_colourOf(tester, '12 ms'), HeroPalette.light.text);
    expect(tester.getSemantics(find.byType(HStat)).label, 'Ping, 12 ms');
  });

  testWidgets('a tone colours the value only', (tester) async {
    await tester.pumpWidget(_app(const HStat(label: 'Packet loss', value: '4%', tone: HStatTone.danger)));
    expect(_colourOf(tester, '4%'), HeroPalette.light.dangerText);
    expect(_colourOf(tester, 'Packet loss'), HeroPalette.light.textMuted);
  });

  testWidgets('dark mode uses the dark text colours', (tester) async {
    await tester.pumpWidget(_app(const HStat(label: 'Ping', value: '12 ms', tone: HStatTone.success), palette: HeroPalette.dark));
    expect(_colourOf(tester, '12 ms'), HeroPalette.dark.successText);
  });

  testWidgets('copyable copies the value and says so, then the label returns', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.pumpWidget(_app(const HStat(label: 'IP address', value: '192.168.1.20', copyable: true)));
    expect(tester.getSemantics(find.byType(HStat)).label, 'IP address, 192.168.1.20, copy');
    expect(tester.getSize(find.byType(HStat)).height, greaterThanOrEqualTo(HeroSpacing.targetMin));
    await tester.tap(find.byType(HStat));
    await tester.pump();
    expect(copied, '192.168.1.20');
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('IP address'), findsOneWidget);
  });

  testWidgets('the grid makes equal columns with the spec gaps', (tester) async {
    await tester.pumpWidget(_app(const HStatGrid(children: [
      HStat(label: 'A', value: '1'),
      HStat(label: 'B', value: '2'),
      HStat(label: 'C', value: '3'),
    ])));
    final a = tester.getRect(find.ancestor(of: find.text('A'), matching: find.byType(HStat)));
    final b = tester.getRect(find.ancestor(of: find.text('B'), matching: find.byType(HStat)));
    final c = tester.getRect(find.ancestor(of: find.text('C'), matching: find.byType(HStat)));
    expect(b.left - a.right, HeroSpacing.s4);
    expect(a.width, b.width);
    expect(c.top - a.bottom, HeroSpacing.s3);
    expect(c.left, a.left);
  });
}
