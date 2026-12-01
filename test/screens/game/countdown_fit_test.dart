// D20 audit — the 3-2-1 countdown fits at 360 × 640 dp with 8 players and
// 12-character names (§4, §7 screen 4, D20). Written test-first.
//
// The countdown doesn't scroll: everything must be on screen at once. The
// current player's full name shows (D3), and labels stay on one line (D20).
// The tallest case is the sudden-death countdown, which adds the banner.

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/ui/widgets/player_name_tag.dart';

import '../../helpers/fit_helpers.dart';
import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

/// The countdown's parts are on screen with no overflow, [name] shows in
/// full, and the labels are on one line.
void expectCountdownFits(
  WidgetTester tester, {
  required String name,
  required String note,
  List<String> also = const [],
}) {
  expectOnScreen(tester, ['GET READY', 'CURRENT TURN', '3', note, ...also]);
  final tag = find.descendant(
    of: find.byType(PlayerNameTag),
    matching: find.text(name),
  );
  expectWithinScreen(tester, tag, reason: name);
  expectNotCut(tester, tag, reason: name);
  for (final label in ['GET READY', 'CURRENT TURN', ...also]) {
    expectOneLine(tester, find.text(label), reason: label);
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('360 × 640, game start: the full name, the digit and the note '
      'fit', (tester) async {
    await pumpGame(
      tester,
      config: timed(target: 10),
      players: eightPlayers,
      library: longLibrary(6),
    );
    useSmallScreen(tester);
    await tester.pumpAndSettle();

    expectCountdownFits(
      tester,
      name: 'Long Name 01', // ZeroRandom: P1 starts
      note: 'The trick appears after 1.\nYour shared clock starts then.',
    );
  });

  testWidgets('360 × 640, sudden death: the banner, the full name, the digit '
      'and the note fit', (tester) async {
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
      if (i < 7) await elapse(tester, clock, secs(1)); // reveal
    }
    expect(cubit.state.inSuddenDeath, isTrue); // its countdown is showing

    expectCountdownFits(
      tester,
      name: 'Long Name 01', // first tied player after P8 (S6)
      note: 'The trick appears after 1.\nNo timer in sudden death.',
      also: ['SUDDEN DEATH'],
    );
  });
}
