import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentLinkText extends StatefulWidget {
  const DocumentLinkText({
    super.key,
    required this.source,
    this.style,
    this.parseDokuWikiBold = false,
  });

  final String source;
  final TextStyle? style;
  final bool parseDokuWikiBold;

  @override
  State<DocumentLinkText> createState() => _DocumentLinkTextState();
}

class _DocumentLinkTextState extends State<DocumentLinkText> {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];
  List<InlineSpan> _spans = const <InlineSpan>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebuildSpans();
  }

  @override
  void didUpdateWidget(covariant DocumentLinkText oldWidget) {
    super.didUpdateWidget(oldWidget);
    _rebuildSpans();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  void _rebuildSpans() {
    _disposeRecognizers();
    _spans = _inlineSpans(
      context,
      widget.source,
      widget.style,
      parseDokuWikiBold: widget.parseDokuWikiBold,
      recognizers: _recognizers,
    );
  }

  @override
  Widget build(BuildContext context) =>
      Text.rich(TextSpan(children: _spans), style: widget.style);
}

List<InlineSpan> _inlineSpans(
  BuildContext context,
  String source,
  TextStyle? baseStyle, {
  required bool parseDokuWikiBold,
  required List<TapGestureRecognizer> recognizers,
}) {
  final tokenPatterns = <String>[
    if (parseDokuWikiBold) r'\*\*.*?\*\*',
    r'\[\[https?://[^\]]+\]\]',
    r'https?://[^\s<]*[^\s<\.,;:!?]',
  ];
  final pattern = RegExp('(${tokenPatterns.join('|')})');
  final result = <InlineSpan>[];
  var offset = 0;

  for (final match in pattern.allMatches(source)) {
    if (match.start > offset) {
      result.add(TextSpan(text: source.substring(offset, match.start)));
    }

    final token = match.group(0) ?? '';
    if (parseDokuWikiBold && token.startsWith('**') && token.endsWith('**')) {
      result.addAll(
        _inlineSpans(
          context,
          token.substring(2, token.length - 2),
          (baseStyle ?? const TextStyle()).copyWith(
            fontWeight: FontWeight.w700,
          ),
          parseDokuWikiBold: false,
          recognizers: recognizers,
        ),
      );
    } else {
      final link = _linkParts(token);
      final recognizer =
          TapGestureRecognizer()..onTap = () => _openLink(context, link.$1);
      recognizers.add(recognizer);
      final linkStyle =
          baseStyle ??
          Theme.of(context).textTheme.bodyMedium ??
          const TextStyle();
      result.add(
        TextSpan(
          text: link.$2,
          recognizer: recognizer,
          style: linkStyle.copyWith(
            color: Theme.of(context).colorScheme.primary,
            decoration: TextDecoration.underline,
            decorationColor: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }
    offset = match.end;
  }

  if (offset < source.length) {
    result.add(TextSpan(text: source.substring(offset)));
  }
  return result;
}

(String, String) _linkParts(String token) {
  if (token.startsWith('[[') && token.endsWith(']]')) {
    final body = token.substring(2, token.length - 2);
    final separator = body.indexOf('|');
    if (separator >= 0) {
      return (
        body.substring(0, separator).trim(),
        body.substring(separator + 1).trim(),
      );
    }
    return (body.trim(), body.trim());
  }
  return (token, token);
}

Future<void> _openLink(BuildContext context, String source) async {
  final uri = Uri.tryParse(source);
  if (uri == null || !{'http', 'https'}.contains(uri.scheme.toLowerCase())) {
    _showOpenError(context);
    return;
  }

  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) _showOpenError(context);
  } catch (_) {
    if (context.mounted) _showOpenError(context);
  }
}

void _showOpenError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).legalLinkOpenFailed)),
  );
}
