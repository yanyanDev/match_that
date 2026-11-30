// Tracker #3 — SeatGrid: children in seat order across, then down, in
// equal columns, without scrolling (§7 D3, D19). Written test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/ui/widgets/seat_grid.dart';

import '../../helpers/pump_themed.dart';

/// [n] boxes keyed 'c0'…'c(n-1)'.
List<Widget> boxes(int n) => [
  for (var i = 0; i < n; i++) SizedBox(key: ValueKey('c$i'), height: 20),
];

Rect rectOf(WidgetTester tester, int i) =>
    tester.getRect(find.byKey(ValueKey('c$i')));

void main() {
  testWidgets('5 children in 4 columns: 0–3 across, then 4 under 0', (
    tester,
  ) async {
    await pumpThemed(tester, SeatGrid(columns: 4, children: boxes(5)));

    for (var i = 1; i < 4; i++) {
      expect(rectOf(tester, i).top, rectOf(tester, 0).top, reason: 'c$i');
      expect(rectOf(tester, i).left, greaterThan(rectOf(tester, i - 1).left));
    }
    expect(rectOf(tester, 4).left, rectOf(tester, 0).left);
    expect(rectOf(tester, 4).top, greaterThan(rectOf(tester, 0).bottom));
  });

  testWidgets('columns are equal, even in a short last row', (tester) async {
    await pumpThemed(tester, SeatGrid(columns: 4, children: boxes(5)));

    final width = rectOf(tester, 0).width;
    for (var i = 1; i < 5; i++) {
      expect(rectOf(tester, i).width, width, reason: 'c$i');
    }
  });

  testWidgets('spacing between columns and rows', (tester) async {
    await pumpThemed(
      tester,
      SeatGrid(columns: 2, spacing: 8, children: boxes(3)),
    );

    expect(rectOf(tester, 1).left - rectOf(tester, 0).right, 8);
    expect(rectOf(tester, 2).top - rectOf(tester, 0).bottom, 8);
  });

  testWidgets('never scrolls (D3)', (tester) async {
    await pumpThemed(tester, SeatGrid(columns: 4, children: boxes(8)));

    expect(find.byType(Scrollable), findsNothing);
  });
}
