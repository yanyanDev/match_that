// Tracker #4 — StandingsList: every player's name and score in the pause
// menu, two columns in seat order across then down, the current player
// marked without relying on color, and OUT in sudden death (§7 D19, D3).
// Written test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/players.dart';
import 'package:match_that/screens/game/standings_list.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/widgets/seat_badge.dart';

import '../../helpers/pump_themed.dart';

/// P1…P8 at seats 0…7, each with their own color; P(n) has n × 10 points.
final players = [
  for (var seat = 0; seat < 8; seat++)
    Player(
      id: 'p${seat + 1}',
      seat: seat,
      name: 'P${seat + 1}',
      color: PlayerColor.forSeat(seat),
    ),
];
final scores = {for (final p in players) p.id: (p.seat + 1) * 10};

Future<void> pumpList(
  WidgetTester tester, {
  int currentSeat = 0,
  Set<int> outSeats = const {},
}) => pumpThemed(
  tester,
  StandingsList(
    players: players,
    scores: scores,
    currentSeat: currentSeat,
    outSeats: outSeats,
  ),
);

Finder rowOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(StandingRow));

Finder inRow(String name, Finder matching) =>
    find.descendant(of: rowOf(name), matching: matching);

BoxDecoration fillOf(WidgetTester tester, String name) =>
    tester
            .widget<DecoratedBox>(inRow(name, find.byType(DecoratedBox)).first)
            .decoration
        as BoxDecoration;

void main() {
  testWidgets('8 players: 4 rows of 2, seat order across then down', (
    tester,
  ) async {
    await pumpList(tester);

    Rect rect(String name) => tester.getRect(rowOf(name));
    expect(find.byType(StandingRow), findsNWidgets(8));
    for (var row = 0; row < 4; row++) {
      final left = 'P${2 * row + 1}';
      final right = 'P${2 * row + 2}';
      expect(rect(right).top, rect(left).top, reason: '$left | $right');
      expect(rect(right).left, greaterThan(rect(left).left));
      if (row > 0) {
        expect(rect(left).left, rect('P1').left);
        expect(rect(left).top, greaterThan(rect('P${2 * row - 1}').bottom));
      }
    }
  });

  testWidgets('every row: seat badge, name and score', (tester) async {
    await pumpList(tester);

    for (final player in players) {
      final name = player.name;
      final badge = tester.widget<SeatBadge>(
        inRow(name, find.byType(SeatBadge)),
      );
      expect(badge.seat, player.seat, reason: name);
      expect(inRow(name, find.text('${player.seat + 1}')), findsOneWidget);
      expect(inRow(name, find.text('${scores[player.id]}')), findsOneWidget);
    }
  });

  testWidgets("the current player: their color, and an active badge (the "
      'mark that does not rely on color)', (tester) async {
    await pumpList(tester, currentSeat: 2);

    for (final player in players) {
      final current = player.seat == 2;
      final badge = tester.widget<SeatBadge>(
        inRow(player.name, find.byType(SeatBadge)),
      );
      expect(badge.active, current, reason: player.name);
      expect(
        fillOf(tester, player.name).color,
        current ? player.color.color : isNot(player.color.color),
        reason: player.name,
      );
      final border = fillOf(tester, player.name).border! as Border;
      expect(border.top.color, AppColors.ink);
    }
  });

  testWidgets('sudden death: OUT beside the score, the score still shown', (
    tester,
  ) async {
    await pumpList(tester, outSeats: {2, 5});

    expect(find.text('OUT'), findsNWidgets(2));
    for (final name in ['P3', 'P6']) {
      expect(inRow(name, find.text('OUT')), findsOneWidget);
    }
    expect(inRow('P3', find.text('30')), findsOneWidget);
    // Beside the score: the same line, to its right.
    final score = tester.getRect(inRow('P3', find.text('30')));
    final out = tester.getRect(inRow('P3', find.text('OUT')));
    expect(out.left, greaterThan(score.right));
    expect(out.center.dy, closeTo(score.center.dy, 4));
  });

  testWidgets('never scrolls (D19)', (tester) async {
    await pumpList(tester);

    expect(find.byType(Scrollable), findsNothing);
  });

  testWidgets('a 12-character name with OUT in a 143 dp cell: "…", no '
      'overflow', (tester) async {
    await pumpThemed(
      tester,
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 143,
          child: StandingRow(
            seat: 7,
            name: 'Abcdefghijkl', // 12 chars, the max (P3a)
            score: 120,
            color: PlayerColor.color8,
            current: false,
            out: true,
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final name = tester.widget<Text>(find.text('Abcdefghijkl'));
    expect(name.overflow, TextOverflow.ellipsis);
    expect(name.maxLines, 1);
  });
}
