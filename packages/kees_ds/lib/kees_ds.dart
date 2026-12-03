/// Hero design system for Flutter.
///
/// `widgets` are the shared H* components, built to `spec/components/*.md` with tokens only.
/// `tokens` is generated from hero-ds (`tokens/build.ts`); never edit it here.
/// `compat` is the bridge for the SEN app: the same `HTheme` API it has today,
/// backed by hero-ds tokens. Import `package:kees_ds/compat/htheme.dart` in
/// place of `lib/ui/utils/htheme.dart` to re-skin the app without touching a
/// widget. New code should use the tokens directly.
library;

export 'src/hero_tokens.dart';
export 'src/theme.dart';
export 'src/widgets/alert.dart';
export 'src/widgets/avatar.dart';
export 'src/widgets/banner.dart';
export 'src/widgets/button.dart';
export 'src/widgets/calendar.dart';
export 'src/widgets/card.dart';
export 'src/widgets/chip.dart';
export 'src/widgets/choice.dart';
export 'src/widgets/crayon.dart';
export 'src/widgets/dialog.dart';
export 'src/widgets/drag.dart';
export 'src/widgets/empty_state.dart';
export 'src/widgets/evidence_card.dart';
export 'src/widgets/field_frame.dart';
export 'src/widgets/list_row.dart';
export 'src/widgets/panel.dart';
export 'src/widgets/press.dart';
export 'src/widgets/progress.dart';
export 'src/widgets/progress_ring.dart';
export 'src/widgets/search.dart';
export 'src/widgets/segmented.dart';
export 'src/widgets/select.dart';
export 'src/widgets/sheet.dart';
export 'src/widgets/side_peek.dart';
export 'src/widgets/slider.dart';
export 'src/widgets/stat.dart';
export 'src/widgets/tag.dart';
export 'src/widgets/text_field.dart';
export 'src/widgets/toast.dart';
