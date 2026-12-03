import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

Widget _app(Widget child, {HeroPalette palette = HeroPalette.dark, Size size = const Size(390, 844)}) => HeroTheme(
  palette: palette,
  child: MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(home: Scaffold(body: Center(child: child))),
  ),
);

/// Every colour painted under [of]: box fills and borders, icons and text.
Set<Color> _colours(WidgetTester tester, Finder of) {
  final out = <Color>{};
  void decoration(Decoration? d) {
    if (d is! BoxDecoration) return;
    if (d.color != null) out.add(d.color!);
    final b = d.border;
    if (b is Border) out.addAll([b.top.color, b.bottom.color, b.left.color, b.right.color]);
  }

  for (final e in find.descendant(of: of, matching: find.byWidgetPredicate((_) => true), matchRoot: true).evaluate()) {
    final w = e.widget;
    if (w is Container) decoration(w.decoration);
    if (w is AnimatedContainer) decoration(w.decoration);
    if (w is DecoratedBox) decoration(w.decoration);
    if (w is ColoredBox) out.add(w.color);
    if (w is Icon && w.color != null) out.add(w.color!);
    if (w is RichText && w.text.style?.color != null) out.add(w.text.style!.color!);
  }
  return out;
}

void main() {
  group('HeroPalette', () {
    testWidgets('HeroTheme.of is light without a HeroTheme above', (tester) async {
      late HeroPalette seen;
      await tester.pumpWidget(Builder(builder: (context) {
        seen = HeroTheme.of(context);
        return const SizedBox();
      }));
      expect(seen, same(HeroPalette.light));
    });

    test('light is HeroColors', () {
      const p = HeroPalette.light;
      expect(p.isDark, isFalse);
      expect([p.bg, p.text, p.primary, p.moss600, p.bark700, p.crayonTeal100], [HeroColors.bg, HeroColors.text, HeroColors.primary, HeroColors.moss600, HeroColors.bark700, HeroColors.crayonTeal100]);
      expect(p.shadowFly, HeroShadows.fly);
      expect(p.opacityScrim, HeroOpacity.scrim);
    });

    test('dark: semantic colours from HeroColorsDark, hue steps mirrored (colour.md, Dark mode)', () {
      const p = HeroPalette.dark;
      expect(p.isDark, isTrue);
      expect(p.bg, HeroColorsDark.bg);
      expect(p.surface, HeroColors.chalk850);
      expect(p.text, HeroColors.moss50);
      expect(p.primary, HeroColors.moss400);
      expect(p.textOnPrimary, HeroColors.moss950);
      expect(p.dangerBg, HeroColors.redpen950);
      // 1000 minus the step
      expect([p.moss50, p.moss600, p.moss700, p.redpen600, p.tick100, p.crayonTeal100, p.crayonTeal700], [HeroColors.moss950, HeroColors.moss400, HeroColors.moss300, HeroColors.redpen400, HeroColors.tick900, HeroColors.crayonTeal900, HeroColors.crayonTeal300]);
      expect(p.shadowFly, HeroShadowsDark.fly);
      expect(p.opacityScrim, HeroOpacityDark.scrim);
    });

    test('dark: the exceptions keep their light steps', () {
      const p = HeroPalette.dark;
      // bark fills (300 to 600) are a brand moment; its tints and text mirror like any hue
      expect([p.bark300, p.bark400, p.bark600], [HeroColors.bark300, HeroColors.bark400, HeroColors.bark600]);
      expect(p.bark700, HeroColors.bark300);
      // the inverse surface and what sits on it, ink, and the control edge
      expect([p.surfaceInverse, p.textInverse, p.textInverseMuted, p.ink, p.borderControl], [HeroColors.surfaceInverse, HeroColors.textInverse, HeroColors.textInverseMuted, HeroColors.ink, HeroColors.borderControl]);
    });
  });

  testWidgets('every widget builds in dark mode', (tester) async {
    final day = DateTime(2026, 10, 20);
    await tester.pumpWidget(_app(
      SingleChildScrollView(
        child: Column(children: [
          for (final v in HButtonVariant.values) HButton(variant: v, onPressed: () {}, child: Text(v.name)),
          const HButton(child: Text('Disabled')),
          HIconButton(label: 'Edit', icon: PhosphorIconsRegular.pencil, onPressed: () {}, indicator: 3),
          HCard(onTap: () {}, child: const Text('Card')),
          const HInset(child: Text('Inset')),
          const HSectionHeader(icon: PhosphorIconsRegular.target, hue: HCrayon.green, title: 'Outcomes', count: '1'),
          HListGroup(children: [HListRow(title: 'Who can see this', subtitle: 'Teachers', onTap: () {}), const HListRow(title: 'Static')]),
          HSwitch(value: true, label: 'Show in portal', onChanged: (_) {}),
          HCheckbox(value: true, label: 'Notify', onChanged: (_) {}),
          HSegmented<String>(value: 'a', onChanged: (_) {}, options: const [HSegmentedOption(value: 'a', label: 'Concern'), HSegmentedOption(value: 'b', label: 'Progress')]),
          const HTag(label: 'Reading', hue: HCrayon.blue),
          const HTag(label: 'Neutral'),
          for (final t in HBadgeTone.values) HBadge(label: t.name, tone: t),
          const HAvatar(name: 'Aroha Ngata'),
          const HAvatarUnassigned(),
          for (final t in HAlertTone.values)
            HAlert(tone: t, title: t.name, body: 'Body', primaryAction: HAlertAction(label: 'Fix', onPressed: () {}), secondaryAction: HAlertAction(label: 'Later', onPressed: () {})),
          for (final s in HBannerState.values) HBanner(state: s, title: s.name),
          const HProgress(value: 0.4, label: 'Sections'),
          const HProgressRing(value: 0.5, semanticLabel: 'A', child: Text('A')),
          const HSpinner(),
          const HEmptyState(icon: PhosphorIconsRegular.files, title: 'No files', message: 'Add one'),
          HTextField(label: 'Title', value: 'x', onChanged: (_) {}),
          HSearch(label: 'Search', value: 'y', onChanged: (_) {}, onClear: () {}),
          HChip(label: 'Concern', count: 3, selected: true, onTap: () {}),
          HChip.input(label: 'Aroha', onRemove: () {}),
          const HEvidenceCard(meta: 'Mon', text: 'Read aloud', source: 'Typed', tone: HEvidenceTone.positive),
          const HPersonTag(name: 'Theo'),
          SizedBox(
            height: 600,
            child: HCalendar(view: HCalendarView.week, date: day, today: day, events: [
              HCalendarEvent(id: 'a', title: 'Phonics', start: day.add(const Duration(hours: 9)), end: day.add(const Duration(hours: 10)), status: HCalendarEventStatus.done),
              HCalendarEvent(id: 'b', title: 'Social', start: day.add(const Duration(hours: 11)), end: day.add(const Duration(hours: 12)), status: HCalendarEventStatus.unconfirmed),
            ]),
          ),
          HCalendarStepper(onPrevious: () {}, onNext: () {}, onToday: () {}),
        ]),
      ),
      size: const Size(1280, 4000),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark primary button: a moss-400 face with a moss-950 label', (tester) async {
    await tester.pumpWidget(_app(HButton(onPressed: () {}, child: const Text('Save'))));
    final c = _colours(tester, find.byType(HButton));
    expect(c, containsAll([HeroColors.moss400, HeroColors.moss950]));
    expect(c, isNot(contains(HeroColors.moss600)));
  });

  testWidgets('light primary button is unchanged', (tester) async {
    await tester.pumpWidget(_app(HButton(onPressed: () {}, child: const Text('Save')), palette: HeroPalette.light));
    expect(_colours(tester, find.byType(HButton)), containsAll([HeroColors.moss600, HeroColors.textInverse]));
  });

  testWidgets('dark danger button and alert action take the family 950 label', (tester) async {
    await tester.pumpWidget(_app(Column(children: [
      HButton(variant: HButtonVariant.danger, onPressed: () {}, child: const Text('Delete')),
      HAlert(tone: HAlertTone.danger, title: 'Sync failed', primaryAction: HAlertAction(label: 'Retry', onPressed: () {})),
    ])));
    expect(_colours(tester, find.byType(HButton)), containsAll([HeroColors.redpen400, HeroColors.redpen950]));
    // the action's fill (redpen-400) and label (redpen-950); the alert itself sits on danger-bg (also redpen-950)
    expect(_colours(tester, find.byType(HAlert)), containsAll([HeroColors.redpen400, HeroColors.redpen950, HeroColorsDark.dangerBorder]));
  });

  testWidgets('dark card: chalk-850 with a chalk-800 rim (raised stays lighter)', (tester) async {
    await tester.pumpWidget(_app(HCard(child: const Text('Card'))));
    expect(_colours(tester, find.byType(HCard)), containsAll([HeroColors.chalk850, HeroColors.chalk800]));
  });

  testWidgets('dark switch, segmented and progress use the dark tokens', (tester) async {
    await tester.pumpWidget(_app(Column(children: [
      HSwitch(value: true, label: 'On', onChanged: (_) {}),
      SizedBox(width: 300, child: HSegmented<String>(value: 'a', onChanged: (_) {}, options: const [HSegmentedOption(value: 'a', label: 'A'), HSegmentedOption(value: 'b', label: 'B')])),
      const SizedBox(width: 300, child: HProgress(value: 0.5)),
    ])));
    expect(_colours(tester, find.byType(HSwitch)), containsAll([HeroColorsDark.primary, HeroColorsDark.knob]));
    expect(_colours(tester, find.byType(HSegmented<String>)), containsAll([HeroColorsDark.track, HeroColorsDark.thumb]));
    expect(_colours(tester, find.byType(HProgress)), contains(HeroColorsDark.track));
  });

  testWidgets('dark crayon tag: the 900 tint, 800 border and 300 label', (tester) async {
    await tester.pumpWidget(_app(const HTag(label: 'Reading', hue: HCrayon.blue)));
    expect(_colours(tester, find.byType(HTag)), containsAll([HeroColors.crayonBlue900, HeroColors.crayonBlue800, HeroColors.crayonBlue300]));
  });

  testWidgets('a toast is the same in both modes', (tester) async {
    await tester.pumpWidget(_app(Builder(builder: (context) => HButton(onPressed: () => HToast.show(context, message: 'Saved'), child: const Text('Go')))));
    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_colours(tester, find.byType(Overlay).first), contains(HeroColors.surfaceInverse));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });
}
