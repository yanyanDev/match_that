// D20 audit — the trick reveal fits at 360 × 640 dp with 8 players and
// 12-character names (§4, §7 screen 6, D20). Written test-first.
//
// The reveal doesn't scroll. Its first half shows how the last trick ended
// (G8), its second half NEW TRICK and whose turn it is. The worst case is a
// sudden-death round with six players out: seven out would leave one
// player, and S4 goes straight to Results with no reveal.

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/ui/widgets/secondary_button.dart';

import '../../helpers/fake_clock.dart';
import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

/// The second half of the 1 s reveal: NEW TRICK and [name]'s turn fit, and
/// the turn label is on one line (D20).
Future<void> expectNewTrickFits(
  WidgetTester tester,
  FakeClock clock,
  String name,
) async {
  await elapse(tester, clock, const Duration(milliseconds: 600));
  final turn = "${name.toUpperCase()}'S TURN";
  expectOnScreen(tester, ['NEW TRICK', turn]);
  expectOneLine(tester, find.text(turn), reason: turn);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640, after a landing: "+13 LONG NAME 01", then NEW '
      "TRICK and LONG NAME 02'S TURN fit", (tester) async {
    final (_, clock) = await pumpGame(
      tester,
      config: timed(target: 10),
      players: eightPlayers,
      library: longLibrary(6),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3));
    await tapLabel(tester, 'MATCHED'); // P1 lands a 13-point trick

    expectOnScreen(tester, ['+$mostPoints LONG NAME 01']);
    await expectNewTrickFits(tester, clock, 'Long Name 02');
  });

  testWidgets('360 × 640, sudden death with six players out: the six names, '
      'then NEW TRICK and the next turn fit', (tester) async {
    final (cubit, clock) = await pumpGame(
      tester,
      config: timed(target: 8),
      players: eightPlayers,
      library: longLibrary(12),
    );
    useSmallScreen(tester);
    await elapse(tester, clock, secs(3));
    for (var i = 0; i < 8; i++) {
      await tapLabel(tester, 'MATCHED'); // everyone lands once: 8-way tie
      await elapse(tester, clock, secs(i < 7 ? 1 : 3)); // reveal / countdown
    }
    expect(cubit.state.inSuddenDeath, isTrue);

    await tapLabel(tester, 'MATCHED'); // P1 stays in
    await tapLabel(tester, 'MATCHED'); // P2 stays in
    for (var i = 0; i < 6; i++) {
      // The button, not the "MISSED" mark in the remaining-players list.
      await tester.tap(find.widgetWithText(SecondaryButton, 'MISSED'));
      await tester.pumpAndSettle(); // P3–P8 are out
    }

    const out =
        'LONG NAME 03, LONG NAME 04, LONG NAME 05, LONG NAME 06, '
        'LONG NAME 07 & LONG NAME 08 ARE OUT';
    expectOnScreen(tester, [out]);
    // The next round starts with the next player after P1 (S6).
    await expectNewTrickFits(tester, clock, 'Long Name 02');
  });
}
