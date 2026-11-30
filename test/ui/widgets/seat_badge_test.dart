// Tracker #3 — SeatBadge: the seat digit on each score card (§7 D3).
// Written test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/players.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/widgets/seat_badge.dart';

import '../../helpers/pump_themed.dart';

BoxDecoration decorationOf(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.byType(SeatBadge),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  testWidgets('shows the seat as a digit: "1", not "01" (D3)', (tester) async {
    await pumpThemed(
      tester,
      const SeatBadge(seat: 0, color: PlayerColor.color1, active: false),
    );

    expect(find.text('1'), findsOneWidget);
  });

  testWidgets("inactive: the player's color with a 1 px ink border, ink "
      'digit', (tester) async {
    await pumpThemed(
      tester,
      const SeatBadge(seat: 4, color: PlayerColor.color5, active: false),
    );

    final decoration = decorationOf(tester);
    expect(decoration.color, PlayerColor.color5.color); // Mint
    final border = decoration.border! as Border;
    expect(border.isUniform, isTrue);
    expect(border.top.color, AppColors.ink);
    expect(border.top.width, 1);
    expect(tester.widget<Text>(find.text('5')).style?.color, AppColors.ink);
  });

  testWidgets('active: ink with a cream digit', (tester) async {
    await pumpThemed(
      tester,
      const SeatBadge(seat: 4, color: PlayerColor.color5, active: true),
    );

    expect(decorationOf(tester).color, AppColors.ink);
    expect(tester.widget<Text>(find.text('5')).style?.color, AppColors.cream);
  });
}
