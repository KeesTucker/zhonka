// hero-ds compat theme for the SEN app (hero-send). GENERATED from
// hero-send/lib/ui/utils/htheme.dart by hero-ds/flutter/kees_ds/tool/gen_compat.py:
// same public API (sX, brX, context.cX, HTheme.lcX, the text style chain), every value
// now a hero-ds token. MAPPING.md lists each SEN name, its token and the flags.
//
// This file is a bridge. Widgets that move into kees_ds read HeroColors / HeroSpacing /
// HeroType directly and this file shrinks until it can be deleted.
// ignore_for_file: unused_element, deprecated_member_use, camel_case_extensions

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
export 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../src/hero_tokens.dart';
import 'google_font_text_theme.dart';
export '../src/hero_tokens.dart';

/// hero-ds type styles carry a line height (`--leading-*`); the SEN styles never set one.
/// Off by default so the first re-skin changes colour, spacing, radius and size only.
/// Flip to true to test the full hero-ds type scale (expect tight rows to grow).
const kHeroDsLineHeights = false;

const _horizontalBreakpoint = 1023;
const _verticalMedium = 668;

// ---------------------------------------------------------------------------
// Layout mode
// ---------------------------------------------------------------------------

/// Describes the three distinct navigation layouts.
///
/// - [portrait]  — phone portrait; bottom tab bar + floating capture bar
/// - [sidebar]   — phone landscape + all tablet; left sidebar (scroll-collapsible)
/// - [web]       — wide web viewport; left sidebar (hover/pin-collapsible)
enum HLayoutMode { portrait, sidebar, web }

/// The default icon set.
typedef HIcons = PhosphorIconsDuotone;

/// Solid icons, for small glyphs where the duotone fill reads as muddy —
/// disclosure carets and directional indicators.
typedef HIconsFill = PhosphorIconsFill;

/// Icon token accepted by app widgets — [IconData] (flat styles) or
/// [PhosphorDuotoneIconData] (duotone). Render with [PhosphorIcon].
typedef HIconData = Object;

final _inter = GoogleFonts.inter();
TextTheme _interTheme(TextTheme base) => textThemeWithGoogleFont(base, GoogleFonts.inter);

final _raleway = GoogleFonts.raleway();
TextTheme _ralewayTheme(TextTheme base) => textThemeWithGoogleFont(base, GoogleFonts.raleway);

// ---------------------------------------------------------------------------
// Spacing scale
// ---------------------------------------------------------------------------

const sxxxxl = HeroSpacing.s20; // 72 to 80: off the 4px grid
const sxxxl = HeroSpacing.s16; // 60 to 64: off the 4px grid
const sxxl = HeroSpacing.s12; // 45 to 48: off the 4px grid
const sxl = HeroSpacing.s8;
const sl = HeroSpacing.s6;
const sm = HeroSpacing.s4;
const ssm = HeroSpacing.s3;
const ss = HeroSpacing.s2;
const sxs = HeroSpacing.s1;
const sxxs = HeroSpacing.s1 / 2; // no hero-ds step for 2px

// ---------------------------------------------------------------------------
// Corner radius scale
// ---------------------------------------------------------------------------

/// Inner surfaces — inputs, list cards, secondary buttons.
const rinner = HeroRadius.rLg;

/// Panels and top-level cards.
const rcard = HeroRadius.rXl;

/// Compact control chrome — capture bar buttons, banner tiles.
const rcontrol = HeroRadius.rButton;

/// Soft filter / chip radius — matches capture control chrome.
const rchip = rcontrol;

/// Profile section cards — the soft, generously rounded blocks on the
/// student profile tabs.
const rsection = HeroRadius.r3xl; // 22 to 24

/// Fully-rounded pills and primary action buttons.
const rpill = HeroRadius.rFull;

/// Modal surfaces — bottom sheets and side peeks.
const rsheet = HeroRadius.r3xl;

const brInner = BorderRadius.all(Radius.circular(rinner));
const brCard = BorderRadius.all(Radius.circular(rcard));
const brControl = BorderRadius.all(Radius.circular(rcontrol));
const brChip = BorderRadius.all(Radius.circular(rchip));
const brSection = BorderRadius.all(Radius.circular(rsection));
const brPill = BorderRadius.all(Radius.circular(rpill));
const brSheet = BorderRadius.all(Radius.circular(rsheet));

/// Minimum interactive hit target (Catalyst TouchTarget parity).
const touchTarget = HeroSpacing.targetMin;

/// Default [HSegmented] track height.
const hSegmented = 49.0;

/// Dense [HSegmented] track height (inside cards).
const hSegmentedDense = 40.0;

// ---------------------------------------------------------------------------
// Page width
// ---------------------------------------------------------------------------

/// The widest a page body is allowed to grow before it centres instead.
///
/// A register or a plan set loose on a 27" display turns every row into a
/// long sweep of the eye, so past this the content centres and the page
/// background takes the slack. Applied with `HPageWidth`.
const contentMaxWidth = HeroLayout.contentMax;

/// The same ceiling for the plan builder, which is wider because it carries a
/// checklist and a section editor side by side.
const builderMaxWidth = HeroLayout.builderMax;

// ---------------------------------------------------------------------------
// Side peek
// ---------------------------------------------------------------------------

/// Width of a side peek panel on a wide viewport.
const sidePeekWidth = HeroLayout.sidePeek;

/// Ceiling the side peek is clamped to on narrower wide viewports, as a
/// fraction of the available width.
const sidePeekMaxFraction = HeroLayout.sidePeekMaxFraction;

// ---------------------------------------------------------------------------
// Vertical spacers
// ---------------------------------------------------------------------------

const vxxxxlSpacer = SizedBox(height: sxxxxl);
const vxxxlSpacer = SizedBox(height: sxxxl);
const vxxlSpacer = SizedBox(height: sxxl);
const vxlSpacer = SizedBox(height: sxl);
const vlSpacer = SizedBox(height: sl);
const vmSpacer = SizedBox(height: sm);
const vsSpacer = SizedBox(height: ss);
const vxsSpacer = SizedBox(height: sxs);
const vxxsSpacer = SizedBox(height: sxxs);
const vZeroSpacer = SizedBox(height: 0, width: 0);

// ---------------------------------------------------------------------------
// Horizontal spacers
// ---------------------------------------------------------------------------

const hxxxxlSpacer = SizedBox(width: sxxxxl);
const hxxxlSpacer = SizedBox(width: sxxxl);
const hxxlSpacer = SizedBox(width: sxxl);
const hxlSpacer = SizedBox(width: sxl);
const hlSpacer = SizedBox(width: sl);
const hmSpacer = SizedBox(width: sm);
const hsSpacer = SizedBox(width: ss);
const hxsSpacer = SizedBox(width: sxs);
const hxxsSpacer = SizedBox(width: sxxs);
const hZeroSpacer = SizedBox(height: 0, width: 0);

// ---------------------------------------------------------------------------
// Extensions
// ---------------------------------------------------------------------------

extension HexStringToColor on String {
  Color? toColor() {
    final colorStr = toLowerCase().replaceAll('0x', '').replaceAll('#', '').padLeft(8, 'f');
    final colorInt = int.tryParse(colorStr, radix: 16);
    return colorInt == null ? null : Color(colorInt);
  }
}

extension eSize on TextStyle {
  static const xxxxl = HeroFontSize.t5xl; // 43 to 48
  static const xxxl = HeroFontSize.t4xl; // 34 to 36
  static const xxl = HeroFontSize.t3xl; // 27 to 30
  static const xl = HeroFontSize.t2xl; // 22 to 24
  static const l = HeroFontSize.tLg;
  static const m = HeroFontSize.tSm;
  static const s = HeroFontSize.tXs;
  static const xs = HeroFontSize.tXs; // 9 to 12: hero-ds has no text below 12
  static const xxs = HeroFontSize.tXs; // 7 to 12: hero-ds has no text below 12

  TextStyle get sxxxxl => copyWith(fontSize: xxxxl);
  TextStyle get sxxxl => copyWith(fontSize: xxxl);
  TextStyle get sxxl => copyWith(fontSize: xxl);
  TextStyle get sxl => copyWith(fontSize: xl);
  TextStyle get sl => copyWith(fontSize: l);
  TextStyle get sm => copyWith(fontSize: m);
  TextStyle get ss => copyWith(fontSize: s);
  TextStyle get sxs => copyWith(fontSize: xs);
  TextStyle get sxxs => copyWith(fontSize: xxs);
}

extension eLetterSpacing on TextStyle {
  TextStyle get lSpacing1 => copyWith(letterSpacing: -1);
  TextStyle get lSpacing2 => copyWith(letterSpacing: -2);
  TextStyle get lSpacing3 => copyWith(letterSpacing: -3);
  TextStyle get lSpacing4 => copyWith(letterSpacing: -4);
  TextStyle get lSpacing5 => copyWith(letterSpacing: 0.5);
}

extension eLineHeight on TextStyle {
  TextStyle get lh1 => copyWith(height: 1);
  TextStyle get lh1_1 => copyWith(height: 1.1);
  TextStyle get lh1_2 => copyWith(height: 1.2);
  TextStyle get lh1_3 => copyWith(height: 1.3);
  TextStyle get lh2_0 => copyWith(height: 2.0);
}

extension eWeight on TextStyle {
  TextStyle get w300 => _reweight(this, FontWeight.w300);
  TextStyle get w400 => _reweight(this, FontWeight.w400);
  TextStyle get w500 => _reweight(this, FontWeight.w500);
  TextStyle get w600 => _reweight(this, FontWeight.w600);
  TextStyle get w700 => _reweight(this, FontWeight.w700);
  TextStyle get w800 => _reweight(this, FontWeight.w800);
}

extension ContextHelpers on BuildContext {
  TextStyle? get h1 => Theme.of(this).textTheme.headlineLarge;
  TextStyle? get h2 => Theme.of(this).textTheme.headlineMedium;
  TextStyle? get h3 => Theme.of(this).textTheme.headlineSmall;
  TextStyle? get h4 => Theme.of(this).textTheme.titleLarge;
  TextStyle? get h5 => Theme.of(this).textTheme.titleMedium;
  TextStyle? get h6 => Theme.of(this).textTheme.titleSmall;
  TextStyle? get body => Theme.of(this).textTheme.bodyMedium;
  TextStyle? get subtitle => Theme.of(this).textTheme.bodySmall;

  /// Primary font — Raleway (UI headings, labels)
  TextStyle get heading => _raleway;

  /// Body / copy font — Inter (paragraphs, descriptions)
  TextStyle get copy => _inter;

  /// Number font — Inter (data, metrics, counts)
  TextStyle get number => _inter;

  // ---------------------------------------------------------------------------
  // Named type styles — mirror the Figma text styles one-to-one
  // ---------------------------------------------------------------------------

  /// Display/display-3xl — Raleway ExtraBold 30 / -0.45
  TextStyle get display3xl => _styled(heading, HeroType.display3xl);

  /// Title/title-lg — Inter SemiBold 18
  TextStyle get titleLg => _styled(copy, HeroType.titleLg);

  /// Title/title-md — Inter SemiBold 16 / 0.14
  TextStyle get titleMd => _styled(copy, HeroType.titleBase); // tracking 0.14 to 0

  /// Title/title-sm — Inter SemiBold 14 / 0.14
  TextStyle get titleSm => _styled(copy, HeroType.titleSm);

  /// Text/text-md — Inter Regular 16
  TextStyle get textMd => _styled(copy, HeroType.textBase);

  /// Text/text-md-strong — Inter Medium 16
  TextStyle get textMdStrong => _styled(copy, HeroType.textBaseStrong);

  /// Text/text-sm — Inter Regular 14 / 0.14
  TextStyle get textSm => _styled(copy, HeroType.textSm);

  /// Text/text-sm-strong — Inter Medium 14 / 0.14
  TextStyle get textSmStrong => _styled(copy, HeroType.textSmStrong);

  /// Text/text-xs — Inter Regular 12 / 0.24
  TextStyle get textXs => _styled(copy, HeroType.textXs);

  /// Text/text-xs-strong — Inter Medium 12 / 0.24
  TextStyle get textXsStrong => _reweight(_styled(copy, HeroType.textXs), FontWeight.w500); // hero-ds has no text-xs-strong

  double get keyboardHeight => MediaQuery.of(this).viewInsets.bottom;
  bool get isKeyboardUp => keyboardHeight > 100;

  EdgeInsets get mH20 => rH(p: const EdgeInsets.only(left: HeroSpacing.s5, right: HeroSpacing.s5));
  EdgeInsets get mV20 => rH(p: const EdgeInsets.only(top: HeroSpacing.s5, bottom: HeroSpacing.s5));
  EdgeInsets get m20 => rH(p: const EdgeInsets.all(HeroSpacing.s5)); // 19 to 20

  EdgeInsets get mH16 => rH(p: const EdgeInsets.only(left: HeroSpacing.s4, right: HeroSpacing.s4));
  EdgeInsets get mV16 => rH(p: const EdgeInsets.only(top: HeroSpacing.s4, bottom: HeroSpacing.s4));
  EdgeInsets get m16 => rH(p: const EdgeInsets.only(left: HeroSpacing.s4, right: HeroSpacing.s4, top: HeroSpacing.s5, bottom: HeroSpacing.s5)); // 19 to 20

  BoxDecoration get roundedBox => BoxDecoration(color: surface, borderRadius: brInner);

  BorderRadius get buttonRadius => brInner;
  Size get buttonMinSize => const Size.square(50);

  ColorScheme get colors => Theme.of(this).colorScheme;

  // ---------------------------------------------------------------------------
  // Semantic colour accessors (via brightness resolver)
  // ---------------------------------------------------------------------------

  Color get background => rB(l: HTheme.lclllg);
  Color get surface => rB(l: HTheme.lcwhite);

  Color get cwhite => rB(l: HTheme.lcwhite);
  Color get clllg => rB(l: HTheme.lclllg);
  Color get cllg => rB(l: HTheme.lcllg);
  Color get clg => rB(l: HTheme.lclg);
  Color get cg => rB(l: HTheme.lcg);
  Color get cdg => rB(l: HTheme.lcdg);
  Color get cddg => rB(l: HTheme.lcddg);
  Color get cdddg => rB(l: HTheme.lcdddg);
  Color get cblack => rB(l: HTheme.lcblack);

  Color get cprimary1 => rB(l: HTheme.lcprimary1);
  Color get cprimary2 => rB(l: HTheme.lcprimary2);
  Color get cprimary3 => rB(l: HTheme.lcprimary3);
  Color get cprimary4 => rB(l: HTheme.lcprimary4);
  Color get cprimary5 => rB(l: HTheme.lcprimary5);
  Color get cprimary6 => rB(l: HTheme.lcprimary6);
  Color get cprimary7 => rB(l: HTheme.lcprimary7);
  Color get cprimary8 => rB(l: HTheme.lcprimary8);
  Color get cprimary9 => rB(l: HTheme.lcprimary9);
  Color get cprimary10 => rB(l: HTheme.lcprimary10);
  Color get cprimary11 => rB(l: HTheme.lcprimary11);

  Color get cdata1 => rB(l: HTheme.lcdata1);
  Color get cdata2 => rB(l: HTheme.lcdata2);
  Color get cdata3 => rB(l: HTheme.lcdata3);
  Color get cdata4 => rB(l: HTheme.lcdata4);
  Color get cdata5 => rB(l: HTheme.lcdata5);
  Color get cdata6 => rB(l: HTheme.lcdata6);
  Color get cdata7 => rB(l: HTheme.lcdata7);
  Color get cdata8 => rB(l: HTheme.lcdata8);
  Color get cdata9 => rB(l: HTheme.lcdata9);
  Color get cdata10 => rB(l: HTheme.lcdata10);
  Color get cdata11 => rB(l: HTheme.lcdata11);
  Color get cdata12 => rB(l: HTheme.lcdata12);
  Color get cdata13 => rB(l: HTheme.lcdata13);
  Color get cdata14 => rB(l: HTheme.lcdata14);
  Color get cdata15 => rB(l: HTheme.lcdata15);

  Color get cinfo => rB(l: HTheme.lcinfo);
  Color get csuccess => rB(l: HTheme.lcsuccess);
  Color get cerror => rB(l: HTheme.lcerror);
  Color get cwarning => rB(l: HTheme.lcwarning);

  // ---------------------------------------------------------------------------
  // Responsive helpers
  // ---------------------------------------------------------------------------

  /// Returns a value based on brightness (light / dark mode)
  T rB<T>({required T l, T? d}) {
    return MediaQuery.of(this).platformBrightness == Brightness.dark ? d ?? l : l;
  }

  /// Returns a value based on device vertical screen size
  T rV<T>({required T s, T? m}) {
    return MediaQuery.of(this).size.height > _verticalMedium ? m ?? s : s;
  }

  /// Returns a value based on horizontal screen size (phone / tablet / web)
  T rH<T>({required T p, T? t, T? w}) {
    if (MediaQuery.of(this).size.width > _horizontalBreakpoint) {
      if (kIsWeb) {
        return w ?? t ?? p;
      } else {
        return t ?? p;
      }
    } else {
      return p;
    }
  }

  /// The three-tier layout mode driving navigation layout decisions.
  ///
  /// - web:       kIsWeb + width > 1023
  /// - sidebar:   tablet (shortestSide > 600) OR phone landscape
  /// - portrait:  everything else (phone portrait)
  HLayoutMode get layoutMode {
    final size = MediaQuery.of(this).size;
    if (kIsWeb && size.width > _horizontalBreakpoint) return HLayoutMode.web;
    if (size.shortestSide > 600) return HLayoutMode.sidebar;
    if (size.width > size.height) return HLayoutMode.sidebar;
    return HLayoutMode.portrait;
  }

  /// Whether the device is a tablet (vs phone) — used within sidebar mode
  /// to decide whether to show capture section and banner in the sidebar.
  bool get isTablet => MediaQuery.of(this).size.shortestSide > 600;
  bool get isDesktop =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;

  /// Whether modal surfaces present as a right-anchored side peek rather than
  /// a bottom sheet — web/desktop and landscape tablet.
  ///
  /// Not derived from [layoutMode]: web mode is gated on `kIsWeb`, and sidebar
  /// mode also covers portrait tablet and phone landscape, which keep the
  /// bottom sheet.
  bool get isSidePeek => MediaQuery.of(this).size.width > _horizontalBreakpoint;

  Color get cnavActive => rB(l: HTheme.lcnavActive);
  Color get cnavInactive => rB(l: HTheme.lcnavInactive);
  Color get csurface2 => rB(l: HTheme.lcsurface2);
  Color get cpageBackground => rB(l: HTheme.lcpageBackground);
  Color get ccapturePill => rB(l: HTheme.lccapturePill);
  Color get ccapturePillBorder => rB(l: HTheme.lccapturePillBorder);
  Color get cbannerSubtitle => rB(l: HTheme.lcbannerSubtitle);

  Color get cregisterConcern => rB(l: HTheme.lcregisterConcern);
  Color get cindicatorRed => rB(l: HTheme.lcindicatorRed);
  Color get cindicatorRedLight => rB(l: HTheme.lcindicatorRedLight);
  Color get cindicatorAmber => rB(l: HTheme.lcindicatorAmber);
  Color get cindicatorAmberLight => rB(l: HTheme.lcindicatorAmberLight);
  Color get cindicatorGreen => rB(l: HTheme.lcindicatorGreen);
  Color get cindicatorGreenLight => rB(l: HTheme.lcindicatorGreenLight);
  Color get cgray500 => rB(l: HTheme.lcgray500);
  Color get cgray400 => rB(l: HTheme.lcgray400);
  Color get cweekNoCapture => rB(l: HTheme.lcweekNoCapture);
  Color get cfilterBorder => rB(l: HTheme.lcfilterBorder);
  Color get cfilterBarBorder => rB(l: HTheme.lcfilterBarBorder);
  Color get csurge600 => rB(l: HTheme.lcsurge600);
  Color get cnebula600 => rB(l: HTheme.lcnebula600);
  Color get cvolt600 => rB(l: HTheme.lcvolt600);
  Color get csteel600 => rB(l: HTheme.lcsteel600);
  Color get cgray200 => rB(l: HTheme.lcgray200);
  Color get cgreen600 => rB(l: HTheme.lcgreen600);
  Color get cgray600 => rB(l: HTheme.lcgray600);
  Color get cscrim => rB(l: HTheme.lcscrim);

  Color get cred => rB(l: HTheme.lcred);
  Color get cenhancementBg => rB(l: HTheme.lcenhancementBg);
  Color get cerrorBg => rB(l: HTheme.lcerrorBg);
  Color get cerrorBorder => rB(l: HTheme.lcerrorBorder);

  /// [cerrorBg] laid over white, for an error surface that floats over other content.
  Color get cerrorBgOpaque => Color.alphaBlend(cerrorBg, cwhite);

  // Success and warning surfaces, tinted in the same proportions as the error ones.
  Color get csuccessBorder => rB(l: HTheme.lcsuccessBorder);
  Color get csuccessBgOpaque => Color.alphaBlend(rB(l: HTheme.lcsuccessBg), cwhite);
  Color get cwarningBorder => rB(l: HTheme.lcwarningBorder);
  Color get cwarningBgOpaque => Color.alphaBlend(rB(l: HTheme.lcwarningBg), cwhite);
  Color get cactionRowBorder => rB(l: HTheme.lcactionRowBorder);
  Color get cgoldenBg => rB(l: HTheme.lcgoldenBg);

  Color get csurface3 => rB(l: HTheme.lcsurface3);
  Color get cprogressTrack => rB(l: HTheme.lcprogressTrack);
  Color get cprogressEmpty => rB(l: HTheme.lcprogressEmpty);
  Color get cgray300 => rB(l: HTheme.lcgray300);
  Color get cgray900 => rB(l: HTheme.lcgray900);
  Color get cdivider => rB(l: HTheme.lcdivider);
  Color get cpillBorder => rB(l: HTheme.lcpillBorder);

  Color get cshadow => rB(l: HTheme.lcshadow);
  Color get cshadowSoft => rB(l: HTheme.lcshadowSoft);
  Color get cshadowLift => rB(l: HTheme.lcshadowLift);
  Color get cpressTint => rB(l: HTheme.lcpressTint);
}

// ---------------------------------------------------------------------------
// HTheme — colour palette + ThemeData
// ---------------------------------------------------------------------------

class HTheme {
  // Navigation colours
  static const lcnavActive = HeroColors.moss600; // active tab / selected item
  static const lcnavInactive = HeroColors.text; // inactive tab label/icon
  static const lcsurface2 = HeroColors.surface; // capture bar / floating pill bg
  static const lcpageBackground = HeroColors.chalk100; // page canvas (Figma bg)
  static const lccapturePill = HeroColors.moss600; // teal capture notes pill bg
  static const lccapturePillBorder = HeroColors.moss200; // capture pill border
  static const lcbannerSubtitle = HeroColors.textSubtle; // banner subtitle text

  // Greyscale
  static const lcwhite = HeroColors.bg;
  static const lclllg = HeroColors.chalk50;
  static const lcllg = HeroColors.chalk100;
  static const lclg = HeroColors.chalk200;
  static const lcg = HeroColors.chalk300;
  static const lcdg = HeroColors.chalk300;
  static const lcddg = HeroColors.chalk400;
  static const lcdddg = HeroColors.chalk500;
  static const lcblack = HeroColors.text;

  // Primary palette — deep navy/indigo with warm tints
  static const lcprimary1 = HeroColors.moss900; // deep navy
  static const lcprimary2 = HeroColors.moss600; // primary blue
  static const lcprimary3 = HeroColors.moss500; // mid blue
  static const lcprimary4 = HeroColors.moss400; // bright blue
  static const lcprimary5 = HeroColors.moss300; // light blue
  static const lcprimary6 = HeroColors.moss200; // pale blue
  static const lcprimary7 = HeroColors.moss100; // very pale blue
  static const lcprimary8 = HeroColors.moss50; // near-white blue tint
  static const lcprimary9 = HeroColors.moss50; // background blue tint
  static const lcprimary10 = HeroColors.bg; // near-white
  static const lcprimary11 = HeroColors.bg; // off-white

  // Data / chart colours
  static const lcdata1 = HeroColors.crayonCoral500;
  static const lcdata2 = HeroColors.crayonOrange500;
  static const lcdata3 = HeroColors.bark400;
  static const lcdata4 = HeroColors.crayonLime500;
  static const lcdata5 = HeroColors.crayonLime500;
  static const lcdata6 = HeroColors.crayonGreen500;
  static const lcdata7 = HeroColors.crayonTeal500;
  static const lcdata8 = HeroColors.crayonPink500;
  static const lcdata9 = HeroColors.crayonTeal500;
  static const lcdata10 = HeroColors.crayonBlue500;
  static const lcdata11 = HeroColors.crayonBlue500;
  static const lcdata12 = HeroColors.crayonPurple500;
  static const lcdata13 = HeroColors.crayonPurple500;
  static const lcdata14 = HeroColors.crayonPink500;
  static const lcdata15 = HeroColors.crayonCoral500;

  // Semantic colours
  static const lcinfo = HeroColors.infoIcon;
  static const lcsuccess = HeroColors.tick500;
  static const lcerror = HeroColors.dangerIcon;
  static const lcwarning = HeroColors.warningIcon;

  // Register / student card colours
  static const lcregisterConcern = HeroColors.cone600;
  static const lcindicatorRed = HeroColors.dangerIcon;
  static const lcindicatorRedLight = HeroColors.redpen100;
  static const lcindicatorAmber = HeroColors.bark400;
  static const lcindicatorAmberLight = HeroColors.bark100;
  static const lcindicatorGreen = HeroColors.tick400;
  static const lcindicatorGreenLight = HeroColors.tick100;
  static const lcgray500 = HeroColors.chalk500;
  static const lcgray400 = HeroColors.chalk400;

  /// A trend bar for a week nothing was captured in.
  ///
  /// Takes the greyscale ramp rather than a tint, because a colour here would
  /// read as a judgement, and no one made one. Sits at the same lightness as
  /// the `*Light` tones beside it so the row keeps its rhythm.
  static const lcweekNoCapture = lcllg;

  static const lcfilterBorder = HeroColors.border;
  static const lcfilterBarBorder = HeroColors.border;

  // Profile section icon tints (Hero Marketing palette)
  static const lcsurge600 = HeroColors.crayonTeal500;
  static const lcnebula600 = HeroColors.crayonPurple700;
  static const lcvolt600 = HeroColors.bark400;
  static const lcsteel600 = HeroColors.chalk600;
  static const lcgray200 = HeroColors.chalk200;

  // Bottom sheet / weekly summary
  static const lcgreen600 = HeroColors.successIcon;
  static const lcgray600 = HeroColors.chalk600;
  static const lcscrim = Color(0x33082631);

  // Capture flow
  static const lcred = HeroColors.dangerIcon;
  static const lcerrorBg = HeroColors.dangerBg; // error strip / banner fill
  static const lcerrorBorder = HeroColors.dangerBorder; // error strip / banner border
  static const lcsuccessBg = HeroColors.successBg;
  static const lcsuccessBorder = HeroColors.successBorder;
  static const lcwarningBg = HeroColors.warningBg;
  static const lcwarningBorder = HeroColors.warningBorder;
  static const lcenhancementBg = HeroColors.surface;
  static const lcactionRowBorder = HeroColors.border;
  static const lcgoldenBg = HeroColors.bark100;

  // Plan & Review builder
  static const lcsurface3 = HeroColors.surface; // inner card on a panel
  static const lcprogressTrack = HeroColors.chalk100; // progress bar track
  static const lcprogressEmpty = HeroColors.chalk300; // progress bar, no progress
  static const lcgray300 = HeroColors.chalk300; // secondary button border
  static const lcgray900 = HeroColors.chalk900; // secondary button label
  static const lcdivider = HeroColors.borderStrong; // panel header rule
  static const lcpillBorder = HeroColors.borderStrong; // outline pill border

  // Elevation / shadow tints (alpha baked in)
  static const lcshadow = Color(0x260F3E4C);
  static const lcshadowSoft = Color(0x0D0F3E4C);
  static const lcshadowLift = Color(0x140F3E4C);

  /// The wash over a full-bleed row while it is held down, for surfaces that
  /// cannot scale without revealing the panel behind them.
  static const lcpressTint = Color(0x0F0F3E4C);

  // ---------------------------------------------------------------------------
  // Mock data tokens
  // ---------------------------------------------------------------------------
  //
  // The mock data in `assets/data/mock_data.json` names colours and icons
  // semantically, because JSON cannot carry a `Color` or an icon token. These
  // resolvers are the only place those tokens turn into visuals, so the data
  // stays free of presentation decisions.

  /// The bar colour for an `indicators[].tone` token on a register card.
  static Color indicatorTone(String token) => switch (token) {
    'red' => lcindicatorRed,
    'redLight' => lcindicatorRedLight,
    'amber' => lcindicatorAmber,
    'amberLight' => lcindicatorAmberLight,
    'green' => lcindicatorGreen,
    'greenLight' => lcindicatorGreenLight,
    _ => lcindicatorAmberLight,
  };

  /// The label colour for a weekly summary `status` token.
  static Color weekStatusColor(String token) => switch (token) {
    'progressMade' => lcgreen600,
    'monitoring' => lcregisterConcern,
    'concern' => lcerror,
    _ => lcgray600,
  };

  /// The dot colour that sits beside a weekly summary `status` label.
  static Color weekIndicatorColor(String token) => switch (token) {
    'progressMade' => lcindicatorGreen,
    'monitoring' => lcindicatorAmber,
    'concern' => lcindicatorRed,
    _ => lcindicatorAmberLight,
  };

  /// The icon for a `fileTypes[].icon` token on the profile's Files tab.
  static HIconData fileTypeIcon(String token) => switch (token) {
    'userList' => HIcons.userList,
    'identificationCard' => HIcons.identificationCard,
    'list' => HIcons.list,
    'file' => HIcons.file,
    'fileText' => HIcons.fileText,
    'clipboardText' => HIcons.clipboardText,
    _ => HIcons.file,
  };

  // ---------------------------------------------------------------------------
  // Static type styles
  // ---------------------------------------------------------------------------
  //
  // `ThemeData` is built before any `BuildContext` exists, so the sub-themes
  // below cannot reach the `context.text*` accessors. These mirror them exactly
  // — same font, size, weight and tracking — and are the only sanctioned way to
  // use a named style outside the widget tree.

  /// Text/text-sm — Inter Regular 14 / 0.14
  static TextStyle get ltextSm => _static(HeroType.textSm);

  /// Text/text-sm-strong — Inter Medium 14 / 0.14
  static TextStyle get ltextSmStrong => _static(HeroType.textSmStrong);

  /// Text/text-xs — Inter Regular 12 / 0.24
  static TextStyle get ltextXs => _static(HeroType.textXs);

  /// Title/title-sm — Inter SemiBold 14 / 0.14
  static TextStyle get ltitleSm => _static(HeroType.titleSm);

  /// Title/title-lg — Inter SemiBold 18
  static TextStyle get ltitleLg => _static(HeroType.titleLg);

  // ---------------------------------------------------------------------------
  // Color scheme
  // ---------------------------------------------------------------------------

  static const ColorScheme lightColorScheme = ColorScheme.light(
    primary: HTheme.lcprimary2,
    secondary: HTheme.lcprimary3,
    surface: HTheme.lclllg,
    error: HeroColors.dangerIcon,
    onPrimary: Colors.white,
    onSecondary: Colors.white,
    onSurface: HTheme.lcprimary1,
    onError: Colors.white,
  );

  // ---------------------------------------------------------------------------
  // ThemeData
  // ---------------------------------------------------------------------------

  static final lightThemeData = ThemeData.light().copyWith(
    primaryColor: lcprimary2,
    colorScheme: lightColorScheme,
    buttonTheme: _buildButtonThemeData(),
    dividerTheme: const DividerThemeData(color: Colors.transparent),
    cupertinoOverrideTheme: CupertinoThemeData(
      primaryColor: HTheme.lcprimary2,
      primaryContrastingColor: HTheme.lcwhite,
      barBackgroundColor: HTheme.lclllg,
      scaffoldBackgroundColor: Colors.white,
      textTheme: CupertinoTextThemeData(
        textStyle: GoogleFonts.inter(color: HTheme.lcprimary1, fontSize: HeroFontSize.tBase), // production passed the spacing const `sm` (16) as a font size
      ),
    ),
    textTheme: _ralewayTheme(
      ThemeData.light().textTheme.apply(displayColor: HTheme.lcprimary1, bodyColor: HTheme.lcprimary1),
    ),
    appBarTheme: AppBarTheme(backgroundColor: HTheme.lightColorScheme.surface, centerTitle: false, elevation: 0),
    bottomAppBarTheme: BottomAppBarThemeData(color: HTheme.lightColorScheme.surface),
    navigationRailTheme: NavigationRailThemeData(backgroundColor: HTheme.lightColorScheme.surface, elevation: 0),
    scaffoldBackgroundColor: HTheme.lcpageBackground,

    // The Material engines under the H* skin. Every surface Flutter paints for
    // us — pickers, menus, dialogs, selection handles — is styled once here, so
    // no call site has to restyle Material by hand.
    inputDecorationTheme: _inputDecorationTheme(),
    textSelectionTheme: _textSelectionTheme(),
    datePickerTheme: _datePickerTheme(),
    timePickerTheme: _timePickerTheme(),
    dropdownMenuTheme: _dropdownMenuTheme(),
    menuTheme: _menuTheme(),
    menuButtonTheme: _menuButtonTheme(),
    dialogTheme: _dialogTheme(),
  );

  // ---------------------------------------------------------------------------
  // Material sub-themes
  // ---------------------------------------------------------------------------

  /// Matches a Material-decorated field to [HFieldSurface] — white, `rinner`
  /// corners, a hairline `gray300` border that thickens to teal on focus.
  ///
  /// Only for the Material surfaces we do not own: the date picker's
  /// type-a-date mode, and any `DropdownMenu`. The `H*` inputs deliberately do
  /// **not** run on Material's [TextField], because this theme cannot be opted
  /// out of: `InputDecoration.applyDefaults` merges `enabledBorder`,
  /// `focusedBorder`, `filled` and `fillColor` into whatever the call site
  /// passed, and `InputDecorator` consults those state-specific borders before
  /// `border`. `border: InputBorder.none` therefore does not turn the border
  /// off, and the field paints this border nested inside [HFieldSurface]'s.
  /// See the note at the top of `htext_field.dart`.
  static InputDecorationTheme _inputDecorationTheme() {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: brInner,
      borderSide: BorderSide(color: color, width: width),
    );

    return InputDecorationTheme(
      filled: true,
      fillColor: lcwhite,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: ssm, vertical: ssm),
      hintStyle: ltextSm.copyWith(color: lcgray400),
      labelStyle: ltextSmStrong.copyWith(color: lcblack),
      helperStyle: ltextXs.copyWith(color: lcgray500),
      errorStyle: ltextXs.copyWith(color: lcerror),
      enabledBorder: border(lcgray300, 1),
      border: border(lcgray300, 1),
      focusedBorder: border(lcnavActive, 1.5),
      errorBorder: border(lcerror, 1.5),
      focusedErrorBorder: border(lcerror, 1.5),
      disabledBorder: border(lcgray200, 1),
    );
  }

  static TextSelectionThemeData _textSelectionTheme() {
    return TextSelectionThemeData(
      cursorColor: lcnavActive,
      selectionHandleColor: lcnavActive,
      selectionColor: lcnavActive.withValues(alpha: 0.2),
    );
  }

  /// Skins Material's calendar so the restored [showDatePicker] reads as ours:
  /// teal selection, `rcard` corners, Inter throughout.
  static DatePickerThemeData _datePickerTheme() {
    return DatePickerThemeData(
      backgroundColor: lcwhite,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: lcshadow,
      shape: const RoundedRectangleBorder(borderRadius: brCard),
      headerBackgroundColor: lcwhite,
      headerForegroundColor: lcblack,
      dividerColor: lcgray200,
      weekdayStyle: ltextXs.copyWith(color: lcgray500),
      dayStyle: ltextSmStrong,
      dayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return lcgray400;
        if (states.contains(WidgetState.selected)) return lcwhite;
        return lcblack;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcnavActive : null,
      ),
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcwhite : lcnavActive,
      ),
      todayBorder: const BorderSide(color: lcnavActive),
      yearStyle: ltextSmStrong,
      yearForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcwhite : lcblack,
      ),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcnavActive : null,
      ),
      cancelButtonStyle: _pickerActionStyle(lcgray600),
      confirmButtonStyle: _pickerActionStyle(lcnavActive),
    );
  }

  /// Skins Material's clock dial to match the calendar above.
  static TimePickerThemeData _timePickerTheme() {
    return TimePickerThemeData(
      backgroundColor: lcwhite,
      elevation: 4,
      shape: const RoundedRectangleBorder(borderRadius: brCard),
      dialBackgroundColor: lclllg,
      dialHandColor: lcnavActive,
      dialTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcwhite : lcblack,
      ),
      dialTextStyle: ltextSmStrong,
      hourMinuteTextStyle: ltitleLg,
      hourMinuteColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcnavActive : lclllg,
      ),
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcwhite : lcblack,
      ),
      hourMinuteShape: const RoundedRectangleBorder(borderRadius: brInner),
      dayPeriodColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcnavActive : lcwhite,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? lcwhite : lcblack,
      ),
      dayPeriodTextStyle: ltextSmStrong,
      dayPeriodBorderSide: const BorderSide(color: lcgray300),
      dayPeriodShape: const RoundedRectangleBorder(
        borderRadius: brInner,
        side: BorderSide(color: lcgray300),
      ),
      helpTextStyle: ltitleSm.copyWith(color: lcblack),
      cancelButtonStyle: _pickerActionStyle(lcgray600),
      confirmButtonStyle: _pickerActionStyle(lcnavActive),
    );
  }

  /// The Cancel / OK pair the Material pickers own. `HButton` cannot be injected
  /// into them, so this is the closest match: `brControl` corners, Inter Medium.
  static ButtonStyle _pickerActionStyle(Color foreground) {
    return TextButton.styleFrom(
      foregroundColor: foreground,
      textStyle: ltextSmStrong,
      padding: const EdgeInsets.symmetric(horizontal: sm, vertical: ss),
      shape: const RoundedRectangleBorder(borderRadius: brControl),
    );
  }

  /// The panel shape shared by every anchored menu — `HSelect` and any
  /// `MenuAnchor` — so a dropdown always matches the field it hangs off.
  ///
  /// A menu is a floating surface, not an extension of the field: it takes the
  /// card radius and a real shadow, and pads on all four sides so the rounded
  /// hover row set by [_menuButtonTheme] insets from the panel edge.
  static MenuStyle _menuStyle() {
    return MenuStyle(
      backgroundColor: const WidgetStatePropertyAll(lcwhite),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(lcshadow),
      elevation: const WidgetStatePropertyAll(8),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(sxs)),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: brCard,
          side: BorderSide(color: lcgray200),
        ),
      ),
    );
  }

  static MenuThemeData _menuTheme() => MenuThemeData(style: _menuStyle());

  static DropdownMenuThemeData _dropdownMenuTheme() {
    return DropdownMenuThemeData(
      textStyle: ltextSm.copyWith(color: lcblack),
      menuStyle: _menuStyle(),
      inputDecorationTheme: _inputDecorationTheme(),
    );
  }

  /// Menu rows: rounded, inset from the panel edge, tinted on hover and on
  /// keyboard focus so pointer and keyboard land on the same highlight.
  static MenuButtonThemeData _menuButtonTheme() {
    return MenuButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) || states.contains(WidgetState.focused) ? lclllg : lcwhite,
        ),
        foregroundColor: const WidgetStatePropertyAll(lcblack),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        textStyle: WidgetStatePropertyAll(ltextSm),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: ssm, vertical: ss)),
        minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: brInner)),
      ),
    );
  }

  static DialogThemeData _dialogTheme() {
    return DialogThemeData(
      backgroundColor: lcwhite,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: lcshadow,
      shape: const RoundedRectangleBorder(borderRadius: brCard),
      titleTextStyle: ltitleSm.copyWith(color: lcblack),
      contentTextStyle: ltextSm.copyWith(color: lcblack),
      barrierColor: lcscrim,
    );
  }
}

// ---------------------------------------------------------------------------
// Private helpers
// ---------------------------------------------------------------------------

/// A SEN named style built from a hero-ds [HeroType] token on a Google Fonts base,
/// so the weight file actually loads (see [_reweight]).
TextStyle _styled(TextStyle base, TextStyle token) => _reweight(base, token.fontWeight ?? FontWeight.w400).copyWith(
  fontSize: token.fontSize,
  letterSpacing: token.letterSpacing,
  height: kHeroDsLineHeights ? token.height : null,
);

/// The context-free twin of [_styled] for `ThemeData`.
TextStyle _static(TextStyle token) => GoogleFonts.inter(
  fontSize: token.fontSize,
  fontWeight: token.fontWeight,
  letterSpacing: token.letterSpacing,
  height: kHeroDsLineHeights ? token.height : null,
);


/// Re-applies [weight] to a Google Fonts [TextStyle].
///
/// `google_fonts` loads one static font file per weight and bakes that
/// file's identity into [TextStyle.fontFamily] the moment `GoogleFonts.inter()`
/// / `GoogleFonts.raleway()` is first called. A plain
/// `copyWith(fontWeight: ...)` only changes the weight *label* — it keeps
/// pointing at whichever font file was originally loaded (Regular, in this
/// theme), so text keeps rendering at that weight no matter what `.wXXX` is
/// requested. Re-invoking the Google Fonts function with the existing style
/// as a base loads (or reuses) the correct weight-specific font file and
/// repoints `fontFamily` at it, so the requested weight actually renders.
TextStyle _reweight(TextStyle style, FontWeight weight) {
  final fallback = style.fontFamilyFallback;
  final family = (fallback != null && fallback.isNotEmpty) ? fallback.first : null;
  switch (family) {
    case 'Inter':
      return GoogleFonts.inter(textStyle: style, fontWeight: weight);
    case 'Raleway':
      return GoogleFonts.raleway(textStyle: style, fontWeight: weight);
    default:
      return style.copyWith(fontWeight: weight);
  }
}

ButtonThemeData _buildButtonThemeData() {
  return ButtonThemeData(
    colorScheme: HTheme.lightColorScheme.copyWith(secondary: Colors.white),
    textTheme: ButtonTextTheme.primary,
    shape: const RoundedRectangleBorder(borderRadius: brInner),
  );
}

Future<void> setAllowRotation(bool allow) async {
  if (allow) {
    return SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  } else {
    return SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
}
