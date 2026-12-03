import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kees_ds/compat/htheme.dart' as c;
import 'package:kees_ds/compat/htheme_legacy.dart' as l;
import 'package:kees_ds/kees_ds.dart';

void main() {
  test('tokens carry the release stamp', () {
    expect(heroDsVersion, isNotEmpty);
    expect(heroDsFingerprint, hasLength(12));
  });

  test('on-grid spacing is unchanged, off-grid steps snap to the 4px grid', () {
    expect(c.sm, 16);
    expect(c.ssm, 12);
    expect(c.sl, 24);
    expect(c.sxxl, HeroSpacing.s12);
    expect(c.sxxs, 2);
    expect(l.sm, c.sm);
  });

  test('radii map to hero-ds steps', () {
    expect(c.rinner, HeroRadius.rLg);
    expect(c.rcontrol, HeroRadius.rButton);
    expect(c.rsheet, HeroRadius.r3xl);
    expect(c.brPill.topLeft.x, HeroRadius.rFull);
  });

  test('colours are hero-ds tokens', () {
    expect(c.HTheme.lcnavActive, HeroColors.moss600);
    expect(c.HTheme.lcblack, HeroColors.text);
    expect(c.HTheme.lcerrorBg, HeroColors.dangerBg);
    expect(c.HTheme.lcindicatorAmber, HeroColors.bark400);
    expect(l.HTheme.lchero2, HeroColors.moss600);
  });

  test('type sizes never drop below hero-ds xs', () {
    expect(c.eSize.xxs, HeroFontSize.tXs);
    expect(c.eSize.m, HeroFontSize.tSm);
    expect(c.eSize.xxxxl, HeroFontSize.t5xl);
  });

  testWidgets('named styles build from HeroType', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(Builder(builder: (context) {
      ctx = context;
      return const SizedBox();
    }));
    final title = ctx.titleLg;
    expect(title.fontSize, HeroType.titleLg.fontSize);
    expect(title.fontWeight, HeroType.titleLg.fontWeight);
    expect(title.height, isNull);
  });
}
