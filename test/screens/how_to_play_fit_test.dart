// D20 audit — How to play fits at 360 × 640 dp (§7 D16, D20). Written
// test-first.
//
// The screen already scrolls (D16, D20 allows it): the title and the first
// section must be on screen, every section heading must be reachable by
// scrolling, and the headings are labels, so they stay on one line (D20).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/how_to_play_screen.dart';
import 'package:match_that/ui/app_theme.dart';

import '../helpers/fit_helpers.dart';

/// The section headings, top to bottom.
const headings = [
  'THE IDEA',
  'TAKING TURNS',
  'SCORING',
  'THE TIMER',
  'TOO HARD?',
  'WINNING',
  'PAUSE MENU',
  'SUDDEN DEATH',
];

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640: the title and first section fit, every heading is '
      'reachable and on one line', (tester) async {
    useSmallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const HowToPlayScreen()),
    );

    expectOnScreen(tester, ['HOW TO PLAY', headings.first]);
    for (final heading in headings) {
      final finder = find.text(heading);
      await tester.scrollUntilVisible(
        finder,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expectWithinScreen(tester, finder, reason: heading);
      expectOneLine(tester, finder, reason: heading);
    }
    expect(tester.takeException(), isNull);
  });
}
