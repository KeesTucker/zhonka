# Writes MAPPING.md from tool/colour_log.json (written by gen_compat.py) and the static spacing / radius / type tables below.
# Run after gen_compat.py: python3 tool/gen_mapping.py
import json, re, os
HERE = os.path.dirname(os.path.abspath(__file__)); PKG = os.path.dirname(HERE); DS = os.path.dirname(os.path.dirname(PKG))
log = json.load(open(f"{HERE}/colour_log.json"))
tok = open(f"{PKG}/lib/src/hero_tokens.dart").read()
version = re.search(r"heroDsVersion = '([^']+)'", tok).group(1)
hexes = {m.group(1): m.group(2) for m in re.finditer(r"static const (\w+) = Color\(0x([0-9A-F]{8})\);", tok)}
alias = {m.group(1): m.group(2) for m in re.finditer(r"static const (\w+) = (\w+);", tok)}
def hex_of(expr):
    if expr.startswith("Color("): return "#" + expr[8:-1]
    n = expr.split(".")[-1]
    while n in alias: n = alias[n]
    return "#" + hexes[n][2:] if n in hexes else "?"
rows = [f"| `{name}` | #{before[2:].upper()} | `{expr}` | {hex_of(expr)} | {flag or ''} | {note} |" for name, before, expr, flag, note in log]
HEAD = f"""# SEN theme to hero-ds token mapping

What `lib/compat/htheme.dart` and `lib/compat/htheme_legacy.dart` do to each name in the SEN app's
`HTheme` API. The SEN app (hero-send) keeps calling `context.cblack`, `sm`, `brControl` and
`context.copy.sxl.w600`; this table says which hero-ds token now answers.

This is the engineers' recipe for adopting hero-ds in production: swap the two theme files for
these compat files (or apply the rows by hand), then move widgets onto `HeroColors`,
`HeroSpacing`, `HeroRadius` and `HeroType` directly, deleting rows as you go.

Flags:
- **drastic**: a visible change the team should look at before accepting (PLAN.md "Too drastic").
- **fights**: hero-ds forces a value that feels wrong for SEN; a hero-ds decision is needed (PLAN.md "Fights").
- **missing**: hero-ds has no token for this yet; the mapping is a stand-in (PLAN.md "Missing").

Jake's calls (2026-10-05, from the v4 before/after): ink text, type and spacing snaps, the crayon fold and the Settings
typeface change are **accepted**; the cold slate neutrals were a **fight** (zinc tested, then chalk re-authored as a
violet-tinted neutral); the darker RAG green was **too drastic** (tick-400 added); concern orange was **missing** (cone family
added, warning is the system orange, bark is brand only).

Generated against hero-ds {version} from hero-send `lib/ui/utils/htheme.dart` and `lib/utils/htheme.dart` by
`tool/gen_compat.py`, `tool/gen_legacy.py` and `tool/gen_mapping.py`.

## Spacing

| SEN | Before | hero-ds | After | Flag | Note |
|---|---|---|---|---|---|
| `sxs` | 4 | `HeroSpacing.s1` | 4 | | |
| `ss` | 8 | `HeroSpacing.s2` | 8 | | |
| `ssm` | 12 | `HeroSpacing.s3` | 12 | | |
| `sm` | 16 | `HeroSpacing.s4` | 16 | | |
| `sl` | 24 | `HeroSpacing.s6` | 24 | | |
| `sxl` | 32 | `HeroSpacing.s8` | 32 | | |
| `sxxl` | 45 | `HeroSpacing.s12` | 48 | | accepted 2026-10-05 |
| `sxxxl` | 60 | `HeroSpacing.s16` | 64 | | accepted |
| `sxxxxl` | 72 | `HeroSpacing.s20` | 80 | | accepted |
| `sxxs` | 2 | `HeroSpacing.s1 / 2` | 2 | missing | no 2px step in hero-ds; 5 uses. Decide: add `spacing-0.5` or round up |
| `touchTarget` | 44 | `HeroSpacing.targetMin` | 44 | | 44 everywhere (Jake, 2026-10-05) |
| `hSegmented`, `hSegmentedDense` | 49, 40 | literal | 49, 40 | missing | component sizes, belong in the Segmented spec |
| `contentMaxWidth`, `builderMaxWidth` | 900, 1400 | `HeroLayout.contentMax`, `builderMax` | 900, 1400 | | SEN values kept as the Flutter app shell tokens (Jake, 2026-10-05) |
| `sidePeekWidth`, `sidePeekMaxFraction` | 730, 0.6 | `HeroLayout.sidePeek`, `sidePeekMaxFraction` | 730, 0.6 | | SEN values kept |
| `_horizontalBreakpoint`, `_verticalMedium` | 1023, 668 | `HeroLayout.wide` (1024, tested as `>=`), `HeroLayout.tall` | same | | private in the compat file; v5 widgets read HeroLayout |

## Radius

| SEN | Before | hero-ds | After | Flag | Note |
|---|---|---|---|---|---|
| `rinner` / `brInner` | 8 | `HeroRadius.rLg` | 8 | | same as `rInput` |
| `rcard` / `brCard` | 12 | `HeroRadius.rXl` | 12 | | |
| `rcontrol` / `brControl` | 14 | `HeroRadius.rButton` | 14 | | |
| `rchip` / `brChip` | 14 | `HeroRadius.rButton` | 14 | | hero-ds Badge is a pill; decide in the Chip spec |
| `rsection` / `brSection` | 22 | `HeroRadius.r3xl` | 24 | | |
| `rsheet` / `brSheet` | 24 | `HeroRadius.r3xl` | 24 | | |
| `rpill` / `brPill` | 999 | `HeroRadius.rFull` | 9999 | | |

## Type

The chain `context.copy.sxl.w600` keeps working. `eSize` constants now read `HeroFontSize`; named styles read `HeroType` for size, tracking and weight. Line height (`height:`) is applied only when `kHeroDsLineHeights` is true (default false). All size snaps accepted 2026-10-05.

| SEN | Before | hero-ds | After | Flag | Note |
|---|---|---|---|---|---|
| `eSize.xxxxl` | 43 | `HeroFontSize.t5xl` | 48 | | |
| `eSize.xxxl` | 34 | `HeroFontSize.t4xl` | 36 | | |
| `eSize.xxl` | 27 | `HeroFontSize.t3xl` | 30 | | |
| `eSize.xl` | 22 | `HeroFontSize.t2xl` | 24 | | |
| `eSize.l` | 18 | `HeroFontSize.tLg` | 18 | | |
| `eSize.m` | 14 | `HeroFontSize.tSm` | 14 | | `eSize.m + 2` (16) still equals `tBase` |
| `eSize.s` | 12 | `HeroFontSize.tXs` | 12 | | |
| `eSize.xs` | 9 | `HeroFontSize.tXs` | 12 | | hero-ds has no text under 12 |
| `eSize.xxs` | 7 | `HeroFontSize.tXs` | 12 | | as above |
| `context.heading` | Raleway | Raleway (`HeroType.display*`) | | | legacy theme: Arimo to Raleway (accepted) |
| `context.copy` | Inter | Inter (`HeroType.text*`) | | | legacy theme: Raleway body to Inter (accepted) |
| `display3xl` | Raleway 800 30 / -0.45 | `HeroType.display3xl` | same | | |
| `titleLg` | Inter 600 18 | `HeroType.titleLg` | same | | |
| `titleMd` | Inter 600 16 / 0.14 | `HeroType.titleBase` | 16 / 0 | | tracking 0.14 to 0 |
| `titleSm` | Inter 600 14 / 0.14 | `HeroType.titleSm` | same | | |
| `textMd`, `textMdStrong` | Inter 400/500 16 | `HeroType.textBase`, `textBaseStrong` | same | | |
| `textSm`, `textSmStrong` | Inter 400/500 14 / 0.14 | `HeroType.textSm`, `textSmStrong` | same | | |
| `textXs` | Inter 400 12 / 0.24 | `HeroType.textXs` | same | | |
| `textXsStrong` | Inter 500 12 / 0.24 | `HeroType.textXs` re-weighted 500 | same | missing | hero-ds has no `text-xs-strong` |
| `HTheme.ltextSm` etc. | GoogleFonts.inter(...) | `_static(HeroType.*)` | same | | |
| Cupertino `textStyle.fontSize` | `sm` (16, a spacing const) | `HeroFontSize.tBase` | 16 | | production bug: spacing used as font size; same value |

## Colour

`Before` is the SEN hex; `After` is the hero-ds hex the token resolves to at {version}. Alpha colours keep the SEN alpha over ink.

| SEN | Before | hero-ds | After | Flag | Note |
|---|---|---|---|---|---|
"""
TAIL = """
### Legacy theme (`htheme_legacy.dart`)

| SEN | hero-ds | Flag | Note |
|---|---|---|---|
| `lchero1` coral #E67A7D | `crayonCoral500` | | |
| `lchero2` #01667D | `moss600` | | |
| `lchero3` #335A6C | `moss800` | | the legacy text colour |
| `lchero4` green #54904A | `crayonGreen500` | | |
| `lchero5` #FDB521 | `bark400` | | exact |
| `lchero6` sky #76B9F0 | `crayonBlue500` | | |
| `lchero7` pink #FC86AA | `crayonPink500` | | |
| `lchero8` #D3EDED | `moss100` | | |
| `lchero9` #DEFFE2, `lchero10` #E7F4E9, `lchero11` #F5FFF9 | `tick100`, `crayonGreen100`, `tick50` | | |
| greys #F4F4F4 to #777777 | `chalk100..500` | | |
| `lcblack` #000000 | `text` (ink) | | accepted |
| `heading` Arimo, `copy` Raleway | Raleway, Inter | | accepted; the legacy screens (Settings, login) change face |

## Gaps to decide in hero-ds (from this mapping)

Resolved 2026-10-05: neutrals (chalk is a violet-tinted neutral; `tokens/variants/` keeps zinc and the source values), lighter green steps (tick-400, tick-500), a system alert orange (`cone`, warning set moved onto it; the name is provisional).

Open:
1. **Page canvas contrast.** The canvas is chalk-100 (#F5F3FA) and `text-subtle` (chalk-500) on it is 4.4:1, under AA for 12px helper text. Use `text-muted` for helper text on the canvas, or keep helper text off the canvas.
2. **2px step.** `sxxs` has 5 uses. Add `spacing-0.5` or round to 4.
3. **Categorical palette.** 15 data colours fold onto 8 crayons with collisions (accepted for now; revisit if a chart needs 15 series).
4. **Alpha overlays.** Scrim, shadow tints and press wash are ink-at-alpha literals in compat; widgets should use `HeroShadows.*` and `HeroColors.overlay.withValues(alpha: HeroOpacity.overlay)`.
5. **text-xs-strong.** Add the strong variant at xs or forbid it.
8. **AI accent.** `cgoldenBg` sits on bark-100 for now; decide whether AI affordances get their own semantic token.
"""
open(f"{PKG}/MAPPING.md", "w").write(HEAD + "\n".join(rows) + "\n" + TAIL)
print("MAPPING.md", len(rows), "colour rows")
