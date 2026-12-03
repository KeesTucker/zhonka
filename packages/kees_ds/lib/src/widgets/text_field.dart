import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'field_frame.dart';

/// Empty, not null: with a null decoration CupertinoTextField paints its own grey behind disabled text.
/// Either way no Material InputDecoration is involved, which is the point (text-field.md, Flutter).
const _bareEditor = BoxDecoration();

/// Single-line text in the shared field frame (text-field.md). Owns its controller and reports strings.
class HTextField extends StatelessWidget {
  final String label;

  /// Hides the label visually; it stays as the field's semantics label.
  final bool hideLabel;
  final String value;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? helper;

  /// Wins over the validator's message.
  final String? error;
  final bool optional;
  final String? placeholder;
  final HFieldSize size;

  /// Decorative (envelope, calendar).
  final IconData? iconStart;

  /// A short suffix ("%", "kg"), drawn in `textMuted`.
  final Widget? iconEnd;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool enabled;
  final bool autofocus;
  final bool obscureText;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode autovalidateMode;

  const HTextField({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.value = '',
    this.onChanged,
    this.onSubmitted,
    this.helper,
    this.error,
    this.optional = false,
    this.placeholder,
    this.size = HFieldSize.lg,
    this.iconStart,
    this.iconEnd,
    this.keyboardType,
    this.textInputAction,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.validator,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
  });

  @override
  Widget build(BuildContext context) => _HTextInput(
    label: label,
    hideLabel: hideLabel,
    value: value,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    helper: helper,
    error: error,
    optional: optional,
    placeholder: placeholder,
    size: size,
    iconStart: iconStart,
    iconEnd: iconEnd,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    enabled: enabled,
    autofocus: autofocus,
    obscureText: obscureText,
    validator: validator,
    autovalidateMode: autovalidateMode,
  );
}

/// Multi-line text in the shared field frame (textarea.md): grows from [minLines] to [maxLines], then scrolls.
/// [maxLength] adds the "12 / 500" counter. [bare] drops the frame for full-bleed editors. Renamed from SEN's HTextArea.
class HTextarea extends StatelessWidget {
  final String label;
  final bool hideLabel;
  final String value;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? helper;
  final String? error;
  final bool optional;
  final String? placeholder;
  final int minLines;
  final int maxLines;
  final int? maxLength;

  /// No frame or box: the editor alone, for full-bleed editors in a sheet. The label stays as semantics.
  final bool bare;

  /// Fills a bounded parent.
  final bool expands;
  final bool enabled;
  final bool autofocus;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode autovalidateMode;

  const HTextarea({
    super.key,
    required this.label,
    this.hideLabel = false,
    this.value = '',
    this.onChanged,
    this.onSubmitted,
    this.helper,
    this.error,
    this.optional = false,
    this.placeholder,
    this.minLines = 3,
    this.maxLines = 8,
    this.maxLength,
    this.bare = false,
    this.expands = false,
    this.enabled = true,
    this.autofocus = false,
    this.validator,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
  });

  @override
  Widget build(BuildContext context) => _HTextInput(
    label: label,
    hideLabel: hideLabel,
    value: value,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    helper: helper,
    error: error,
    optional: optional,
    placeholder: placeholder,
    size: HFieldSize.lg,
    keyboardType: TextInputType.multiline,
    textInputAction: TextInputAction.newline,
    enabled: enabled,
    autofocus: autofocus,
    validator: validator,
    autovalidateMode: autovalidateMode,
    multiline: true,
    minLines: minLines,
    maxLines: maxLines,
    maxLength: maxLength,
    bare: bare,
    expands: expands,
  );
}

/// The editor both fields share: a bare CupertinoTextField (no Material InputDecoration to draw a second
/// border) inside HFieldFrame and HFieldBox, wired to Form through a FormField (text-field.md, Flutter).
class _HTextInput extends StatefulWidget {
  final String label;
  final bool hideLabel;
  final String value;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? helper;
  final String? error;
  final bool optional;
  final String? placeholder;
  final HFieldSize size;
  final IconData? iconStart;
  final Widget? iconEnd;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool enabled;
  final bool autofocus;
  final bool obscureText;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode autovalidateMode;
  final bool multiline;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final bool bare;
  final bool expands;

  const _HTextInput({
    required this.label,
    required this.hideLabel,
    required this.value,
    required this.onChanged,
    required this.onSubmitted,
    required this.helper,
    required this.error,
    required this.optional,
    required this.placeholder,
    required this.size,
    this.iconStart,
    this.iconEnd,
    this.keyboardType,
    this.textInputAction,
    required this.enabled,
    required this.autofocus,
    this.obscureText = false,
    required this.validator,
    required this.autovalidateMode,
    this.multiline = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.maxLength,
    this.bare = false,
    this.expands = false,
  });

  @override
  State<_HTextInput> createState() => _HTextInputState();
}

class _HTextInputState extends State<_HTextInput> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);

  /// What a Form reset goes back to: the value the field was created with.
  late final String _initial = widget.value;
  final FocusNode _focus = FocusNode();
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(_HTextInput old) {
    super.didUpdateWidget(old);
    // Follow the caller when it changes the value itself (a reset, a prefill). While typing the caller
    // echoes the controller's own text back, so this never fires mid-word and the cursor stays put.
    if (widget.value != old.value && widget.value != _controller.text) {
      _controller.value = TextEditingValue(text: widget.value, selection: TextSelection.collapsed(offset: widget.value.length));
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  void _onReset() {
    final text = _initial;
    _controller.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    widget.onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return FormField<String>(
      initialValue: _initial,
      enabled: w.enabled,
      autovalidateMode: w.autovalidateMode,
      // Reads the controller, so a value the caller set from outside is validated too.
      validator: w.validator == null ? null : (_) => w.validator!(_controller.text),
      onReset: _onReset,
      builder: (field) {
        final error = (w.error != null && w.error!.isNotEmpty) ? w.error : field.errorText;
        final hasError = error != null && error.isNotEmpty;
        final editor = Semantics(
          validationResult: hasError ? SemanticsValidationResult.invalid : SemanticsValidationResult.none,
          child: _editor(field),
        );
        if (w.bare) {
          return Semantics(label: w.label, child: editor);
        }
        final box = _box(editor, hasError);
        return HFieldFrame(
          label: w.label,
          hideLabel: w.hideLabel,
          optional: w.optional,
          helper: w.helper,
          error: error,
          counter: w.maxLength == null ? null : _Counter(controller: _controller, max: w.maxLength!),
          child: w.expands ? Expanded(child: box) : box,
        );
      },
    );
  }

  Widget _editor(FormFieldState<String> field) {
    final hero = HeroTheme.of(context);
    final w = widget;
    final multi = w.multiline;
    return CupertinoTextField(
      controller: _controller,
      focusNode: _focus,
      decoration: _bareEditor,
      padding: EdgeInsets.zero,
      placeholder: w.placeholder,
      placeholderStyle: HeroType.textBase.copyWith(color: hero.textSubtle),
      style: HeroType.textBase.copyWith(color: w.enabled ? hero.text : hero.textSubtle),
      cursorColor: hero.borderFocus,
      enabled: w.enabled,
      autofocus: w.autofocus,
      obscureText: w.obscureText,
      keyboardType: w.keyboardType,
      textInputAction: w.textInputAction,
      textAlignVertical: multi ? TextAlignVertical.top : TextAlignVertical.center,
      minLines: w.expands ? null : (multi ? w.minLines : null),
      maxLines: w.expands ? null : (multi ? w.maxLines : 1),
      expands: w.expands,
      maxLength: w.maxLength,
      maxLengthEnforcement: w.maxLength == null ? null : MaxLengthEnforcement.enforced,
      // Room under the field so its helper or error clears the keyboard too (text-field.md, Flutter).
      scrollPadding: const EdgeInsets.fromLTRB(HeroSpacing.s5, HeroSpacing.s5, HeroSpacing.s5, HeroSpacing.s16),
      onChanged: (v) {
        field.didChange(v);
        w.onChanged?.call(v);
      },
      onSubmitted: w.onSubmitted,
    );
  }

  Widget _box(Widget editor, bool hasError) {
    final hero = HeroTheme.of(context);
    final w = widget;
    final height = HFieldMetrics.height(w.size);
    final iconColor = w.enabled ? hero.textMuted : hero.textSubtle;
    final Widget content;
    final EdgeInsets padding;
    if (w.multiline) {
      content = editor;
      padding = const EdgeInsets.symmetric(horizontal: HeroSpacing.s3, vertical: HeroSpacing.s2);
    } else {
      padding = EdgeInsets.symmetric(horizontal: HFieldMetrics.paddingX(w.size));
      // Inner height is the box height less the 1px border top and bottom; the row centres in it.
      content = ConstrainedBox(
        constraints: BoxConstraints(minHeight: height - 2),
        child: Row(
          children: [
            if (w.iconStart != null) ...[
              Icon(w.iconStart, size: HFieldMetrics.icon(w.size), color: iconColor),
              const SizedBox(width: HeroSpacing.s2),
            ],
            Expanded(child: editor),
            if (w.iconEnd != null) ...[
              const SizedBox(width: HeroSpacing.s2),
              IconTheme.merge(
                data: IconThemeData(size: HFieldMetrics.icon(w.size), color: iconColor),
                child: DefaultTextStyle.merge(style: HeroType.textBase.copyWith(color: iconColor), child: w.iconEnd!),
              ),
            ],
          ],
        ),
      );
    }
    final box = HFieldBox(
      focused: _focus.hasFocus,
      hovered: _hovered,
      hasError: hasError,
      enabled: w.enabled,
      padding: padding,
      child: content,
    );
    // The whole box is the hit area; md (40) is padded to 44 (text-field.md, "Hit area").
    final pad = (HeroSpacing.targetMin - height) / 2;
    return MouseRegion(
      cursor: w.enabled ? SystemMouseCursors.text : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: w.enabled ? _focus.requestFocus : null,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: !w.multiline && pad > 0 ? pad : 0),
          child: box,
        ),
      ),
    );
  }
}

/// The live "12 / 500" counter: `textXs`, `textMuted`, tabular figures (textarea.md, Flutter).
class _Counter extends StatelessWidget {
  final TextEditingController controller;
  final int max;
  const _Counter({required this.controller, required this.max});

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, v, _) => Semantics(
        label: '${v.text.characters.length} of $max characters',
        excludeSemantics: true,
        child: Text(
          '${v.text.characters.length} / $max',
          style: HeroType.textXs.copyWith(color: hero.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}
