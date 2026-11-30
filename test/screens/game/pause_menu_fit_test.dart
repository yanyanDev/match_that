// Tracker #5 — the pause menu and the New game confirm fit at 360 × 640 dp
// with 8 players and 12-character names (§7 D10, D17, D20). Written
// test-first.
//
// The game is paused during a reveal, so the screen behind the menu is the
// reveal: the Game screen's own fit at this size is a later PR (D3, D18).

import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640: the menu with all its buttons, then the confirm', (
    tester,
  ) async {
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
    expectOnScreen(tester, [
      'PAUSED',
      'RESUME',
      'UNDO LAST CALL',
      'END GAME',
      'NEW GAME',
    ]);

    await tapLabel(tester, 'NEW GAME');
    expectOnScreen(tester, [
      'Leave this game? Scores will be lost.',
      'STAY',
      'LEAVE',
    ]);
  });
}
