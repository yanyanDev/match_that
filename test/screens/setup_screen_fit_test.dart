// D20 audit — Setup fits at 360 × 640 dp with 8 players (§7 D8, D20).
// Written test-first.
//
// Setup already scrolls (D20 allows it): START GAME stays pinned at the
// bottom, and every section must be reachable by scrolling. Labels stay on
// one line (D20).

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/screens/setup_screen.dart';

import '../helpers/fit_helpers.dart';
import '../helpers/setup_screen_helpers.dart';

/// Every label on Setup, top to bottom.
const labels = [
  '01 / PLAYERS',
  '02 / GAME LENGTH',
  'QUICK PLAY',
  '10 TRICKS',
  'FULL GAME',
  '30 TRICKS',
  '03 / DIFFICULTY',
  'Beginner',
  'Intermediate',
  'Advanced',
  'PLAYER NAMES',
  'HOW TO PLAY',
];

/// Setup on a 360 × 640 screen with 8 players.
Future<SetupCubit> pumpSetup(WidgetTester tester) async {
  final setup = SetupCubit();
  for (var i = 0; i < 6; i++) {
    setup.addPlayer(); // 2 → 8 (P1 max)
  }
  await pumpWithSetup(
    tester,
    const SetupScreen(library: <Trick>[]),
    cubit: setup,
  );
  useSmallScreen(tester);
  await tester.pumpAndSettle();
  return setup;
}

/// START GAME and the title are on screen, and every label can be scrolled
/// into view and is on one line.
Future<void> expectSetupFits(WidgetTester tester, String helper) async {
  expectOnScreen(tester, ['MATCH THAT!', 'START GAME']);
  for (final text in [...labels, helper]) {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    expectWithinScreen(tester, finder, reason: text);
    if (text != helper) expectOneLine(tester, finder, reason: text);
  }
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640, 8 players: START GAME fits, every section is '
      'reachable, labels on one line', (tester) async {
    final setup = await pumpSetup(tester);
    expect(setup.state.playerCount, 8);
    expectOnScreen(tester, ['SET IT OFF.', '8']);
    await expectSetupFits(
      tester,
      'Blank names become Player 1, Player 2, etc.',
    );
  });

  testWidgets('360 × 640, 8 players with a name error: the other helper '
      'text fits too', (tester) async {
    final setup = await pumpSetup(tester);
    setup
      ..setName(0, 'Long Name 01')
      ..setName(1, 'Long Name 01'); // a duplicate (P3a)
    await tester.pumpAndSettle();
    await expectSetupFits(tester, 'Fix the player names to start.');
  });
}
