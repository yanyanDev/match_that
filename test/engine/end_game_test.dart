// Tracker #6 — End game needs a score (§4b U7, U8; §3 S7), and the "anyone
// has scored" getter behind D17's confirm. Written test-first.
//
// ZeroRandom: seat 0 starts. With the default library3 a landing by p1 is
// worth 3 points; equalLibrary tricks are worth 1 point each.

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/game_state.dart';

import '../helpers/game_helpers.dart';

void main() {
  group('U8: at 0–0 there is no End game', () {
    test('paused at the start: nobody has scored, End game is ignored', () {
      final (game, start) = startGame(config: timed());
      final p = game.pause(start);

      expect(p.anyoneScored, isFalse);
      expect(p.canEndGame, isFalse);
      expect(game.endGame(p), same(p));
    });

    test('an ignored End game keeps the undo (U4)', () {
      final (game, start) = startGame();
      final p = game.pause(game.missed(start)); // there is a call to undo

      final after = game.endGame(p);
      expect(after, same(p));
      expect(after.canUndo, isTrue);
      expect(game.undo(after).missCount, 0);
    });

    test('undoing the only score takes End game away again', () {
      final (game, start) = startGame();
      final u = game.undo(game.pause(game.landed(start)));

      expect(u.paused, isTrue);
      expect(u.anyoneScored, isFalse);
      expect(u.canEndGame, isFalse);
      expect(game.endGame(u), same(u));
    });
  });

  group('U7, U8: once someone has scored', () {
    test('offered only while paused, and it ends the game', () {
      final (game, start) = startGame();
      final playing = game.landed(start); // p1 +3

      expect(playing.anyoneScored, isTrue);
      expect(playing.canEndGame, isFalse); // not paused

      final p = game.pause(playing);
      expect(p.canEndGame, isTrue);
      expect(game.endGame(p).endReason, GameEndReason.endedByPlayers);
    });

    test('not offered in gameOver', () {
      final (game, start) = startGame(config: instant(target: 1));
      final over = game.landed(start);

      expect(over.anyoneScored, isTrue);
      expect(over.canEndGame, isFalse);
    });
  });

  group('U8, S7: in sudden death', () {
    test('offered while paused', () {
      final (game, sd) = tiedGame();
      final p = game.pause(sd);

      expect(p.canEndGame, isTrue);
    });

    // Real play can't reach sudden death at 0–0; this pins down that the
    // rule there doesn't depend on the scores at all.
    test('offered whatever the scores are', () {
      final (game, sd) = tiedGame();
      final p = game.pause(sd).copyWith(scores: {'p1': 0, 'p2': 0});

      expect(p.anyoneScored, isFalse);
      expect(p.canEndGame, isTrue);
      expect(game.endGame(p).phase, GamePhase.gameOver);
    });
  });
}
