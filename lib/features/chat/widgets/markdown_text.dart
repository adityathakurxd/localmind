import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';

/// Renders the Markdown Gemma writes (bold, lists, headings, code).
///
/// flutter_markdown_plus still reads the theme of `package:flutter/material`,
/// so the style sheet is built here from our `material_ui` theme instead.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.data, {this.color, super.key});

  final String data;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final base = textTheme.bodyMedium!.copyWith(color: color, height: 1.5);
    final heading = base.copyWith(fontWeight: FontWeight.w600);

    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: base,
        a: base.copyWith(color: Theme.of(context).colorScheme.primary),
        strong: base.copyWith(fontWeight: FontWeight.w600),
        em: base.copyWith(fontStyle: FontStyle.italic),
        del: base.copyWith(decoration: TextDecoration.lineThrough),
        h1: heading.copyWith(fontSize: 20),
        h2: heading.copyWith(fontSize: 18),
        h3: heading.copyWith(fontSize: 16),
        h4: heading,
        h5: heading,
        h6: heading,
        listBullet: base,
        blockquote: base,
        tableHead: heading,
        tableBody: base,
        code: base.copyWith(
          fontFamily: 'monospace',
          backgroundColor: AppColors.surfaceMuted,
        ),
        blockSpacing: 10,
        listIndent: 20,
        blockquoteDecoration: BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.border, width: 3)),
        ),
        blockquotePadding: const EdgeInsets.only(left: 12),
      ),
    );
  }
}
