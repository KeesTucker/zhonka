# SEN theme to hero-ds token mapping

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

Generated against hero-ds 0.3.1 from hero-send `lib/ui/utils/htheme.dart` and `lib/utils/htheme.dart` by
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

`Before` is the SEN hex; `After` is the hero-ds hex the token resolves to at 0.3.1. Alpha colours keep the SEN alpha over ink.

| SEN | Before | hero-ds | After | Flag | Note |
|---|---|---|---|---|---|
| `lcnavActive` | #FF01667D | `HeroColors.moss600` | #13667D |  | #01667D to moss-600 #13667D |
| `lcnavInactive` | #FF1C1C1C | `HeroColors.text` | #0F3E4C |  | near-black #1C1C1C to ink (accepted with lcblack) |
| `lcsurface2` | #FFF8F8F8 | `HeroColors.surface` | #FAF9FC |  |  |
| `lcpageBackground` | #FFEBEAEF | `HeroColors.chalk100` | #F5F3FA |  | #EBEAEF page canvas to chalk-100. Jake 2026-10-05: slate read cold, zinc flat; chalk is now a violet-tinted neutral (#F5F3FA), resolved |
| `lccapturePill` | #FF0A667D | `HeroColors.moss600` | #13667D |  |  |
| `lccapturePillBorder` | #FFC7E2FF | `HeroColors.moss200` | #BDDAE0 |  | pale blue border to moss-200 |
| `lcbannerSubtitle` | #FF676767 | `HeroColors.textSubtle` | #737177 |  |  |
| `lcwhite` | #FFFFFFFF | `HeroColors.bg` | #FFFFFF |  |  |
| `lclllg` | #FFF6F6F8 | `HeroColors.chalk50` | #FAF9FC |  |  |
| `lcllg` | #FFEEEEF2 | `HeroColors.chalk100` | #F5F3FA |  |  |
| `lclg` | #FFE5E5EA | `HeroColors.chalk200` | #E5E3EA |  |  |
| `lcg` | #FFD8D8DF | `HeroColors.chalk300` | #D5D3DA |  | SEN has nine greys, hero-ds nine chalk steps plus ink; two SEN steps share chalk-300 |
| `lcdg` | #FFC7C7D0 | `HeroColors.chalk300` | #D5D3DA |  |  |
| `lcddg` | #FFA0A0AE | `HeroColors.chalk400` | #A3A1A7 |  |  |
| `lcdddg` | #FF6B6B7B | `HeroColors.chalk500` | #737177 |  |  |
| `lcblack` | #FF0D0D14 | `HeroColors.text` | #0F3E4C |  | #0D0D14 body text to ink #0F3E4C (Jake 2026-10-05: accepted) |
| `lcprimary1` | #FF1A2B5E | `HeroColors.moss900` | #0F3E4C | drastic | navy ramp to moss ramp (only used by the ColorScheme and three widgets) |
| `lcprimary2` | #FF1E3A8A | `HeroColors.moss600` | #13667D | drastic |  |
| `lcprimary3` | #FF2952A3 | `HeroColors.moss500` | #1F8196 | drastic |  |
| `lcprimary4` | #FF3B6FD4 | `HeroColors.moss400` | #4E9CAD | drastic |  |
| `lcprimary5` | #FF5585E8 | `HeroColors.moss300` | #8BBFCA | drastic |  |
| `lcprimary6` | #FF8AA8F0 | `HeroColors.moss200` | #BDDAE0 | drastic |  |
| `lcprimary7` | #FFC5D5F8 | `HeroColors.moss100` | #E0ECED | drastic |  |
| `lcprimary8` | #FFE8EFFE | `HeroColors.moss50` | #EFF7F8 | drastic |  |
| `lcprimary9` | #FFF0F4FF | `HeroColors.moss50` | #EFF7F8 | drastic |  |
| `lcprimary10` | #FFF7F9FF | `HeroColors.bg` | #FFFFFF | drastic |  |
| `lcprimary11` | #FFFAFBFF | `HeroColors.bg` | #FFFFFF | drastic |  |
| `lcdata1` | #FFFF7043 | `HeroColors.crayonCoral500` | #D06454 | missing | 15 data colours to 8 crayons: nearest hue, with collisions |
| `lcdata2` | #FFFFA726 | `HeroColors.crayonOrange500` | #C57118 | missing |  |
| `lcdata3` | #FFFFCA28 | `HeroColors.bark400` | #FCB521 | missing |  |
| `lcdata4` | #FFD4E157 | `HeroColors.crayonLime500` | #769729 | missing |  |
| `lcdata5` | #FF9CCC65 | `HeroColors.crayonLime500` | #769729 | missing | collides with data4 |
| `lcdata6` | #FF66BB6A | `HeroColors.crayonGreen500` | #3CA059 | missing |  |
| `lcdata7` | #FF26A69A | `HeroColors.crayonTeal500` | #00A394 | missing |  |
| `lcdata8` | #FFEC407A | `HeroColors.crayonPink500` | #C66295 | missing |  |
| `lcdata9` | #FF26C6DA | `HeroColors.crayonTeal500` | #00A394 | missing | collides with data7 |
| `lcdata10` | #FF29B6F6 | `HeroColors.crayonBlue500` | #498BDC | missing |  |
| `lcdata11` | #FF42A5F5 | `HeroColors.crayonBlue500` | #498BDC | missing | collides with data10 |
| `lcdata12` | #FF5C6BC0 | `HeroColors.crayonPurple500` | #9773D0 | missing |  |
| `lcdata13` | #FF7E57C2 | `HeroColors.crayonPurple500` | #9773D0 | missing | collides with data12 |
| `lcdata14` | #FFAB47BC | `HeroColors.crayonPink500` | #C66295 | missing | collides with data8 |
| `lcdata15` | #FFEF5350 | `HeroColors.crayonCoral500` | #D06454 | missing | collides with data1 |
| `lcinfo` | #FF3B82F6 | `HeroColors.infoIcon` | #13667D | drastic | Tailwind blue-500 to moss-600: info stops being blue |
| `lcsuccess` | #FF10B981 | `HeroColors.tick500` | #10B981 |  | exact: tick-500 added 2026-10-05 |
| `lcerror` | #FFEF4444 | `HeroColors.dangerIcon` | #D62127 |  | red-500 to redpen-600 |
| `lcwarning` | #FFF59E0B | `HeroColors.warningIcon` | #EA580C |  | amber-500 to cone-600 (warning is the system orange since 0.3.0) |
| `lcregisterConcern` | #FFEA580C | `HeroColors.cone600` | #EA580C |  | exact: cone (system alert orange) added 2026-10-05; bark stays brand |
| `lcindicatorRed` | #FFF87171 | `HeroColors.dangerIcon` | #D62127 |  | RAG red |
| `lcindicatorRedLight` | #FFFCE4E4 | `HeroColors.redpen100` | #FFE2E2 |  |  |
| `lcindicatorAmber` | #FFFBBF24 | `HeroColors.bark400` | #FCB521 |  | RAG amber, near exact |
| `lcindicatorAmberLight` | #FFFEF2D3 | `HeroColors.bark100` | #FEEFC6 |  |  |
| `lcindicatorGreen` | #FF4ADE80 | `HeroColors.tick400` | #34D399 |  | RAG green: #4ADE80 to tick-400 (Jake: tick-600 was too drastic) |
| `lcindicatorGreenLight` | #FFD3F3DF | `HeroColors.tick100` | #D3F9E8 |  |  |
| `lcgray500` | #FF6B7280 | `HeroColors.chalk500` | #737177 |  |  |
| `lcgray400` | #FF9CA3AF | `HeroColors.chalk400` | #A3A1A7 |  |  |
| `lcfilterBorder` | #FFF1F1F1 | `HeroColors.border` | #E5E3EA |  | #F1F1F1 to chalk-200: hairlines get one token |
| `lcfilterBarBorder` | #FFEEEEEE | `HeroColors.border` | #E5E3EA |  |  |
| `lcsurge600` | #FF1FA6A6 | `HeroColors.crayonTeal500` | #00A394 |  | marketing surge to crayon teal |
| `lcnebula600` | #FF55578D | `HeroColors.crayonPurple700` | #694B96 |  | marketing nebula (indigo) to crayon purple 700 |
| `lcvolt600` | #FFFDB521 | `HeroColors.bark400` | #FCB521 |  | exact |
| `lcsteel600` | #FF5A5A5A | `HeroColors.chalk600` | #545258 |  |  |
| `lcgray200` | #FFE5E7EB | `HeroColors.chalk200` | #E5E3EA |  |  |
| `lcgreen600` | #FF16A34A | `HeroColors.successIcon` | #059669 |  |  |
| `lcgray600` | #FF4B5563 | `HeroColors.chalk600` | #545258 |  |  |
| `lcscrim` | #33000000 | `Color(0x33082631)` | #33082631 | missing | 20% black to 20% overlay (moss-950). Dart tokens have no HeroOpacity-applied colours; widgets should use HeroColors.overlay.withValues(alpha: HeroOpacity.overlay) |
| `lcred` | #FFFF0000 | `HeroColors.dangerIcon` | #D62127 |  | pure red to redpen-600 |
| `lcerrorBg` | #14EF4444 | `HeroColors.dangerBg` | #FEF2F2 |  | 14% red tint to opaque redpen-50 (the *Opaque getters keep working) |
| `lcerrorBorder` | #4DEF4444 | `HeroColors.dangerBorder` | #FBC6C8 |  |  |
| `lcsuccessBg` | #1410B981 | `HeroColors.successBg` | #ECFDF5 |  |  |
| `lcsuccessBorder` | #4D10B981 | `HeroColors.successBorder` | #A4F4CF |  |  |
| `lcwarningBg` | #14F59E0B | `HeroColors.warningBg` | #FFF7ED |  |  |
| `lcwarningBorder` | #4DF59E0B | `HeroColors.warningBorder` | #FED7AA |  |  |
| `lcenhancementBg` | #FFF9F9F9 | `HeroColors.surface` | #FAF9FC |  |  |
| `lcactionRowBorder` | #FFECECEC | `HeroColors.border` | #E5E3EA |  |  |
| `lcgoldenBg` | #FFFFF0D0 | `HeroColors.bark100` | #FEEFC6 | missing | AI accent surface; hero-ds has no AI semantic token |
| `lcsurface3` | #FFF6F6F6 | `HeroColors.surface` | #FAF9FC |  |  |
| `lcprogressTrack` | #FFF4F4F4 | `HeroColors.chalk100` | #F5F3FA |  |  |
| `lcprogressEmpty` | #FFD2D2D2 | `HeroColors.chalk300` | #D5D3DA |  |  |
| `lcgray300` | #FFD1D5DB | `HeroColors.chalk300` | #D5D3DA |  |  |
| `lcgray900` | #FF111827 | `HeroColors.chalk900` | #19171D |  |  |
| `lcdivider` | #FFCCCCCC | `HeroColors.borderStrong` | #D5D3DA |  |  |
| `lcpillBorder` | #FFBABABA | `HeroColors.borderStrong` | #D5D3DA |  | #BABABA to chalk-300 |
| `lcshadow` | #26000000 | `Color(0x260F3E4C)` | #260F3E4C | missing | shadow tint: black 15% to ink 15%. Widgets should use HeroShadows.rest/lift/fly lists instead of a colour |
| `lcshadowSoft` | #0D000000 | `Color(0x0D0F3E4C)` | #0D0F3E4C | missing | as lcshadow |
| `lcshadowLift` | #14000000 | `Color(0x140F3E4C)` | #140F3E4C | missing | as lcshadow |
| `lcpressTint` | #0F000000 | `Color(0x0F0F3E4C)` | #0F0F3E4C | missing | press wash: black 6% to ink 6% |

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
