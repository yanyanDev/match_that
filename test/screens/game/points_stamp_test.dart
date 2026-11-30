// Tracker #2 — PointsStamp: the trick's points as a large Anton number in an
// outlined box with "PTS" underneath (§7 D18). It sits in the timer row, so
// it must never be taller than the timer number (D20). Written test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/game/points_stamp.dart';
import 'package:match_that/screens/game/trick_card.dart';
import 'package:match_that/ui/app_colors.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/pump_themed.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpStamp(WidgetTester tester, {double numberSize = 36}) =>
      pumpThemed(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: PointsStamp(points: 13, numberSize: numberSize),
        ),
      );

  testWidgets('the points in Anton, with PTS underneath', (tester) async {
    await pumpStamp(tester);

    final number = tester.widget<Text>(find.text('13'));
    expect(number.style?.fontFamily, 'Anton');
    expect(number.style?.fontSize, 36);
    expect(
      tester.getRect(find.text('PTS')).top,
      greaterThanOrEqualTo(tester.getRect(find.text('13')).bottom),
    );
  });

  testWidgets('an outlined box: 1 px ink border, no color fill', (
    tester,
  ) async {
    await pumpStamp(tester);

    final decoration =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byType(PointsStamp),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    final border = decoration.border! as Border;
    expect(border.isUniform, isTrue);
    expect(border.top.color, AppColors.ink);
    expect(border.top.width, 1);
    expect(decoration.color, isNull);
  });

  test('its number is 9/16 of the timer number: 64 → 36', () {
    expect(PointsStamp.numberSizeFor(64), 36);
    expect(PointsStamp.numberSizeFor(40), 22.5);
  });

  for (final timerSize in [64.0, 40.0]) {
    testWidgets('never taller than the timer number (timer at $timerSize)', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('88', style: TimerReadout.numberStyle(timerSize)),
            PointsStamp(
              points: 13,
              numberSize: PointsStamp.numberSizeFor(timerSize),
            ),
          ],
        ),
      );

      expect(
        tester.getSize(find.byType(PointsStamp)).height,
        lessThanOrEqualTo(tester.getSize(find.text('88')).height),
      );
    });
  }
}
