// D20 audit — Results fits at 360 × 640 dp with 8 players and 12-character
// names (§7 D7, D15, D20): a single winner, a sudden-death winner and an
// 8-way shared win. Written test-first.
//
// The standings list already scrolls (D20 allows it): the header and the
// buttons must be on screen, the list must show at least its first row, and
// every row must be reachable by scrolling. Labels stay on one line (D20).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/cubits/game_cubit.dart';
import 'package:match_that/engine/game_state.dart';
import 'package:match_that/screens/results/results_display.dart';
import 'package:match_that/ui/widgets/secondary_button.dart';

import '../../helpers/fake_clock.dart';
import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

/// A game where all 8 players land once (target 8): an 8-way tie, so sudden
/// death has started and its countdown is over. P1 starts it (S6).
Future<(GameCubit, FakeClock)> eightWayTie(WidgetTester tester) async {
  final (cubit, clock) = await pumpGame(
    tester,
    config: timed(target: 8),
    players: eightPlayers,
    library: longLibrary(12),
  );
  useSmallScreen(tester);
  await elapse(tester, clock, secs(3));
  for (var i = 0; i < 8; i++) {
    await tapLabel(tester, 'MATCHED');
    await elapse(tester, clock, secs(i < 7 ? 1 : 3)); // reveal / countdown
  }
  expect(cubit.state.inSuddenDeath, isTrue);
  return (cubit, clock);
}

/// The header and the buttons are on screen with no overflow; the labels
/// are on one line; the first standings row is visible.
void expectResultsFit(
  WidgetTester tester,
  GameState over, {
  required int target,
  required List<String> buttons,
}) {
  final headline = resultsHeadline(over);
  final length = lengthLabel(target);
  expectOnScreen(tester, [
    'GAME COMPLETE',
    headline,
    length,
    'FINAL STANDINGS',
    ...buttons,
  ]);
  for (final label in ['GAME COMPLETE', length, 'FINAL STANDINGS']) {
    expectOneLine(tester, find.text(label), reason: label);
  }
  final first = standings(over).first.player.name;
  expectWithinScreen(tester, find.text(first), reason: 'first row: $first');
}

/// Every standings row can be scrolled into view, and its points label is
/// on one line.
Future<void> expectEveryRowReachable(WidgetTester tester) async {
  for (final player in eightPlayers) {
    final name = find.text(player.name);
    await tester.scrollUntilVisible(
      name,
      40,
      scrollable: find.byType(Scrollable).last,
    );
    expectWithinScreen(tester, name, reason: player.name);
  }
  for (final pts in find.textContaining('PTS').evaluate()) {
    final text = (pts.widget as Text).data!;
    expectOneLine(tester, find.text(text).first, reason: text);
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640, single winner by a call: header, standings and '
      'all three buttons fit', (tester) async {
    final (cubit, clock) = await pumpGame(
      tester,
      config: timed(target: 1),
      players: eightPlayers,
      library: longLibrary(6),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3));
    await tapLabel(tester, 'MATCHED'); // target 1 reached
    expect(cubit.state.phase, GamePhase.gameOver);
    expect(resultsHeadline(cubit.state), 'LONG NAME 01 WINS!');

    expectResultsFit(
      tester,
      cubit.state,
      target: 1,
      buttons: ['PLAY AGAIN', 'NEW GAME', 'UNDO LAST CALL'],
    );
    await expectEveryRowReachable(tester);
  });

  testWidgets('360 × 640, sudden-death winner: the SUDDEN DEATH tag, the '
      'standings and all three buttons fit', (tester) async {
    final (cubit, _) = await eightWayTie(tester);
    await tapLabel(tester, 'MATCHED'); // P1 lands
    for (var i = 0; i < 7; i++) {
      // The button, not the "MISSED" mark in the remaining-players list.
      await tester.tap(find.widgetWithText(SecondaryButton, 'MISSED'));
      await tester.pumpAndSettle(); // everyone else is out
    }
    expect(cubit.state.endReason, GameEndReason.suddenDeathWon);
    expect(resultsHeadline(cubit.state), 'LONG NAME 01 WINS IN SUDDEN DEATH!');

    expectResultsFit(
      tester,
      cubit.state,
      target: 8,
      buttons: ['PLAY AGAIN', 'NEW GAME', 'UNDO LAST CALL'],
    );
    final tag = find.text('SUDDEN DEATH');
    expectWithinScreen(tester, tag);
    expectOneLine(tester, tag);
    await expectEveryRowReachable(tester);
  });

  testWidgets('360 × 640, 8-way shared win (End game in sudden death): the '
      'headline, standings and buttons fit', (tester) async {
    final (cubit, _) = await eightWayTie(tester);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'END GAME'); // shared win (S7)
    expect(cubit.state.winners, hasLength(8));

    expectResultsFit(
      tester,
      cubit.state,
      target: 8,
      buttons: ['PLAY AGAIN', 'NEW GAME'],
    );
    await expectEveryRowReachable(tester);
  });
}
