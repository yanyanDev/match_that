// D20 audit — Names and its edit dialog fit at 360 × 640 dp with 8 players
// and 12-character names (§7 D13, D20). Written test-first.
//
// The list of names already scrolls (D20 allows it): the headline, helper
// text and DONE must be on screen, and every row must be reachable by
// scrolling. The edit dialog doesn't scroll. Labels, including the name
// error lines, stay on one line (D20).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/screens/names_screen.dart';

import '../helpers/fit_helpers.dart';
import '../helpers/setup_screen_helpers.dart';

/// Names on a 360 × 640 screen with 8 seats, seat N named [nameFor] N.
Future<void> pumpNames(
  WidgetTester tester, {
  required String Function(int seat) nameFor,
}) async {
  final setup = SetupCubit();
  for (var i = 0; i < 6; i++) {
    setup.addPlayer(); // 2 → 8 (P1 max)
  }
  for (var seat = 0; seat < 8; seat++) {
    setup.setName(seat, nameFor(seat));
  }
  await pumpWithSetup(tester, const NamesScreen(), cubit: setup);
  useSmallScreen(tester);
  await tester.pumpAndSettle();
}

/// Scrolls the list until [finder] is in view, then checks it's on screen.
Future<void> scrollTo(WidgetTester tester, Finder finder, String why) async {
  await tester.scrollUntilVisible(
    finder,
    40,
    scrollable: find.byType(Scrollable).last,
  );
  expectWithinScreen(tester, finder, reason: why);
}

const helperText = 'Tap a name to change it. Leave it blank to use Player N.';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640, 8 names of 12 characters: the header and DONE fit, '
      'every row is reachable and shows its whole name', (tester) async {
    await pumpNames(tester, nameFor: (seat) => eightPlayers[seat].name);

    expectOnScreen(tester, ['PLAYER NAMES', 'YOUR CREW.', helperText, 'DONE']);
    for (final player in eightPlayers) {
      final name = find.text(player.name);
      await scrollTo(tester, name, player.name);
      expectNotCut(tester, name, reason: player.name);
    }
  });

  testWidgets('360 × 640, all 8 the same name: every error line is on one '
      'line (D20) and reachable', (tester) async {
    await pumpNames(tester, nameFor: (_) => 'Long Name 01');

    expect(tester.takeException(), isNull);
    // Each seat lists the 7 others: "Same name as 02, 03, 04, 05, 06, 07, 08"
    // for seat 01, and so on. The ListView only builds rows in view, so the
    // texts are worked out here rather than collected from the screen.
    String othersThan(int seat) => [
      for (var other = 1; other <= 8; other++)
        if (other != seat) '0$other',
    ].join(', ');
    final errors = [
      for (var seat = 1; seat <= 8; seat++) 'Same name as ${othersThan(seat)}',
    ];
    for (final text in errors) {
      final finder = find.text(text);
      await scrollTo(tester, finder, text);
      expectOneLine(tester, finder, reason: text);
    }
    expectOnScreen(tester, ['DONE']);
  });

  testWidgets('360 × 640, the edit dialog with a 12-character name: title, '
      'field, counter and both buttons fit', (tester) async {
    await pumpNames(tester, nameFor: (seat) => eightPlayers[seat].name);
    await tester.tap(find.text('Long Name 01'));
    await tester.pumpAndSettle();

    expectOnScreen(tester, ['PLAYER 01', '12/12', 'CANCEL', 'SAVE']);
    expectWithinScreen(tester, find.byType(TextField));
    expectOneLine(tester, find.text('PLAYER 01'));
  });
}
