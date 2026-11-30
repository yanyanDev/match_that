// Tracker #5 and #4 — the pause menu, its standings and the New game
// confirm fit at 360 × 640 dp with 8 players and 12-character names, with
// no scrolling (§7 D10, D17, D19, D20). Written test-first.
//
// The game is paused during a reveal or a countdown, so the screen behind
// the menu is that view; the Game screen's own fit is in
// game_screen_fit_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/game/standings_list.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

/// The menu's buttons when someone has scored (End game shows, U8).
const allButtons = ['RESUME', 'UNDO LAST CALL', 'END GAME', 'NEW GAME'];

/// Every player's name in the standings is on screen at once (D19). The Text
/// widget may cut the name with "…"; its box is still on screen.
void expectAllStandings(WidgetTester tester) {
  for (final player in eightPlayers) {
    expectWithinScreen(
      tester,
      find.descendant(
        of: find.byType(StandingsList),
        matching: find.text(player.name),
      ),
      reason: player.name,
    );
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640: the menu with the standings and all its buttons, '
      'then the confirm', (tester) async {
    final (_, clock) = await pumpGame(
      tester,
      config: timed(target: 10),
      players: eightPlayers,
    );
    await elapse(tester, clock, secs(3));
    await tapLabel(tester, 'MATCHED'); // a score, so End game shows (U8)
    await pressBack(tester); // pause in the reveal (D11)

    useSmallScreen(tester);
    await tester.pumpAndSettle();
    expectOnScreen(tester, ['PAUSED', 'STANDINGS', ...allButtons]);
    expectAllStandings(tester);

    await tapLabel(tester, 'NEW GAME');
    expectOnScreen(tester, [
      'Leave this game? Scores will be lost.',
      'STAY',
      'LEAVE',
    ]);
  });

  testWidgets('360 × 640, sudden death: 6 players OUT, the standings and all '
      'buttons fit', (tester) async {
    final (cubit, clock) = await pumpGame(
      tester,
      config: timed(target: 2),
      players: eightPlayers,
    );
    await elapse(tester, clock, secs(3));
    await tapLabel(tester, 'MATCHED'); // P1: 1–0
    await elapse(tester, clock, secs(1)); // reveal
    await tapLabel(tester, 'MATCHED'); // P2: 1–1, target → P1 v P2
    expect(cubit.state.inSuddenDeath, isTrue);
    await pressBack(tester); // pause in the sudden-death countdown

    useSmallScreen(tester);
    await tester.pumpAndSettle();
    expectOnScreen(tester, ['PAUSED', 'STANDINGS', ...allButtons]);
    expectAllStandings(tester);
    final outs = find.text('OUT');
    expect(outs, findsNWidgets(6)); // P3–P8 never tied
    for (var i = 0; i < 6; i++) {
      expectWithinScreen(tester, outs.at(i), reason: 'OUT #$i');
    }
  });
}
