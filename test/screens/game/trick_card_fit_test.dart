// Tracker #3 — fitTrickCard: when the trick card runs out of height, the
// trick name shrinks first, then the timer number (§7 D20). The Missed /
// Matched buttons sit outside the card, so they never shrink (D4). Written
// test-first.
//
// Pure Dart: the text heights are passed in as functions, so these tests
// use simple made-up ones instead of laying out real text.

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/game/trick_card_fit.dart';

/// A name that always takes two lines: 2 × font size.
double twoLines(double fontSize) => 2 * fontSize;

/// The timer number plus 20 dp for the bar under it.
double timerAndBar(double fontSize) => fontSize + 20;

TrickCardSizes fit(double available) => fitTrickCard(
  available: available,
  nameHeight: twoLines,
  timerHeight: timerAndBar,
);

void main() {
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
}
