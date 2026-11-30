import 'dart:math';

import 'package:flutter/widgets.dart';

/// Lays [children] out in [columns] equal columns, in order across, then
/// down (D3, D19): with 4 columns, seats 1–4 are the top row and 5–8 the
/// one below. Never scrolls.
///
/// Why not `GridView`? It scrolls (D3 forbids that) and makes every cell
/// the same fixed aspect ratio. Here each row is just a [Row] of [Expanded]
/// cells, so a cell is as tall as its content and the widths split evenly.
class SeatGrid extends StatelessWidget {
  const SeatGrid({
    super.key,
    required this.columns,
    this.spacing = 8,
    required this.children,
  });

  final int columns;

  /// Gap between columns and between rows.
  final double spacing;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (var start = 0; start < children.length; start += columns)
        children.sublist(start, min(start + columns, children.length)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) SizedBox(height: spacing),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) SizedBox(width: spacing),
                // A short last row (3, 5 or 7 players) gets empty cells, so
                // its cards stay as wide as the ones above.
                Expanded(
                  child: column < row.length
                      ? row[column]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
