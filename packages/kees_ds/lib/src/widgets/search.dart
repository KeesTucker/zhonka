import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../hero_tokens.dart';
import '../theme.dart';
import 'button.dart';
import 'field_frame.dart';

/// Empty, not null: with a null decoration CupertinoTextField paints its own grey behind disabled text.
/// Either way no Material InputDecoration is involved, which is the point (text-field.md, Flutter).
const _bareEditor = BoxDecoration();

/// Finds things in a header, toolbar or list (search.md): a filled field, `MagnifyingGlass` at the start,
/// a clear button once there is text, Escape clears. The label is required and read by screen readers only.
/// The web `shortcut` hint is not offered in Flutter: there is no global key on touch.
class HSearch extends StatefulWidget {
  /// Hidden visually; the field's semantics label ("Search students").
  final String label;

  /// Names what can be found: "Search students, classes, staff".
  final String? placeholder;
  final String value;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// After the clear button or Escape has emptied the field (onChanged gets '' first).
  final VoidCallback? onClear;
  final HFieldSize size;
  final bool enabled;
  final bool autofocus;

  const HSearch({
    super.key,
    required this.label,
    this.placeholder,
    this.value = '',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.size = HFieldSize.lg,
    this.enabled = true,
    this.autofocus = false,
  });

  @override
  State<HSearch> createState() => _HSearchState();
}

class _HSearchState extends State<HSearch> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  final FocusNode _focus = FocusNode();
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_rebuild);
    _controller.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(HSearch old) {
    super.didUpdateWidget(old);
    // Follow a value the caller changed itself; while typing it echoes our own text, so the cursor stays put.
    if (widget.value != old.value && widget.value != _controller.text) {
      _controller.value = TextEditingValue(text: widget.value, selection: TextSelection.collapsed(offset: widget.value.length));
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_rebuild);
    _controller.removeListener(_rebuild);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  /// Escape clears while there is text; on an empty field it passes on (to close a sheet, say).
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape && _controller.text.isNotEmpty) {
      _clear();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final w = widget;
    final height = HFieldMetrics.height(w.size);
    final hasText = _controller.text.isNotEmpty;
    final editor = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: CupertinoTextField(
        controller: _controller,
        focusNode: _focus,
        decoration: _bareEditor,
        padding: EdgeInsets.zero,
        placeholder: w.placeholder,
        placeholderStyle: HeroType.textBase.copyWith(color: hero.textSubtle),
        style: HeroType.textBase.copyWith(color: hero.text),
        cursorColor: hero.borderFocus,
        enabled: w.enabled,
        autofocus: w.autofocus,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        onChanged: w.onChanged,
        onSubmitted: w.onSubmitted,
      ),
    );
    final box = HFieldBox(
      appearance: HFieldAppearance.filled,
      focused: _focus.hasFocus,
      hovered: _hovered,
      enabled: w.enabled,
      // The clear button's own 44 target supplies its inset, so the end padding drops to s1 while it shows.
      padding: EdgeInsetsDirectional.only(start: HFieldMetrics.paddingX(w.size), end: hasText ? HeroSpacing.s1 : HFieldMetrics.paddingX(w.size)),
      child: ConstrainedBox(
        // Inner height is the box height less its 1px border top and bottom.
        constraints: BoxConstraints(minHeight: height - 2),
        child: Row(
          children: [
            Icon(PhosphorIconsRegular.magnifyingGlass, size: HFieldMetrics.icon(w.size), color: hero.textMuted),
            const SizedBox(width: HeroSpacing.s2),
            Expanded(child: editor),
            if (hasText && w.enabled)
              // A 44 target that never grows the box: it overflows the md (40) box's height instead.
              SizedBox(
                width: HeroSpacing.targetMin,
                height: height - 2,
                child: OverflowBox(
                  minHeight: 0,
                  maxHeight: HeroSpacing.targetMin,
                  child: HIconButton(
                    label: 'Clear search',
                    icon: PhosphorIconsRegular.x,
                    size: HButtonSize.sm,
                    shape: HIconButtonShape.circle,
                    onPressed: _clear,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final pad = (HeroSpacing.targetMin - height) / 2;
    return HFieldFrame(
      label: w.label,
      hideLabel: true,
      child: MouseRegion(
        cursor: w.enabled ? SystemMouseCursors.text : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: w.enabled ? _focus.requestFocus : null,
          child: Padding(padding: EdgeInsets.symmetric(vertical: pad > 0 ? pad : 0), child: box),
        ),
      ),
    );
  }
}
