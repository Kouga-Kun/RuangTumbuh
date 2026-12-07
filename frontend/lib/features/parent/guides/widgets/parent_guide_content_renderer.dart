import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';

/// Safe, zero-dependency editorial Markdown renderer for MajorFit Parent Guides.
/// Renders headings, paragraphs, ordered/unordered lists, blockquotes, horizontal
/// rules, and inline bold/italic/code spans with zero raw Markdown syntax leaked.
class ParentGuideContentRenderer extends StatelessWidget {
  final String markdown;
  final Color accentColor;

  const ParentGuideContentRenderer({
    super.key,
    required this.markdown,
    this.accentColor = MajorFitColors.blue,
  });

  /// Extracts concise key takeaways from numbered or bulleted items in the guide
  /// so the article modal can highlight actionable parent tips without inventing data.
  static List<String> extractKeyPoints(String markdown) {
    final normalized = markdown.replaceAll('\r\n', '\n').replaceAll(r'\n', '\n');
    final lines = normalized.split('\n');
    final points = <String>[];
    final orderedRe = RegExp(r'^\s*\d+\.\s+(.+)$');
    final bulletRe = RegExp(r'^\s*[-*•]\s+(.+)$');

    for (final raw in lines) {
      final m = orderedRe.firstMatch(raw) ?? bulletRe.firstMatch(raw);
      if (m != null) {
        final cleaned = _stripInlineMarkdown(m.group(1)!.trim());
        if (cleaned.isNotEmpty) {
          points.add(cleaned);
        }
      }
      if (points.length >= 3) break;
    }
    return points;
  }

  static String _stripInlineMarkdown(String text) {
    return text
        .replaceAll(RegExp(r'\*\*\*(.+?)\*\*\*'), r'$1')
        .replaceAll(RegExp(r'\*\*(.+?)\*\*'), r'$1')
        .replaceAll(RegExp(r'__(.+?)__'), r'$1')
        .replaceAll(RegExp(r'\*(.+?)\*'), r'$1')
        .replaceAll(RegExp(r'_(.+?)_'), r'$1')
        .replaceAll(RegExp(r'`(.+?)`'), r'$1')
        .trim();
  }

  List<_MdBlock> _parseBlocks(String source) {
    final normalized = source.replaceAll('\r\n', '\n').replaceAll(r'\n', '\n');
    final lines = normalized.split('\n');
    final blocks = <_MdBlock>[];

    final headingRe = RegExp(r'^(#{1,4})\s+(.+)$');
    final orderedRe = RegExp(r'^\s*(\d+)\.\s+(.+)$');
    final bulletRe = RegExp(r'^\s*[-*•]\s+(.+)$');
    final quoteRe = RegExp(r'^\s*>\s?(.*)$');
    final hrRe = RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$');

    final paragraphBuffer = <String>[];

    void flushParagraph() {
      if (paragraphBuffer.isNotEmpty) {
        blocks.add(_MdBlock.paragraph(paragraphBuffer.join(' ').trim()));
        paragraphBuffer.clear();
      }
    }

    int i = 0;
    while (i < lines.length) {
      final line = lines[i].trimRight();

      if (line.trim().isEmpty) {
        flushParagraph();
        i++;
        continue;
      }

      if (hrRe.hasMatch(line)) {
        flushParagraph();
        blocks.add(const _MdBlock.divider());
        i++;
        continue;
      }

      final hMatch = headingRe.firstMatch(line);
      if (hMatch != null) {
        flushParagraph();
        final level = hMatch.group(1)!.length;
        blocks.add(_MdBlock.heading(level, hMatch.group(2)!.trim()));
        i++;
        continue;
      }

      if (quoteRe.hasMatch(line)) {
        flushParagraph();
        final quoteLines = <String>[];
        while (i < lines.length && quoteRe.hasMatch(lines[i])) {
          final qm = quoteRe.firstMatch(lines[i]);
          if (qm != null && qm.group(1)!.trim().isNotEmpty) {
            quoteLines.add(qm.group(1)!.trim());
          }
          i++;
        }
        if (quoteLines.isNotEmpty) {
          blocks.add(_MdBlock.quote(quoteLines.join(' ')));
        }
        continue;
      }

      if (orderedRe.hasMatch(line)) {
        flushParagraph();
        final items = <(String, String)>[];
        while (i < lines.length) {
          final om = orderedRe.firstMatch(lines[i]);
          if (om == null) break;
          items.add((om.group(1)!, om.group(2)!.trim()));
          i++;
        }
        blocks.add(_MdBlock.orderedList(items));
        continue;
      }

      if (bulletRe.hasMatch(line)) {
        flushParagraph();
        final items = <String>[];
        while (i < lines.length) {
          final bm = bulletRe.firstMatch(lines[i]);
          if (bm == null) break;
          items.add(bm.group(1)!.trim());
          i++;
        }
        blocks.add(_MdBlock.unorderedList(items));
        continue;
      }

      paragraphBuffer.add(line.trim());
      i++;
    }

    flushParagraph();
    return blocks;
  }

  List<InlineSpan> _parseInline(String input, TextStyle baseStyle) {
    final spans = <InlineSpan>[];
    final tokenRe = RegExp(
      r'(\*\*\*(.+?)\*\*\*|\*\*(.+?)\*\*|__(.+?)__|\*(.+?)\*|_([^_\s][^_]*?)_|`([^`]+)`|\[([^\]]+)\]\(([^)]+)\))',
    );

    int cursor = 0;
    for (final match in tokenRe.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: input.substring(cursor, match.start), style: baseStyle));
      }

      if (match.group(2) != null) {
        spans.add(TextSpan(
          text: match.group(2),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, color: MajorFitColors.navy),
        ));
      } else if (match.group(3) != null || match.group(4) != null) {
        spans.add(TextSpan(
          text: match.group(3) ?? match.group(4),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700, color: MajorFitColors.navy),
        ));
      } else if (match.group(5) != null || match.group(6) != null) {
        spans.add(TextSpan(
          text: match.group(5) ?? match.group(6),
          style: baseStyle.copyWith(fontStyle: FontStyle.italic, color: const Color(0xFF334155)),
        ));
      } else if (match.group(7) != null) {
        spans.add(TextSpan(
          text: ' ${match.group(7)} ',
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w600,
            color: MajorFitColors.navy,
            backgroundColor: MajorFitColors.surfaceAlt,
          ),
        ));
      } else if (match.group(8) != null) {
        spans.add(TextSpan(
          text: match.group(8),
          style: baseStyle.copyWith(
            color: MajorFitColors.blue,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ));
      }

      cursor = match.end;
    }

    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor), style: baseStyle));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(markdown);
    if (blocks.isEmpty) {
      return const Text(
        'Konten panduan belum tersedia.',
        style: TextStyle(fontSize: 15, color: MajorFitColors.textMuted),
      );
    }

    const bodyStyle = TextStyle(
      fontSize: 15,
      height: 1.72,
      color: Color(0xFF1E293B),
      fontWeight: FontWeight.w400,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < blocks.length; i++) _buildBlock(blocks[i], i == 0, bodyStyle),
      ],
    );
  }

  Widget _buildBlock(_MdBlock block, bool isFirst, TextStyle bodyStyle) {
    return switch (block.type) {
      _MdBlockType.heading => Padding(
          padding: EdgeInsets.only(top: isFirst ? 0 : (block.headingLevel <= 2 ? 24 : 18), bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (block.headingLevel <= 2) ...[
                Container(
                  width: 4,
                  height: 22,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: _parseInline(
                      block.text,
                      TextStyle(
                        fontSize: block.headingLevel <= 2 ? 18.5 : 16,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                        letterSpacing: -0.2,
                        color: MajorFitColors.navy,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      _MdBlockType.paragraph => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text.rich(
            TextSpan(children: _parseInline(block.text, bodyStyle)),
          ),
        ),
      _MdBlockType.quote => Container(
          margin: const EdgeInsets.only(top: 4, bottom: 16),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: MajorFitColors.panelTint,
            borderRadius: BorderRadius.circular(12),
            border: Border(
              left: BorderSide(color: accentColor, width: 3.5),
            ),
          ),
          child: Text.rich(
            TextSpan(
              children: _parseInline(
                block.text,
                bodyStyle.copyWith(fontStyle: FontStyle.italic, color: MajorFitColors.navySoft),
              ),
            ),
          ),
        ),
      _MdBlockType.orderedList => Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: block.orderedItems.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      margin: const EdgeInsets.only(top: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        entry.$1,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: _parseInline(entry.$2, bodyStyle)),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      _MdBlockType.unorderedList => Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: block.bulletItems.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(top: 10),
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: _parseInline(item, bodyStyle)),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      _MdBlockType.divider => const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(color: MajorFitColors.border),
        ),
    };
  }
}

enum _MdBlockType { heading, paragraph, quote, orderedList, unorderedList, divider }

class _MdBlock {
  final _MdBlockType type;
  final int headingLevel;
  final String text;
  final List<(String, String)> orderedItems;
  final List<String> bulletItems;

  const _MdBlock._({
    required this.type,
    this.headingLevel = 2,
    this.text = '',
    this.orderedItems = const [],
    this.bulletItems = const [],
  });

  const _MdBlock.heading(int level, String text)
      : this._(type: _MdBlockType.heading, headingLevel: level, text: text);

  const _MdBlock.paragraph(String text)
      : this._(type: _MdBlockType.paragraph, text: text);

  const _MdBlock.quote(String text)
      : this._(type: _MdBlockType.quote, text: text);

  const _MdBlock.orderedList(List<(String, String)> items)
      : this._(type: _MdBlockType.orderedList, orderedItems: items);

  const _MdBlock.unorderedList(List<String> items)
      : this._(type: _MdBlockType.unorderedList, bulletItems: items);

  const _MdBlock.divider() : this._(type: _MdBlockType.divider);
}
