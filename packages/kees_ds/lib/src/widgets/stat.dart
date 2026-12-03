import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../hero_tokens.dart';
import '../theme.dart';

enum HStatTone { danger, warning, success }

/// A labelled reading (stat.md): a small muted label straight on a `textSmStrong` value.
/// Tone the value only when the reading needs attention.
class HStat extends StatefulWidget {
  final String label;
  final String value;
  final HStatTone? tone;

  /// Tap copies the value; the label reads "Copied" for a moment.
  final bool copyable;

  const HStat({super.key, required this.label, required this.value, this.tone, this.copyable = false});

  @override
  State<HStat> createState() => _HStatState();
}

class _HStatState extends State<HStat> {
  static const _confirm = Duration(milliseconds: 1500);
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(_confirm, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final colour = switch (widget.tone) {
      HStatTone.danger => hero.dangerText,
      HStatTone.warning => hero.warningText,
      HStatTone.success => hero.successText,
      null => hero.text,
    };
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _copied ? 'Copied' : widget.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: HeroType.textXs.copyWith(color: hero.textMuted),
        ),
        Text(
          widget.value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: HeroType.textSmStrong.copyWith(color: colour, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
    if (!widget.copyable) {
      return Semantics(container: true, label: '${widget.label}, ${widget.value}', excludeSemantics: true, child: body);
    }
    return Semantics(
      button: true,
      label: '${widget.label}, ${widget.value}, copy',
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _copy();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _copy,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: HeroSpacing.targetMin),
            child: Align(alignment: AlignmentDirectional.centerStart, child: body),
          ),
        ),
      ),
    );
  }
}

/// Stats in equal columns (stat.md, "Grid"): 16 between columns, 12 between rows, no padding of its own.
class HStatGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;

  const HStatGrid({super.key, required this.children, this.columns = 2}) : assert(columns > 0);

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: HeroSpacing.s3));
      final cells = <Widget>[];
      for (var c = 0; c < columns; c++) {
        if (c > 0) cells.add(const SizedBox(width: HeroSpacing.s4));
        final at = i + c;
        cells.add(Expanded(child: at < children.length ? children[at] : const SizedBox.shrink()));
      }
      rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows);
  }
}
