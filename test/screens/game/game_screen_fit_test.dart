// Tracker #3 — the Game screen fits at 360 × 640 dp with 8 players,
// 12-character names and the longest trick name (§7 D3, D4, D20). Written
// test-first.
//
// No scrolling (D3): every score card is on screen at once. When space runs
// out the trick name shrinks, then the timer number; Missed / Matched stay
// at least 72 dp tall (D4, D20).

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/draw_weights.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/screens/game/points_stamp.dart';
import 'package:match_that/screens/game/remaining_players.dart';
import 'package:match_that/screens/game/trick_card.dart';
import 'package:match_that/ui/widgets/player_name_tag.dart';
import 'package:match_that/ui/widgets/primary_button.dart';
import 'package:match_that/ui/widgets/score_card.dart';
import 'package:match_that/ui/widgets/secondary_button.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

/// The trick card, the timer and both call buttons are on screen, and the
/// buttons are still at least 72 dp tall (D4).
void expectTrickAndCalls(WidgetTester tester) {
  expectWithinScreen(tester, find.text(longestTrick));
  for (final button in [
    find.widgetWithText(SecondaryButton, 'MISSED'),
    find.widgetWithText(PrimaryButton, 'MATCHED'),
  ]) {
    expectWithinScreen(tester, button);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(72));
  }
}

/// Each player's name inside [of] is on screen at once (no scrolling, D3).
/// The Text widget may cut the name with "…"; its box is still on screen.
void expectAllNames(WidgetTester tester, Finder of) {
  for (final player in eightPlayers) {
    expectWithinScreen(
      tester,
      find.descendant(of: of, matching: find.text(player.name)),
      reason: player.name,
    );
  }
}

/// Starts a game at 360 × 640 with the widest header row on the trick card
/// (D21): INTERMEDIATE beside [stance]'s label. Plays up to the first trick,
/// or in [suddenDeath] up to the first sudden-death trick, all 8 tied.
Future<void> pumpStance(
  WidgetTester tester,
  Stance stance, {
  int trickSeconds = 60,
  bool suddenDeath = false,
}) async {
  final (cubit, clock) = await pumpGame(
    tester,
    config: timed(
      target: suddenDeath ? 8 : 10,
      trickTime: secs(trickSeconds),
      weights: DrawWeights(beginner: 0, intermediate: 1, advanced: 0),
    ),
    players: eightPlayers,
    library: longLibrary(
      12,
      stance: stance,
      difficulty: Difficulty.intermediate,
    ),
  );
  useSmallScreen(tester);
  await elapse(tester, clock, secs(3)); // countdown done
  if (suddenDeath) {
    for (var i = 0; i < 8; i++) {
      await tapLabel(tester, 'MATCHED');
      await elapse(tester, clock, secs(i < 7 ? 1 : 3));
    }
  }
  expect(cubit.state.inSuddenDeath, suddenDeath);
}

double nameSize(WidgetTester tester) =>
    tester.widget<Text>(find.text(longestTrick)).style!.fontSize!;

double timerSize(WidgetTester tester) =>
    tester.widget<TimerReadout>(find.byType(TimerReadout)).numberSize;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640, play: all 8 score cards, the trick, timer and '
      'calls fit', (tester) async {
    final (_, clock) = await pumpGame(
      tester,
      config: timed(target: 10),
      players: eightPlayers,
      library: longLibrary(6),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3)); // countdown done

    expect(tester.takeException(), isNull); // no overflow
    expectAllNames(tester, find.byType(ScoreCard));
    expectWithinScreen(tester, find.byType(TimerReadout));
    expectWithinScreen(tester, find.byType(PointsStamp)); // D18
    expectTrickAndCalls(tester);
  });

  testWidgets('360 × 640, play with the longest timer (100 s for 8 players, '
      'G1): 3 digits and the points stamp fit', (tester) async {
    final (_, clock) = await pumpGame(
      tester,
      config: timed(target: 10, trickTime: secs(100)),
      players: eightPlayers,
      library: longLibrary(6),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3));

    expect(tester.takeException(), isNull);
    expectWithinScreen(tester, find.text('100'));
    expectWithinScreen(
      tester,
      find.descendant(
        of: find.byType(PointsStamp),
        matching: find.text('$mostPoints'),
      ),
    );
    expectTrickAndCalls(tester);
  });

  testWidgets('360 × 640: the current-turn line shows the full name (D3)', (
    tester,
  ) async {
    final (cubit, clock) = await pumpGame(
      tester,
      config: timed(target: 10),
      players: eightPlayers,
      library: longLibrary(6),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3));
    for (var i = 0; i < 7; i++) {
      await tapLabel(tester, 'MISSED'); // to P8
    }
    expect(cubit.state.currentPlayer.id, 'p8');

    final name = find.descendant(
      of: find.byType(PlayerNameTag),
      matching: find.text('Long Name 08'),
    );
    expect(tester.takeException(), isNull);
    expectWithinScreen(tester, name);
    // Not cut off: the text was laid out whole, with no "…".
    final paragraph = tester.renderObject<RenderParagraph>(name);
    expect(paragraph.didExceedMaxLines, isFalse);
  });

  testWidgets('360 × 640, sudden death: all 8 tied players, the trick and '
      'calls fit', (tester) async {
    final (cubit, clock) = await pumpGame(
      tester,
      config: timed(target: 8),
      players: eightPlayers,
      library: longLibrary(12),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3));
    for (var i = 0; i < 8; i++) {
      await tapLabel(tester, 'MATCHED'); // everyone lands once: 8-way tie
      await elapse(tester, clock, secs(i < 7 ? 1 : 3)); // reveal / countdown
    }
    expect(cubit.state.inSuddenDeath, isTrue);

    expect(tester.takeException(), isNull);
    expectAllNames(tester, find.byType(RemainingPlayers));
    expect(find.byType(PointsStamp), findsNothing); // no points (S5, D18)
    expectTrickAndCalls(tester);
  });

  group('360 × 640, stance label (D21)', () {
    for (final (stance, label) in [
      (Stance.regular, 'STANCE: REGULAR'),
      (Stance.switchStance, 'STANCE: SWITCH'),
    ]) {
      for (final (what, seconds, suddenDeath) in [
        ('play', 60, false),
        ('play with a 100 s timer', 100, false),
        ('sudden death', 60, true),
      ]) {
        testWidgets('$what: $label fits on one line beside INTERMEDIATE', (
          tester,
        ) async {
          await pumpStance(
            tester,
            stance,
            trickSeconds: seconds,
            suddenDeath: suddenDeath,
          );

          expectOnScreen(tester, ['INTERMEDIATE', label]);
          expectOneLine(tester, find.text(label));
          expectTrickAndCalls(tester);
        });
      }
    }

    // Guards, not red tests: the sizes measured before the label existed.
    for (final seconds in [60, 100]) {
      testWidgets('play, $seconds s: the name (26) and timer (64) are as big '
          'as without the label', (tester) async {
        await pumpStance(tester, Stance.regular, trickSeconds: seconds);

        expect(nameSize(tester), 26);
        expect(timerSize(tester), 64);
      });
    }

    testWidgets('sudden death: the name (36) is as big as without the label', (
      tester,
    ) async {
      await pumpStance(tester, Stance.regular, suddenDeath: true);

      expect(nameSize(tester), 36);
    });
  });
}
