// Tracker #2 — TrickCard (§7 D18): no tint by difficulty, the points stamp
// only when points can be scored (S5) — and the stance label (§7 D21).
// Written test-first.
//
// With showTimer: false the card has no TimerReadout, so it needs no
// GameCubit and can be pumped on its own.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/screens/game/difficulty_meter.dart';
import 'package:match_that/screens/game/points_stamp.dart';
import 'package:match_that/screens/game/trick_card.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/app_text_styles.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/pump_themed.dart';

Future<void> pumpCard(
  WidgetTester tester, {
  Difficulty difficulty = Difficulty.beginner,
  bool showPoints = true,
  Trick? shown,
}) => pumpThemed(
  tester,
  SizedBox(
    height: 300,
    child: TrickCard(
      trick: shown ?? trick('kickflip', 7, difficulty),
      trickTime: secs(60),
      showTimer: false,
      showPoints: showPoints,
    ),
  ),
);

const nollieKickflip = Trick(
  id: 'nollie_kickflip',
  name: 'Nollie Kickflip',
  trick: 'kickflip',
  stance: Stance.nollie,
  modifier: null,
  points: 3,
  difficulty: Difficulty.beginner,
);

/// Fakie, though its name doesn't say so (D21).
const halfcabFlip = Trick(
  id: 'fakie_kickflip_bs180',
  name: 'Halfcab Flip',
  trick: 'kickflip',
  stance: Stance.fakie,
  modifier: Modifier.bs180,
  points: 4,
  difficulty: Difficulty.beginner,
);

/// Where the baseline (the line the letters stand on) of the Text that
/// [finder] finds is on the screen.
double baselineOf(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  // "Dry" = worked out without doing a layout, so a test may ask for it.
  final fromTop = paragraph.getDryBaseline(
    paragraph.constraints,
    TextBaseline.alphabetic,
  )!;
  return paragraph.localToGlobal(Offset(0, fromTop)).dy;
}

void main() {
  setUpAll(loadAppFonts); // the baseline check needs the real fonts

  for (final difficulty in Difficulty.values) {
    testWidgets('${difficulty.name}: no tint, just the ink outline (D18)', (
      tester,
    ) async {
      await pumpCard(tester, difficulty: difficulty);

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(TrickCard),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, isNull);
      expect((decoration.border! as Border).top.color, AppColors.ink);
      expect(find.byType(DifficultyMeter), findsOneWidget);
    });
  }

  testWidgets('shows the points stamp when points can be scored', (
    tester,
  ) async {
    await pumpCard(tester);

    expect(
      find.descendant(of: find.byType(PointsStamp), matching: find.text('7')),
      findsOneWidget,
    );
  });

  testWidgets('no points stamp in sudden death (S5)', (tester) async {
    await pumpCard(tester, showPoints: false);

    expect(find.byType(PointsStamp), findsNothing);
    expect(find.text('PTS'), findsNothing);
  });

  group('stance label (D21)', () {
    testWidgets('a Nollie trick shows STANCE: NOLLIE, in the label style', (
      tester,
    ) async {
      await pumpCard(tester, shown: nollieKickflip);

      final label = find.text('STANCE: NOLLIE');
      expect(label, findsOneWidget);
      expect(tester.widget<Text>(label).style, AppTextStyles.label);
    });

    testWidgets("Halfcab Flip shows STANCE: FAKIE (its name doesn't say it)", (
      tester,
    ) async {
      await pumpCard(tester, shown: halfcabFlip);

      expect(find.text('STANCE: FAKIE'), findsOneWidget);
    });

    testWidgets('still shows in sudden death (no timer, no points)', (
      tester,
    ) async {
      await pumpCard(tester, shown: halfcabFlip, showPoints: false);

      expect(find.byType(PointsStamp), findsNothing);
      expect(find.text('STANCE: FAKIE'), findsOneWidget);
    });

    testWidgets('sits top right, right of the difficulty meter', (
      tester,
    ) async {
      await pumpCard(tester, shown: nollieKickflip);

      final label = tester.getRect(find.text('STANCE: NOLLIE'));
      final card = tester.getRect(find.byType(TrickCard));
      // 1 dp outline + 16 dp padding.
      expect(label.right, moreOrLessEquals(card.right - 17, epsilon: 0.01));
      expect(
        label.left,
        greaterThan(tester.getRect(find.byType(DifficultyMeter)).right),
      );
      expect(
        label.bottom,
        lessThanOrEqualTo(tester.getRect(find.text('Nollie Kickflip')).top),
      );
    });

    testWidgets('stands on the same baseline as the level name', (
      tester,
    ) async {
      await pumpCard(tester, shown: nollieKickflip);

      expect(
        baselineOf(tester, find.text('STANCE: NOLLIE')),
        moreOrLessEquals(baselineOf(tester, find.text('BEGINNER')), epsilon: 1),
      );
    });
  });
}
