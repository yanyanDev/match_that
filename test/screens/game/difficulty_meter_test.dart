// Tracker #2 — DifficultyMeter: 1–3 filled bars with the level name in
// small mono text beside them (§7 D18). Written test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/screens/game/difficulty_meter.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/app_text_styles.dart';

import '../../helpers/pump_themed.dart';

/// The decorations of the meter's bars, left to right.
List<BoxDecoration> barsOf(WidgetTester tester) => [
  for (final box in tester.widgetList<DecoratedBox>(
    find.descendant(
      of: find.byType(DifficultyMeter),
      matching: find.byType(DecoratedBox),
    ),
  ))
    box.decoration as BoxDecoration,
];

void main() {
  for (final (difficulty, filled, name) in [
    (Difficulty.beginner, 1, 'BEGINNER'),
    (Difficulty.intermediate, 2, 'INTERMEDIATE'),
    (Difficulty.advanced, 3, 'ADVANCED'),
  ]) {
    testWidgets('$name: $filled of 3 bars filled, then the name', (
      tester,
    ) async {
      await pumpThemed(tester, DifficultyMeter(difficulty: difficulty));

      final bars = barsOf(tester);
      expect(bars, hasLength(3));
      expect(
        [for (final bar in bars) bar.color == AppColors.ink],
        [for (var i = 0; i < 3; i++) i < filled],
      );
      for (final bar in bars) {
        expect((bar.border! as Border).top.color, AppColors.ink);
      }
      expect(find.text(name), findsOneWidget);
    });
  }

  testWidgets('the name is small mono text, beside the bars', (tester) async {
    await pumpThemed(
      tester,
      const DifficultyMeter(difficulty: Difficulty.beginner),
    );

    final style = tester.widget<Text>(find.text('BEGINNER')).style!;
    expect(style.fontFamily, 'IBM Plex Mono');
    expect(style.fontSize, lessThan(AppTextStyles.label.fontSize!));

    final lastBar = tester.getRect(
      find
          .descendant(
            of: find.byType(DifficultyMeter),
            matching: find.byType(DecoratedBox),
          )
          .last,
    );
    expect(
      tester.getRect(find.text('BEGINNER')).left,
      greaterThan(lastBar.right),
    );
  });
}
