import 'package:flutter/material.dart';
import 'package:sharix_mobile/src/legal/presentation/document_link_text.dart';

class DokuWikiDocument extends StatelessWidget {
  const DokuWikiDocument({super.key, required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(source);
    if (blocks.isEmpty) {
      return const Text('Содержимое документа отсутствует.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < blocks.length; index++) ...[
          if (index > 0) const SizedBox(height: 12),
          _buildBlock(context, blocks[index]),
        ],
      ],
    );
  }

  Widget _buildBlock(BuildContext context, _Block block) => switch (block) {
    _HeadingBlock() => Text(
      block.text,
      style: _headingStyle(context, block.level),
    ),
    _ParagraphBlock() => DocumentLinkText(
      source: block.text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
      parseDokuWikiBold: true,
    ),
    _ListBlock() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < block.items.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    block.ordered ? '${index + 1}.' : '•',
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DocumentLinkText(
                    source: block.items[index],
                    parseDokuWikiBold: true,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
    _TableBlock() => _DocumentTable(block: block),
  };

  TextStyle? _headingStyle(BuildContext context, int level) => switch (level) {
    <= 2 => Theme.of(context).textTheme.headlineSmall,
    3 => Theme.of(context).textTheme.titleLarge,
    4 => Theme.of(context).textTheme.titleMedium,
    _ => Theme.of(context).textTheme.titleSmall,
  };
}

class _DocumentTable extends StatelessWidget {
  const _DocumentTable({required this.block});

  final _TableBlock block;

  @override
  Widget build(BuildContext context) {
    final columnCount = block.rows.fold<int>(
      0,
      (count, row) => row.length > count ? row.length : count,
    );
    if (columnCount == 0) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder.all(color: Theme.of(context).dividerColor),
        defaultColumnWidth: const IntrinsicColumnWidth(),
        children: [
          for (var rowIndex = 0; rowIndex < block.rows.length; rowIndex++)
            TableRow(
              decoration:
                  rowIndex == 0 && block.header
                      ? BoxDecoration(
                        color:
                            Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                      )
                      : null,
              children: [
                for (
                  var columnIndex = 0;
                  columnIndex < columnCount;
                  columnIndex++
                )
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: DocumentLinkText(
                      source:
                          columnIndex < block.rows[rowIndex].length
                              ? block.rows[rowIndex][columnIndex]
                              : '',
                      style:
                          rowIndex == 0 && block.header
                              ? Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)
                              : null,
                      parseDokuWikiBold: true,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

List<_Block> _parseBlocks(String source) {
  final lines = source
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final blocks = <_Block>[];
  var index = 0;

  while (index < lines.length) {
    final raw = lines[index];
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      index++;
      continue;
    }

    final heading = RegExp(r'^(={2,6})\s*(.*?)\s*\1$').firstMatch(trimmed);
    if (heading != null) {
      blocks.add(
        _HeadingBlock(
          7 - (heading.group(1)?.length ?? 2),
          heading.group(2)?.trim() ?? '',
        ),
      );
      index++;
      continue;
    }

    if (RegExp(r'^\s*\*\s+').hasMatch(raw) ||
        RegExp(r'^\s*-\s+').hasMatch(raw)) {
      final ordered = RegExp(r'^\s*-\s+').hasMatch(raw);
      final items = <String>[];
      while (index < lines.length) {
        final line = lines[index];
        final matcher =
            ordered ? RegExp(r'^\s*-\s+(.*)$') : RegExp(r'^\s*\*\s+(.*)$');
        final match = matcher.firstMatch(line);
        if (match == null) break;
        items.add(match.group(1)?.trim() ?? '');
        index++;
      }
      blocks.add(_ListBlock(ordered, items));
      continue;
    }

    if (trimmed.startsWith('^') || trimmed.startsWith('|')) {
      final rows = <List<String>>[];
      final header = trimmed.startsWith('^');
      while (index < lines.length) {
        final line = lines[index].trim();
        if (!line.startsWith('^') && !line.startsWith('|')) break;
        final separator = line.startsWith('^') ? '^' : '|';
        rows.add(
          line
              .split(separator)
              .map((cell) => cell.trim())
              .where((cell) => cell.isNotEmpty)
              .toList(growable: false),
        );
        index++;
      }
      blocks.add(_TableBlock(header, rows));
      continue;
    }

    final paragraph = <String>[];
    while (index < lines.length) {
      final line = lines[index].trim();
      if (line.isEmpty ||
          RegExp(r'^(={2,6})\s*(.*?)\s*\1$').hasMatch(line) ||
          RegExp(r'^[\*-]\s+').hasMatch(line) ||
          line.startsWith('^') ||
          line.startsWith('|')) {
        break;
      }
      paragraph.add(line);
      index++;
    }
    blocks.add(_ParagraphBlock(paragraph.join(' ')));
  }
  return blocks;
}

sealed class _Block {
  const _Block();
}

class _HeadingBlock extends _Block {
  const _HeadingBlock(this.level, this.text);
  final int level;
  final String text;
}

class _ParagraphBlock extends _Block {
  const _ParagraphBlock(this.text);
  final String text;
}

class _ListBlock extends _Block {
  const _ListBlock(this.ordered, this.items);
  final bool ordered;
  final List<String> items;
}

class _TableBlock extends _Block {
  const _TableBlock(this.header, this.rows);
  final bool header;
  final List<List<String>> rows;
}
