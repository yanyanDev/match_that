// Tracker #3 — ScoreGrid: every player's score card at once, 2 columns for
// 2–4 players, 4 for 5–8, seat order across then down (§7 D3). Written
// test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/game/score_grid.dart';
import 'package:match_that/ui/widgets/score_card.dart';

import '../../helpers/game_helpers.dart';
import '../../helpers/pump_themed.dart';

Future<void> pumpGrid(WidgetTester tester, int players, {int active = 0}) =>
    pumpThemed(
      tester,
      ScoreGrid(
        players: makePlayers(players),
        scores: const {},
        activeSeat: active,
      ),
    );

/// The rect of the score card showing player P[seat + 1].
Rect cardOf(WidgetTester tester, int seat) => tester.getRect(
  find.ancestor(
    of: find.text('P${seat + 1}'),
    matching: find.byType(ScoreCard),
  ),
);

/// How many cards share the first card's row.
int firstRowLength(WidgetTester tester, int players) => [
  for (var seat = 0; seat < players; seat++)
    if (cardOf(tester, seat).top == cardOf(tester, 0).top) seat,
].length;

void main() {
  for (final (players, columns) in [(2, 2), (3, 2), (4, 2), (5, 4), (8, 4)]) {
    testWidgets('$players players: $columns columns', (tester) async {
      await pumpGrid(tester, players);

      expect(find.byType(ScoreCard), findsNWidgets(players));
      expect(firstRowLength(tester, players), columns);
    });
  }

  testWidgets('seat order runs across, then down', (tester) async {
    await pumpGrid(tester, 8);

    for (var seat = 1; seat < 4; seat++) {
      expect(
        cardOf(tester, seat).left,
        greaterThan(cardOf(tester, seat - 1).left),
      );
    }
    for (var seat = 4; seat < 8; seat++) {
      expect(cardOf(tester, seat).left, cardOf(tester, seat - 4).left);
      expect(cardOf(tester, seat).top, greaterThan(cardOf(tester, 0).bottom));
    }
  });

  testWidgets('only the active seat is active', (tester) async {
    await pumpGrid(tester, 5, active: 3);

    final cards = tester.widgetList<ScoreCard>(find.byType(ScoreCard));
    expect(
      [for (final c in cards) c.active],
      [false, false, false, true, false],
    );
  });

  testWidgets('never scrolls (D3)', (tester) async {
    await pumpGrid(tester, 8);

    expect(find.byType(Scrollable), findsNothing);
  });
}
