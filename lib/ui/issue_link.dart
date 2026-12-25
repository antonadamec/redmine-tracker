import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'theme.dart';
import 'widgets.dart';

/// Číslo úlohy, ktoré ju otvorí v prehliadači.
class IssueLink extends StatefulWidget {
  const IssueLink(
    this.id, {
    super.key,
    required this.text,
    this.style,
    this.color,
  });
  final int id;
  final TextStyle? style;
  final Color? color;
  final String text;
  @override
  State<IssueLink> createState() => _IssueLinkState();
}

class _IssueLinkState extends State<IssueLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final color = widget.color ?? context.c.primary;
    final text = Text(
      widget.text,
      maxLines: 1,
      style: (widget.style ?? const TextStyle()).copyWith(
        color: color,
        decoration: _hover ? TextDecoration.underline : null,
        decorationColor: color,
      ),
    );
    if (app.issueUrl(widget.id) == null) return text;
    return Semantics(
      link: true,
      child: Tooltip(
        message: 'Otvoriť úlohu v prehliadači',
        waitDuration: const Duration(milliseconds: 600),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => app.openIssue(widget.id),
            child: text,
          ),
        ),
      ),
    );
  }
}

/// Text, v ktorom je číslo úlohy odkazom: [before]`#123`[after].
class IssueText extends StatefulWidget {
  const IssueText(
    this.issue, {
    super.key,
    this.before = '',
    this.after,
    this.style,
    this.linkColor,
    this.maxLines,
  });

  final IssueRef issue;
  final String before;

  /// Predvolene názov úlohy.
  final String? after;
  final TextStyle? style;
  final Color? linkColor;
  final int? maxLines;
  @override
  State<IssueText> createState() => _IssueTextState();
}

class _IssueTextState extends State<IssueText> {
  late final _app = AppScope.read(context);
  late final _tap = TapGestureRecognizer()
    ..onTap = () => _app.openIssue(widget.issue.id);
  bool _hover = false;

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    final color = widget.linkColor ?? context.c.primary;
    final link = _app.issueUrl(issue.id) != null;
    return Text.rich(
      TextSpan(
        children: [
          if (widget.before.isNotEmpty) TextSpan(text: widget.before),
          if (!issue.isNone)
            TextSpan(
              text: '#${issue.id}',
              recognizer: link ? _tap : null,
              mouseCursor: link ? SystemMouseCursors.click : null,
              onEnter: link ? (_) => setState(() => _hover = true) : null,
              onExit: link ? (_) => setState(() => _hover = false) : null,
              style: TextStyle(
                color: color,
                decoration: _hover ? TextDecoration.underline : null,
                decorationColor: color,
              ),
            ),
          TextSpan(
            text:
                widget.after ??
                (issue.isNone ? issue.subject : ' ${issue.subject}'),
          ),
        ],
      ),
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      style: widget.style,
    );
  }
}
