import 'package:flutter/material.dart';

import '../../app/colors.dart';

/// Shows the first [lines] lines, with "Read more" only when the text is longer.
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.lines = 2, this.style});

  final String text;
  final int lines;
  final TextStyle? style;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    return LayoutBuilder(builder: (context, box) {
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: style),
        maxLines: widget.lines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: box.maxWidth);
      final long = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.text,
              style: style,
              maxLines: _open ? null : widget.lines,
              overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis),
          if (long)
            InkWell(
              borderRadius: BorderRadius.circular(Radii.sm),
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
                child: Text(_open ? 'Show less' : 'Read more',
                    style: const TextStyle(fontSize: 14, color: AppColors.primaryText, fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      );
    });
  }
}
