// Tracker #2 — TrickCard (§7 D18): no tint by difficulty, the points stamp
// only when points can be scored (S5). Written test-first.
//
// With showTimer: false the card has no TimerReadout, so it needs no
// GameCubit and can be pumped on its own.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/screens/game/difficulty_meter.dart';
import 'package:match_that/screens/game/points_stamp.dart';
import 'package:match_that/screens/game/trick_card.dart';
import 'package:match_that/ui/app_colors.dart';

import '../../helpers/game_helpers.dart';
import '../../helpers/pump_themed.dart';

Future<void> pumpCard(
  WidgetTester tester, {
  Difficulty difficulty = Difficulty.beginner,
  bool showPoints = true,
}) => pumpThemed(
  tester,
  SizedBox(
    height: 300,
    child: TrickCard(
      trick: trick('kickflip', 7, difficulty),
      trickTime: secs(60),
      showTimer: false,
      showPoints: showPoints,
    ),
  ),
);

void main() {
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
}
