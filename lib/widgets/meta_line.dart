import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'alumni_badge.dart';

/// One piece of a [MetaLine]. Pieces with [onTap] can be tapped.
class MetaPart {
  const MetaPart(this.text, {this.onTap});

  final String text;
  final VoidCallback? onTap;
}

/// Small grey line above a post or comment, e.g.
/// "su/Courses · 2h · @coffee_addict". The community and the username can
/// be tapped to open them, and graduates get an [AlumniBadge] at the end.
/// When the line is too long the text is cut, never the badge.
class MetaLine extends StatefulWidget {
  const MetaLine({
    super.key,
    required this.parts,
    this.showAlumniBadge = false,
    this.style,
  });

  final List<MetaPart> parts;
  final bool showAlumniBadge;

  /// Text style of the line; the small grey meta style by default.
  final TextStyle? style;

  @override
  State<MetaLine> createState() => _MetaLineState();
}

class _MetaLineState extends State<MetaLine> {
  /// One tap recognizer per part, reused between builds and disposed with
  /// the widget.
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  TapGestureRecognizer _recognizer(int index, VoidCallback onTap) {
    while (_recognizers.length <= index) {
      _recognizers.add(TapGestureRecognizer());
    }
    return _recognizers[index]..onTap = onTap;
  }

  @override
  void dispose() {
    for (final TapGestureRecognizer recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<InlineSpan> spans = <InlineSpan>[];
    for (int i = 0; i < widget.parts.length; i++) {
      final MetaPart part = widget.parts[i];
      if (i > 0) spans.add(const TextSpan(text: ' · '));
      spans.add(
        part.onTap == null
            ? TextSpan(text: part.text)
            : TextSpan(
                text: part.text,
                style: const TextStyle(fontWeight: FontWeight.w600),
                recognizer: _recognizer(i, part.onTap!),
              ),
      );
    }

    final Widget line = Text.rich(
      TextSpan(children: spans),
      style: widget.style ?? context.text.meta,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (!widget.showAlumniBadge) return line;
    return Row(
      children: <Widget>[
        Flexible(child: line),
        const SizedBox(width: 6),
        const AlumniBadge(),
      ],
    );
  }
}
