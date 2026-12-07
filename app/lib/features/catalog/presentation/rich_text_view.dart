import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';

/// A formatted description or bio of Chapter's catalogue: a list of blocks, as
/// `functions/src/chapterCatalog/rich.ts` stores them. Blocks and marks this
/// version doesn't know are shown as plain paragraphs and text.
class RichTextView extends ConsumerStatefulWidget {
  const RichTextView(this.blocks, {super.key});

  final List<Map<String, dynamic>> blocks;

  @override
  ConsumerState<RichTextView> createState() => _RichTextViewState();
}

class _RichTextViewState extends ConsumerState<RichTextView> {
  final _links = <String, TapGestureRecognizer>{};

  @override
  void dispose() {
    for (final r in _links.values) {
      r.dispose();
    }
    super.dispose();
  }

  /// Only the links the catalogue may hold: web pages and email addresses.
  GestureRecognizer? _link(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('mailto'))) return null;
    return _links[url!] ??= TapGestureRecognizer()
      ..onTap = () => unawaited(ref.read(linkOpenerProvider).open(uri));
  }

  TextSpan _span(Object? content) => TextSpan(
    children: [
      for (final run in _maps(content))
        if (run['br'] == true) const TextSpan(text: '\n') else _run(run),
    ],
  );

  TextSpan _run(Map<String, dynamic> run) {
    final link = _link(run['link'] as String?);
    return TextSpan(
      text: run['text'] as String? ?? '',
      recognizer: link,
      style: TextStyle(
        fontWeight: run['bold'] == true ? FontWeight.w700 : null,
        fontStyle: run['italic'] == true ? FontStyle.italic : null,
        color: link == null ? null : Theme.of(context).colorScheme.primary,
        decoration: switch ((run['underline'] == true || link != null, run['strike'] == true)) {
          (true, true) => TextDecoration.combine([
            TextDecoration.underline,
            TextDecoration.lineThrough,
          ]),
          (true, false) => TextDecoration.underline,
          (false, true) => TextDecoration.lineThrough,
          _ => null,
        },
      ),
    );
  }

  Widget _block(Map<String, dynamic> block) {
    final body = context.textTheme.bodyLarge;
    final align = switch (block['align']) {
      'center' => TextAlign.center,
      'right' => TextAlign.right,
      'justify' => TextAlign.justify,
      'left' => TextAlign.left,
      _ => TextAlign.start,
    };
    Widget text(TextStyle? style) =>
        Text.rich(_span(block['content']), style: style, textAlign: align);
    switch (block['type']) {
      case 'rule':
        return const Divider();
      case 'heading2':
        return Semantics(header: true, child: text(context.textTheme.headlineSmall));
      case 'heading3':
        return Semantics(header: true, child: text(context.textTheme.titleMedium));
      case 'quote':
        return DecoratedBox(
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: context.chapterColors.highlight, width: 3),
            ),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: ChapterSpacing.md),
            child: text(
              body?.copyWith(fontStyle: FontStyle.italic, color: context.chapterColors.inkMuted),
            ),
          ),
        );
      case 'bulletList' || 'orderedList':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, item) in _maps(block['items']).indexed)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(block['type'] == 'bulletList' ? '•' : '${i + 1}.', style: body),
                  const SizedBox(width: ChapterSpacing.sm),
                  Expanded(child: Text.rich(_span(item['content']), style: body)),
                ],
              ),
          ],
        );
      default:
        return text(body);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, block) in widget.blocks.indexed) ...[
        if (i > 0) const SizedBox(height: ChapterSpacing.md),
        _block(block),
      ],
    ],
  );
}

Iterable<Map<String, dynamic>> _maps(Object? list) =>
    list is List ? list.whereType<Map<String, dynamic>>() : const [];

/// A description or bio, formatted when the catalogue has [rich] text. A long
/// one starts cut short, with Show more.
class ExpandableText extends StatefulWidget {
  const ExpandableText({required this.text, this.rich, super.key});

  final String text;
  final List<Map<String, dynamic>>? rich;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  static const _lines = 6;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rich = widget.rich;
    final formatted = rich != null && rich.isNotEmpty;
    final long =
        widget.text.length > 360 || (formatted && '\n'.allMatches(widget.text).length >= _lines);
    final cut = long && !_expanded;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (formatted)
          _Cut(lines: cut ? _lines : null, child: RichTextView(rich))
        else
          Text(
            widget.text,
            style: context.textTheme.bodyLarge,
            maxLines: cut ? _lines : null,
            overflow: cut ? TextOverflow.fade : null,
          ),
        if (long)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? l10n.bookShowLess : l10n.bookShowMore),
          ),
      ],
    );
  }
}

/// [child] cut to about [lines] lines of body text, fading out at the end.
class _Cut extends StatelessWidget {
  const _Cut({required this.lines, required this.child});

  final int? lines;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lines = this.lines;
    if (lines == null) return child;
    final style = context.textTheme.bodyLarge!;
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * (style.height ?? 1.4);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: line * lines),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black, Colors.black, Colors.transparent],
          stops: [0, 0.8, 1],
        ).createShader(bounds),
        child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: child),
      ),
    );
  }
}
