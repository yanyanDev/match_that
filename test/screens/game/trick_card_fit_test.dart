// Tracker #3 — fitTrickCard: when the trick card runs out of height, the
// trick name shrinks first, then the timer number (§7 D20). The Missed /
// Matched buttons sit outside the card, so they never shrink (D4). Written
// test-first.
//
// The fitTrickCard tests are pure Dart: the text heights are passed in as
// functions, so they use simple made-up ones instead of laying out real
// text. The stance label group (D21) pumps the real card with the real
// fonts, to check that the label fits and takes no space from the name.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/screens/game/trick_card.dart';
import 'package:match_that/screens/game/trick_card_fit.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/pump_themed.dart';

/// A name that always takes two lines: 2 × font size.
double twoLines(double fontSize) => 2 * fontSize;

/// The timer number plus 20 dp for the bar under it.
double timerAndBar(double fontSize) => fontSize + 20;

TrickCardSizes fit(double available) => fitTrickCard(
  available: available,
  nameHeight: twoLines,
  timerHeight: timerAndBar,
);

/// The card's width on a 360 dp screen: 24 dp page padding on each side.
const smallCardWidth = 360.0 - 2 * 24;

/// The real card, [width] dp wide, with the longest trick name and the
/// longest level name (INTERMEDIATE) beside the stance label.
Future<void> pumpCard(
  WidgetTester tester, {
  required Stance stance,
  double width = smallCardWidth,
}) => pumpThemed(
  tester,
  Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: width,
      height: 400,
      child: TrickCard(
        trick: longLibrary(
          1,
          stance: stance,
          difficulty: Difficulty.intermediate,
        ).single,
        trickTime: secs(60),
        showTimer: false,
        showPoints: false,
      ),
    ),
  ),
);

void main() {
  setUpAll(loadAppFonts);

  test('plenty of room: full sizes, 44 name and 64 timer', () {
    expect(fit(1000), const TrickCardSizes(name: 44, timer: 64));
  });

  test('exactly enough room for full sizes', () {
    expect(fit(2 * 44 + 64 + 20), const TrickCardSizes(name: 44, timer: 64));
  });

  test('a little short: only the name shrinks, the timer stays 64', () {
    // At 36: 72 + 84 = 156 fits; at 38: 76 + 84 = 160 does not.
    expect(fit(156), const TrickCardSizes(name: 36, timer: 64));
  });

  test('shorter: the name stops at its minimum, then the timer shrinks', () {
    // Name at 24: 48. Timer at 50: 70. Total 118.
    expect(fit(118), const TrickCardSizes(name: 24, timer: 50));
  });

  test('impossible: both at their minimums', () {
    expect(fit(10), const TrickCardSizes(name: 24, timer: 40));
  });

  test('the minimums can be set', () {
    expect(
      fitTrickCard(
        available: 10,
        nameHeight: twoLines,
        timerHeight: timerAndBar,
        minName: 20,
        minTimer: 32,
      ),
      const TrickCardSizes(name: 20, timer: 32),
    );
  });

  group('stance label (D21)', () {
    for (final (stance, label) in [
      (Stance.regular, 'STANCE: REGULAR'),
      (Stance.switchStance, 'STANCE: SWITCH'),
    ]) {
      testWidgets('$label fits beside INTERMEDIATE at full size on a 360 dp '
          'screen', (tester) async {
        await pumpCard(tester, stance: stance);

        expect(tester.takeException(), isNull);
        expectOneLine(tester, find.text(label));
        expectFullSize(tester, find.text(label));
      });
    }

    testWidgets('on a narrower card it shrinks: no wrap, no overflow (D20)', (
      tester,
    ) async {
      await pumpCard(tester, stance: Stance.regular, width: 240);

      final label = find.text('STANCE: REGULAR');
      expect(tester.takeException(), isNull);
      expectOneLine(tester, label);
      expect(
        tester.getRect(label).width,
        lessThan(tester.getSize(label).width),
      );
      expect(
        tester.getRect(label).left,
        greaterThan(tester.getRect(find.text('INTERMEDIATE')).right),
      );
    });

    // A guard, not a red test: 47 dp is what the card had before the label.
    testWidgets('the trick name starts where it did without the label', (
      tester,
    ) async {
      await pumpCard(tester, stance: Stance.regular);

      final card = tester.getRect(find.byType(TrickCard));
      final name = tester.getRect(find.text(longestTrick));
      expect(name.top - card.top, moreOrLessEquals(47, epsilon: 0.01));
    });
  });
}
