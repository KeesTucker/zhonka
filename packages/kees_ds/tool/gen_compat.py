import re, sys
SRC = "/Users/jake/Documents/Development/hero-send/lib/ui/utils/htheme.dart"
DST = "/Users/jake/Documents/Development/hero-ds/flutter/kees_ds/lib/compat/htheme.dart"
s = open(SRC).read()
log = []  # (sen name, before, after, flag, note)

def rep(old, new, flag=None, note=""):
    global s
    assert s.count(old) == 1, ("expected once", old, s.count(old))
    s = s.replace(old, new)

HEADER = '''// hero-ds compat theme for the SEN app (hero-send). GENERATED from
// hero-send/lib/ui/utils/htheme.dart by hero-ds/flutter/kees_ds/tool/gen_compat.py:
// same public API (sX, brX, context.cX, HTheme.lcX, the text style chain), every value
// now a hero-ds token. MAPPING.md lists each SEN name, its token and the flags.
//
// This file is a bridge. Widgets that move into kees_ds read HeroColors / HeroSpacing /
// HeroType directly and this file shrinks until it can be deleted.
'''
s = HEADER + s
rep("import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';\nexport 'package:phosphoricons_flutter/phosphoricons_flutter.dart';\n",
    "import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';\nexport 'package:phosphoricons_flutter/phosphoricons_flutter.dart';\n\nimport '../src/hero_tokens.dart';\nexport '../src/hero_tokens.dart';\n\n"
    "/// hero-ds type styles carry a line height (`--leading-*`); the SEN styles never set one.\n"
    "/// Off by default so the first re-skin changes colour, spacing, radius and size only.\n"
    "/// Flip to true to test the full hero-ds type scale (expect tight rows to grow).\n"
    "const kHeroDsLineHeights = false;\n")

# ---- spacing
for name, old, new, note in [
    ("sxxxxl", "72.0", "HeroSpacing.s20", "72 to 80: off the 4px grid"),
    ("sxxxl", "60.0", "HeroSpacing.s16", "60 to 64: off the 4px grid"),
    ("sxxl", "45.0", "HeroSpacing.s12", "45 to 48: off the 4px grid"),
    ("sxl", "32.0", "HeroSpacing.s8", ""),
    ("sl", "24.0", "HeroSpacing.s6", ""),
    ("sm", "16.0", "HeroSpacing.s4", ""),
    ("ssm", "12.0", "HeroSpacing.s3", ""),
    ("ss", "8.0", "HeroSpacing.s2", ""),
    ("sxs", "4.0", "HeroSpacing.s1", ""),
    ("sxxs", "2.0", "HeroSpacing.s1 / 2", "no hero-ds step for 2px"),
]:
    comment = f" // {note}" if note else ""
    rep(f"const {name} = {old};\n", f"const {name} = {new};{comment}\n")

# ---- radius
for name, old, new, note in [
    ("rinner", "8.0", "HeroRadius.rLg", ""), ("rcard", "12.0", "HeroRadius.rXl", ""),
    ("rcontrol", "14.0", "HeroRadius.rButton", ""), ("rsection", "22.0", "HeroRadius.r3xl", "22 to 24"),
    ("rpill", "999.0", "HeroRadius.rFull", ""), ("rsheet", "24.0", "HeroRadius.r3xl", ""),
]:
    comment = f" // {note}" if note else ""
    rep(f"const {name} = {old};\n", f"const {name} = {new};{comment}\n")
rep("const touchTarget = 44.0;\n", "const touchTarget = HeroSpacing.targetMin;\n")
rep("const contentMaxWidth = 900.0;\n", "const contentMaxWidth = HeroLayout.contentMax;\n")
rep("const builderMaxWidth = 1400.0;\n", "const builderMaxWidth = HeroLayout.builderMax;\n")
rep("const sidePeekWidth = 730.0;\n", "const sidePeekWidth = HeroLayout.sidePeek;\n")
rep("const sidePeekMaxFraction = 0.6;\n", "const sidePeekMaxFraction = HeroLayout.sidePeekMaxFraction;\n")

# ---- type sizes
for name, old, new, note in [
    ("xxxxl", "43.0", "HeroFontSize.t5xl", "43 to 48"), ("xxxl", "34.0", "HeroFontSize.t4xl", "34 to 36"),
    ("xxl", "27.0", "HeroFontSize.t3xl", "27 to 30"), ("xl", "22.0", "HeroFontSize.t2xl", "22 to 24"),
    ("l", "18.0", "HeroFontSize.tLg", ""), ("m", "14.0", "HeroFontSize.tSm", ""), ("s", "12.0", "HeroFontSize.tXs", ""),
    ("xs", "9.0", "HeroFontSize.tXs", "9 to 12: hero-ds has no text below 12"),
    ("xxs", "7.0", "HeroFontSize.tXs", "7 to 12: hero-ds has no text below 12"),
]:
    comment = f" // {note}" if note else ""
    rep(f"  static const {name} = {old};\n", f"  static const {name} = {new};{comment}\n")

# ---- named styles -> HeroType
rep("  TextStyle get display3xl => heading.w800.copyWith(fontSize: 30, letterSpacing: -0.45);\n",
    "  TextStyle get display3xl => _styled(heading, HeroType.display3xl);\n")
rep("  TextStyle get titleLg => copy.w600.copyWith(fontSize: eSize.l);\n", "  TextStyle get titleLg => _styled(copy, HeroType.titleLg);\n")
rep("  TextStyle get titleMd => copy.w600.copyWith(fontSize: eSize.m + 2, letterSpacing: 0.14);\n", "  TextStyle get titleMd => _styled(copy, HeroType.titleBase); // tracking 0.14 to 0\n")
rep("  TextStyle get titleSm => copy.w600.copyWith(fontSize: eSize.m, letterSpacing: 0.14);\n", "  TextStyle get titleSm => _styled(copy, HeroType.titleSm);\n")
rep("  TextStyle get textMd => copy.w400.copyWith(fontSize: eSize.m + 2);\n", "  TextStyle get textMd => _styled(copy, HeroType.textBase);\n")
rep("  TextStyle get textMdStrong => copy.w500.copyWith(fontSize: eSize.m + 2);\n", "  TextStyle get textMdStrong => _styled(copy, HeroType.textBaseStrong);\n")
rep("  TextStyle get textSm => copy.w400.copyWith(fontSize: eSize.m, letterSpacing: 0.14);\n", "  TextStyle get textSm => _styled(copy, HeroType.textSm);\n")
rep("  TextStyle get textSmStrong => copy.w500.copyWith(fontSize: eSize.m, letterSpacing: 0.14);\n", "  TextStyle get textSmStrong => _styled(copy, HeroType.textSmStrong);\n")
rep("  TextStyle get textXs => copy.w400.copyWith(fontSize: eSize.s, letterSpacing: 0.24);\n", "  TextStyle get textXs => _styled(copy, HeroType.textXs);\n")
rep("  TextStyle get textXsStrong => copy.w500.copyWith(fontSize: eSize.s, letterSpacing: 0.24);\n",
    "  TextStyle get textXsStrong => _reweight(_styled(copy, HeroType.textXs), FontWeight.w500); // hero-ds has no text-xs-strong\n")

# ---- static styles
rep("  static TextStyle get ltextSm =>\n      GoogleFonts.inter(fontSize: eSize.m, fontWeight: FontWeight.w400, letterSpacing: 0.14);\n",
    "  static TextStyle get ltextSm => _static(HeroType.textSm);\n")
rep("  static TextStyle get ltextSmStrong =>\n      GoogleFonts.inter(fontSize: eSize.m, fontWeight: FontWeight.w500, letterSpacing: 0.14);\n",
    "  static TextStyle get ltextSmStrong => _static(HeroType.textSmStrong);\n")
rep("  static TextStyle get ltextXs =>\n      GoogleFonts.inter(fontSize: eSize.s, fontWeight: FontWeight.w400, letterSpacing: 0.24);\n",
    "  static TextStyle get ltextXs => _static(HeroType.textXs);\n")
rep("  static TextStyle get ltitleSm =>\n      GoogleFonts.inter(fontSize: eSize.m, fontWeight: FontWeight.w600, letterSpacing: 0.14);\n",
    "  static TextStyle get ltitleSm => _static(HeroType.titleSm);\n")
rep("  static TextStyle get ltitleLg => GoogleFonts.inter(fontSize: eSize.l, fontWeight: FontWeight.w600);\n",
    "  static TextStyle get ltitleLg => _static(HeroType.titleLg);\n")

# ---- misc literals
rep("  BoxDecoration get roundedBox => BoxDecoration(color: surface, borderRadius: BorderRadius.circular(8));\n",
    "  BoxDecoration get roundedBox => BoxDecoration(color: surface, borderRadius: brInner);\n")
rep("  BorderRadius get buttonRadius => const BorderRadius.all(Radius.circular(8.0));\n", "  BorderRadius get buttonRadius => brInner;\n")
rep("  EdgeInsets get mH20 => rH(p: const EdgeInsets.only(left: 20, right: 20));\n", "  EdgeInsets get mH20 => rH(p: const EdgeInsets.only(left: HeroSpacing.s5, right: HeroSpacing.s5));\n")
rep("  EdgeInsets get mV20 => rH(p: const EdgeInsets.only(top: 20, bottom: 20));\n", "  EdgeInsets get mV20 => rH(p: const EdgeInsets.only(top: HeroSpacing.s5, bottom: HeroSpacing.s5));\n")
rep("  EdgeInsets get m20 => rH(p: const EdgeInsets.only(left: 20, right: 20, top: 19, bottom: 19));\n",
    "  EdgeInsets get m20 => rH(p: const EdgeInsets.all(HeroSpacing.s5)); // 19 to 20\n")
rep("  EdgeInsets get mH16 => rH(p: const EdgeInsets.only(left: 16, right: 16));\n", "  EdgeInsets get mH16 => rH(p: const EdgeInsets.only(left: HeroSpacing.s4, right: HeroSpacing.s4));\n")
rep("  EdgeInsets get mV16 => rH(p: const EdgeInsets.only(top: 16, bottom: 16));\n", "  EdgeInsets get mV16 => rH(p: const EdgeInsets.only(top: HeroSpacing.s4, bottom: HeroSpacing.s4));\n")
rep("  EdgeInsets get m16 => rH(p: const EdgeInsets.only(left: 16, right: 16, top: 19, bottom: 19));\n",
    "  EdgeInsets get m16 => rH(p: const EdgeInsets.only(left: HeroSpacing.s4, right: HeroSpacing.s4, top: HeroSpacing.s5, bottom: HeroSpacing.s5)); // 19 to 20\n")
rep("    error: Color(0xffb00020),\n", "    error: HeroColors.dangerIcon,\n")
rep("        textStyle: GoogleFonts.inter(color: HTheme.lcprimary1, fontSize: sm),\n",
    "        textStyle: GoogleFonts.inter(color: HTheme.lcprimary1, fontSize: HeroFontSize.tBase), // production passed the spacing const `sm` (16) as a font size\n")
rep("    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),\n",
    "    shape: const RoundedRectangleBorder(borderRadius: brInner),\n")

# ---- colours
COLORS = {
 # name: (token expr, flag, note)
 "lcnavActive": ("HeroColors.moss600", "", "#01667D to moss-600 #13667D"),
 "lcnavInactive": ("HeroColors.text", "", "near-black #1C1C1C to ink (accepted with lcblack)"),
 "lcsurface2": ("HeroColors.surface", "", ""),
 "lcpageBackground": ("HeroColors.chalk100", "", "#EBEAEF page canvas to chalk-100. Jake 2026-10-05: slate read cold, zinc flat; chalk is now a violet-tinted neutral (#F5F3FA), resolved"),
 "lccapturePill": ("HeroColors.moss600", "", ""),
 "lccapturePillBorder": ("HeroColors.moss200", "", "pale blue border to moss-200"),
 "lcbannerSubtitle": ("HeroColors.textSubtle", "", ""),
 "lcwhite": ("HeroColors.bg", "", ""),
 "lclllg": ("HeroColors.chalk50", "", ""),
 "lcllg": ("HeroColors.chalk100", "", ""),
 "lclg": ("HeroColors.chalk200", "", ""),
 "lcg": ("HeroColors.chalk300", "", "SEN has nine greys, hero-ds nine chalk steps plus ink; two SEN steps share chalk-300"),
 "lcdg": ("HeroColors.chalk300", "", ""),
 "lcddg": ("HeroColors.chalk400", "", ""),
 "lcdddg": ("HeroColors.chalk500", "", ""),
 "lcblack": ("HeroColors.text", "", "#0D0D14 body text to ink #0F3E4C (Jake 2026-10-05: accepted)"),
 "lcprimary1": ("HeroColors.moss900", "drastic", "navy ramp to moss ramp (only used by the ColorScheme and three widgets)"),
 "lcprimary2": ("HeroColors.moss600", "drastic", ""),
 "lcprimary3": ("HeroColors.moss500", "drastic", ""),
 "lcprimary4": ("HeroColors.moss400", "drastic", ""),
 "lcprimary5": ("HeroColors.moss300", "drastic", ""),
 "lcprimary6": ("HeroColors.moss200", "drastic", ""),
 "lcprimary7": ("HeroColors.moss100", "drastic", ""),
 "lcprimary8": ("HeroColors.moss50", "drastic", ""),
 "lcprimary9": ("HeroColors.moss50", "drastic", ""),
 "lcprimary10": ("HeroColors.bg", "drastic", ""),
 "lcprimary11": ("HeroColors.bg", "drastic", ""),
 "lcdata1": ("HeroColors.crayonCoral500", "missing", "15 data colours to 8 crayons: nearest hue, with collisions"),
 "lcdata2": ("HeroColors.crayonOrange500", "missing", ""),
 "lcdata3": ("HeroColors.bark400", "missing", ""),
 "lcdata4": ("HeroColors.crayonLime500", "missing", ""),
 "lcdata5": ("HeroColors.crayonLime500", "missing", "collides with data4"),
 "lcdata6": ("HeroColors.crayonGreen500", "missing", ""),
 "lcdata7": ("HeroColors.crayonTeal500", "missing", ""),
 "lcdata8": ("HeroColors.crayonPink500", "missing", ""),
 "lcdata9": ("HeroColors.crayonTeal500", "missing", "collides with data7"),
 "lcdata10": ("HeroColors.crayonBlue500", "missing", ""),
 "lcdata11": ("HeroColors.crayonBlue500", "missing", "collides with data10"),
 "lcdata12": ("HeroColors.crayonPurple500", "missing", ""),
 "lcdata13": ("HeroColors.crayonPurple500", "missing", "collides with data12"),
 "lcdata14": ("HeroColors.crayonPink500", "missing", "collides with data8"),
 "lcdata15": ("HeroColors.crayonCoral500", "missing", "collides with data1"),
 "lcinfo": ("HeroColors.infoIcon", "drastic", "Tailwind blue-500 to moss-600: info stops being blue"),
 "lcsuccess": ("HeroColors.tick500", "", "exact: tick-500 added 2026-10-05"),
 "lcerror": ("HeroColors.dangerIcon", "", "red-500 to redpen-600"),
 "lcwarning": ("HeroColors.warningIcon", "", "amber-500 to cone-600 (warning is the system orange since 0.3.0)"),
 "lcregisterConcern": ("HeroColors.cone600", "", "exact: cone (system alert orange) added 2026-10-05; bark stays brand"),
 "lcindicatorRed": ("HeroColors.dangerIcon", "", "RAG red"),
 "lcindicatorRedLight": ("HeroColors.redpen100", "", ""),
 "lcindicatorAmber": ("HeroColors.bark400", "", "RAG amber, near exact"),
 "lcindicatorAmberLight": ("HeroColors.bark100", "", ""),
 "lcindicatorGreen": ("HeroColors.tick400", "", "RAG green: #4ADE80 to tick-400 (Jake: tick-600 was too drastic)"),
 "lcindicatorGreenLight": ("HeroColors.tick100", "", ""),
 "lcgray500": ("HeroColors.chalk500", "", ""),
 "lcgray400": ("HeroColors.chalk400", "", ""),
 "lcfilterBorder": ("HeroColors.border", "", "#F1F1F1 to chalk-200: hairlines get one token"),
 "lcfilterBarBorder": ("HeroColors.border", "", ""),
 "lcsurge600": ("HeroColors.crayonTeal500", "", "marketing surge to crayon teal"),
 "lcnebula600": ("HeroColors.crayonPurple700", "", "marketing nebula (indigo) to crayon purple 700"),
 "lcvolt600": ("HeroColors.bark400", "", "exact"),
 "lcsteel600": ("HeroColors.chalk600", "", ""),
 "lcgray200": ("HeroColors.chalk200", "", ""),
 "lcgreen600": ("HeroColors.successIcon", "", ""),
 "lcgray600": ("HeroColors.chalk600", "", ""),
 "lcred": ("HeroColors.dangerIcon", "", "pure red to redpen-600"),
 "lcerrorBg": ("HeroColors.dangerBg", "", "14% red tint to opaque redpen-50 (the *Opaque getters keep working)"),
 "lcerrorBorder": ("HeroColors.dangerBorder", "", ""),
 "lcsuccessBg": ("HeroColors.successBg", "", ""),
 "lcsuccessBorder": ("HeroColors.successBorder", "", ""),
 "lcwarningBg": ("HeroColors.warningBg", "", ""),
 "lcwarningBorder": ("HeroColors.warningBorder", "", ""),
 "lcenhancementBg": ("HeroColors.surface", "", ""),
 "lcactionRowBorder": ("HeroColors.border", "", ""),
 "lcgoldenBg": ("HeroColors.bark100", "missing", "AI accent surface; hero-ds has no AI semantic token"),
 "lcsurface3": ("HeroColors.surface", "", ""),
 "lcprogressTrack": ("HeroColors.chalk100", "", ""),
 "lcprogressEmpty": ("HeroColors.chalk300", "", ""),
 "lcgray300": ("HeroColors.chalk300", "", ""),
 "lcgray900": ("HeroColors.chalk900", "", ""),
 "lcdivider": ("HeroColors.borderStrong", "", ""),
 "lcpillBorder": ("HeroColors.borderStrong", "", "#BABABA to chalk-300"),
 # alpha colours: const Color cannot take another const Color's alpha, so these are ink (moss-950 / 900) with the SEN alpha
 "lcscrim": ("Color(0x33082631)", "missing", "20% black to 20% overlay (moss-950). Dart tokens have no HeroOpacity-applied colours; widgets should use HeroColors.overlay.withValues(alpha: HeroOpacity.overlay)"),
 "lcshadow": ("Color(0x260F3E4C)", "missing", "shadow tint: black 15% to ink 15%. Widgets should use HeroShadows.rest/lift/fly lists instead of a colour"),
 "lcshadowSoft": ("Color(0x0D0F3E4C)", "missing", "as lcshadow"),
 "lcshadowLift": ("Color(0x140F3E4C)", "missing", "as lcshadow"),
 "lcpressTint": ("Color(0x0F0F3E4C)", "missing", "press wash: black 6% to ink 6%"),
}
pat = re.compile(r"^(  static const )(lc\w+)( = )Color\((0x[0-9a-fA-F]{8})\);(.*)$", re.M)
seen = set()
def sub(m):
    name = m.group(2); seen.add(name)
    if name not in COLORS: raise SystemExit(f"unmapped colour {name}")
    expr, flag, note = COLORS[name]
    log.append((name, m.group(4), expr, flag, note))
    tail = m.group(5)
    return f"{m.group(1)}{name}{m.group(3)}{expr};{tail}"
s = pat.sub(sub, s)
missing = set(COLORS) - seen
assert not missing, missing

# helpers appended before _reweight
rep("// ---------------------------------------------------------------------------\n// Private helpers\n// ---------------------------------------------------------------------------\n",
    "// ---------------------------------------------------------------------------\n// Private helpers\n// ---------------------------------------------------------------------------\n\n"
    "/// A SEN named style built from a hero-ds [HeroType] token on a Google Fonts base,\n"
    "/// so the weight file actually loads (see [_reweight]).\n"
    "TextStyle _styled(TextStyle base, TextStyle token) => _reweight(base, token.fontWeight ?? FontWeight.w400).copyWith(\n"
    "  fontSize: token.fontSize,\n"
    "  letterSpacing: token.letterSpacing,\n"
    "  height: kHeroDsLineHeights ? token.height : null,\n"
    ");\n\n"
    "/// The context-free twin of [_styled] for `ThemeData`.\n"
    "TextStyle _static(TextStyle token) => GoogleFonts.inter(\n"
    "  fontSize: token.fontSize,\n"
    "  fontWeight: token.fontWeight,\n"
    "  letterSpacing: token.letterSpacing,\n"
    "  height: kHeroDsLineHeights ? token.height : null,\n"
    ");\n\n")

open(DST, "w").write(s)
import json
import os
json.dump(log, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "colour_log.json"), "w"), indent=1)
print("compat written", len(log), "colours")
