// Spec §10 step 2 — Trick bags (T8–T11). Written test-first.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/draw_weights.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/engine/trick_bags.dart';
import 'package:match_that/engine/trick_parser.dart';

import '../helpers/fake_random.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Trick trick(
  String id,
  Difficulty tier, {
  double weight = 1,
  Difficulty? minGame,
}) => Trick(
  id: id,
  name: id,
  trick: id,
  stance: Stance.regular,
  modifier: null,
  points: 1,
  difficulty: tier,
  weight: weight,
  minGame: minGame,
);

/// Fresh bags for an Advanced game, which leaves no trick out (T8c), unless
/// [gameDifficulty] says otherwise.
TrickBags bagsOf(
  Iterable<Trick> library, {
  Difficulty gameDifficulty = Difficulty.advanced,
}) => TrickBags(library, gameDifficulty: gameDifficulty);

/// [n] tricks in one tier, ids `<prefix>0`, `<prefix>1`, …
List<Trick> tier(
  String prefix,
  int n,
  Difficulty difficulty, {
  double weight = 1,
}) => [
  for (var i = 0; i < n; i++) trick('$prefix$i', difficulty, weight: weight),
];

final onlyBeginner = DrawWeights(beginner: 1, intermediate: 0, advanced: 0);

// FakeRandom (test/helpers/fake_random.dart): the bags call
// `nextInt(totalAvailableWeight)` for the tier roll, then
// `nextInt(candidateCount)` for the trick.

/// Draws once and fails the test unless a trick came back.
Drawn drawOk(TrickBags bags, DrawWeights weights, Random random) {
  final result = bags.draw(weights, random);
  if (result is! Drawn) fail('expected a trick, got $result');
  return result;
}

/// Draws [n] times, threading the new state through. Returns the tricks drawn
/// and the final state.
(List<Trick>, TrickBags) drawMany(
  TrickBags bags,
  DrawWeights weights,
  Random random,
  int n,
) {
  final drawn = <Trick>[];
  var state = bags;
  for (var i = 0; i < n; i++) {
    final result = drawOk(state, weights, random);
    drawn.add(result.trick);
    state = result.bags;
  }
  return (drawn, state);
}

/// No trick in [drawn] is the same as the one before it (T9c).
void expectNoRepeats(List<Trick> drawn, {String? reason}) {
  for (var i = 1; i < drawn.length; i++) {
    if (drawn[i].id == drawn[i - 1].id) {
      fail('${drawn[i].id} twice in a row at draw $i ${reason ?? ''}');
    }
  }
}

List<String> ids(Iterable<Trick> tricks) => [for (final t in tricks) t.id];

void main() {
  final beginners = tier('b', 20, Difficulty.beginner);
  final intermediates = tier('i', 20, Difficulty.intermediate);
  final advanceds = tier('a', 20, Difficulty.advanced);
  final fullLibrary = [...beginners, ...intermediates, ...advanceds];

  group('construction', () {
    test('duplicate ids throw ArgumentError', () {
      expect(
        () => bagsOf([
          trick('x', Difficulty.beginner),
          trick('x', Difficulty.advanced),
        ]),
        throwsArgumentError,
      );
    });

    test('a fresh state has every trick in its bag and nothing discarded', () {
      final bags = bagsOf(fullLibrary);
      for (final d in Difficulty.values) {
        expect(bags.remainingInBag(d), 40); // 2 cards per normal trick
        expect(bags.drawableCount(d), 20);
      }
      expect(bags.discardedIds, isEmpty);
      expect(bags.lastDrawnId, isNull);
    });
  });

  group('T8: weighted tier roll', () {
    final library = [
      trick('b0', Difficulty.beginner),
      trick('i0', Difficulty.intermediate),
      trick('a0', Difficulty.advanced),
    ];
    final weights = DrawWeights(beginner: 80, intermediate: 20, advanced: 0);

    test('roll 79 of 100 picks beginner', () {
      final result = drawOk(bagsOf(library), weights, FakeRandom([79, 0]));
      expect(result.trick.difficulty, Difficulty.beginner);
    });

    test('roll 80 of 100 picks intermediate', () {
      final result = drawOk(bagsOf(library), weights, FakeRandom([80, 0]));
      expect(result.trick.difficulty, Difficulty.intermediate);
    });

    test('80/20/0 over 10,000 draws is about 80% beginner, never advanced', () {
      final (drawn, _) = drawMany(
        bagsOf(fullLibrary),
        weights,
        Random(42),
        10000,
      );
      final beginnerShare =
          drawn.where((t) => t.difficulty == Difficulty.beginner).length /
          drawn.length;
      expect(beginnerShare, inInclusiveRange(0.77, 0.83));
      expect(drawn.where((t) => t.difficulty == Difficulty.advanced), isEmpty);
    });
  });

  group('T9: one shuffle bag per tier', () {
    final ten = tier('b', 10, Difficulty.beginner);

    test('seeds 0–199: between two reshuffles, each trick is drawn as often '
        'as it has copies', () {
      final mixed = [
        ...tier('c', 2, Difficulty.beginner, weight: 2),
        ...tier('n', 3, Difficulty.beginner),
        ...tier('r', 4, Difficulty.beginner, weight: 0.5),
      ];
      for (var seed = 0; seed < 200; seed++) {
        final random = Random(seed);
        final fresh = bagsOf(mixed);
        var bags = fresh;
        var counts = <String, int>{};
        for (var i = 0; i < 100; i++) {
          final drawn = drawOk(bags, onlyBeginner, random);
          final reshuffled =
              drawn.bags.remainingInBag(Difficulty.beginner) !=
              bags.remainingInBag(Difficulty.beginner) - 1;
          if (reshuffled) {
            // Only the last trick's copies may be left over (T9c).
            for (final t in mixed.where((t) => t.id != bags.lastDrawnId)) {
              expect(
                counts[t.id],
                fresh.copiesInBag(t),
                reason: 'seed $seed, draw $i, ${t.id}',
              );
            }
            counts = {};
          }
          counts.update(drawn.trick.id, (n) => n + 1, ifAbsent: () => 1);
          bags = drawn.bags;
        }
      }
    });

    test('same seed gives the same order', () {
      final (a, _) = drawMany(bagsOf(ten), onlyBeginner, Random(5), 10);
      final (b, _) = drawMany(bagsOf(ten), onlyBeginner, Random(5), 10);
      expect(ids(a), ids(b));
    });

    test('different seeds give different orders (it really shuffles)', () {
      final (a, _) = drawMany(bagsOf(ten), onlyBeginner, Random(1), 10);
      final (b, _) = drawMany(bagsOf(ten), onlyBeginner, Random(2), 10);
      expect(ids(a), isNot(ids(b)));
    });
  });

  group('T9c: never the same trick twice in a row', () {
    final real = parseTricks(File('assets/tricks.json').readAsStringSync())
        .tricks;

    for (final difficulty in Difficulty.values) {
      test('real library, ${difficulty.name} game: 10,000 draws', () {
        final (drawn, _) = drawMany(
          bagsOf(real, gameDifficulty: difficulty),
          DrawWeights.defaultsFor(difficulty),
          Random(30 + difficulty.index),
          10000,
        );
        expectNoRepeats(drawn);
      });
    }

    test('tier of 3, seeds 0–199', () {
      final three = tier('b', 3, Difficulty.beginner);
      for (var seed = 0; seed < 200; seed++) {
        final (drawn, _) = drawMany(
          bagsOf(three),
          onlyBeginner,
          Random(seed),
          30,
        );
        expectNoRepeats(drawn, reason: 'seed $seed');
      }
    });

    test('tier of 2 strictly alternates', () {
      final (drawn, _) = drawMany(
        bagsOf(tier('b', 2, Difficulty.beginner)),
        onlyBeginner,
        Random(3),
        20,
      );
      expectNoRepeats(drawn);
    });

    group('a tier with one trick left, other tiers available', () {
      final weights = DrawWeights(beginner: 99, intermediate: 1, advanced: 0);
      final library = [
        trick('b0', Difficulty.beginner),
        ...tier('i', 3, Difficulty.intermediate),
      ];

      test('the tier is skipped right after that trick', () {
        final (drawn, _) = drawMany(bagsOf(library), weights, Random(31), 1000);
        expectNoRepeats(drawn);
        // Every other draw is b0, about as often as 99 : 1 allows.
        expect(ids(drawn).where((id) => id == 'b0').length, greaterThan(400));
      });

      test('its weight is out of that roll only', () {
        final first = drawOk(bagsOf(library), weights, FakeRandom([0, 0]));
        expect(first.trick.id, 'b0');
        // Rolled over intermediate's 1 alone, so 1 is out of range.
        expect(
          () => first.bags.draw(weights, FakeRandom([1, 0])),
          throwsStateError,
        );
        final second = drawOk(first.bags, weights, FakeRandom([0, 0]));
        expect(second.trick.id, 'i0');
        // Back to a roll over 100: 98 is beginner again.
        final third = drawOk(second.bags, weights, FakeRandom([98, 0]));
        expect(third.trick.id, 'b0');
      });
    });

    test('exception: the only drawable trick may repeat', () {
      final two = tier('b', 2, Difficulty.beginner);
      final bags = bagsOf([
        ...two,
        trick('a0', Difficulty.advanced), // weight 0: not drawable
      ]).discard(two[1]);
      final (drawn, _) = drawMany(bags, onlyBeginner, Random(0), 5);
      expect(ids(drawn), ['b0', 'b0', 'b0', 'b0', 'b0']);
    });

    test('after the last trick is discarded, the one left can be drawn', () {
      final two = tier('b', 2, Difficulty.beginner);
      final first = drawOk(bagsOf(two), onlyBeginner, ZeroRandom());
      expect(first.trick.id, 'b0');
      final bags = first.bags.discard(first.trick);
      expect(drawOk(bags, onlyBeginner, ZeroRandom()).trick.id, 'b1');
    });
  });

  group('T9b: immutable state', () {
    test('draw leaves the original unchanged (undo scenario)', () {
      final bags = bagsOf(beginners);
      final first = drawOk(bags, onlyBeginner, Random(7));
      final again = drawOk(bags, onlyBeginner, Random(7));

      expect(again.trick.id, first.trick.id);
      expect(bags.remainingInBag(Difficulty.beginner), 40);
      expect(bags.copiesInBag(first.trick), 2);
      expect(bags.lastDrawnId, isNull);
      expect(first.bags.remainingInBag(Difficulty.beginner), 39);
      expect(first.bags.copiesInBag(first.trick), 1);
      expect(first.bags.lastDrawnId, first.trick.id);
    });

    test('discard leaves the original unchanged', () {
      final bags = bagsOf(beginners);
      final after = bags.discard(beginners[0]);

      expect(bags.discardedIds, isEmpty);
      expect(bags.drawableCount(Difficulty.beginner), 20);
      expect(bags.copiesInBag(beginners[0]), 2);
      expect(after.discardedIds, {'b0'});
    });

    test('discardedIds cannot be mutated from outside', () {
      final bags = bagsOf(beginners).discard(beginners[0]);
      expect(() => bags.discardedIds.add('b1'), throwsUnsupportedError);
    });
  });

  group('T10: discards are permanent', () {
    final four = tier('b', 4, Difficulty.beginner);

    test('a discarded trick never comes back across reshuffles', () {
      final first = drawOk(bagsOf(four), onlyBeginner, Random(9));
      final bags = first.bags.discard(first.trick);
      final (drawn, _) = drawMany(bags, onlyBeginner, Random(9), 50);
      expect(ids(drawn), isNot(contains(first.trick.id)));
    });

    test('discarding a trick still in the bag removes it from the bag too', () {
      final bags = bagsOf(four).discard(four[2]);
      expect(bags.remainingInBag(Difficulty.beginner), 6);
      expect(bags.drawableCount(Difficulty.beginner), 3);
      final (drawn, _) = drawMany(bags, onlyBeginner, Random(4), 30);
      expect(ids(drawn).toSet(), {'b0', 'b1', 'b3'});
    });

    test('a discard removes every copy, drawn or not, for good', () {
      final classic = trick('c', Difficulty.beginner, weight: 2);
      final first = drawOk(
        bagsOf([classic, ...four]),
        onlyBeginner,
        ZeroRandom(),
      );
      expect(first.trick.id, 'c');
      expect(first.bags.copiesInBag(classic), 3);

      var bags = first.bags.discard(classic);
      expect(bags.copiesInBag(classic), 0);
      expect(bags.remainingInBag(Difficulty.beginner), 8); // 4 × 2
      final random = Random(22);
      for (var i = 0; i < 100; i++) {
        final drawn = drawOk(bags, onlyBeginner, random);
        expect(drawn.trick.id, isNot('c'));
        expect(drawn.bags.copiesInBag(classic), 0, reason: 'draw $i');
        bags = drawn.bags;
      }
    });

    test('discard is idempotent', () {
      final once = bagsOf(four).discard(four[0]);
      final twice = once.discard(four[0]);
      expect(twice.discardedIds, {'b0'});
      expect(twice.drawableCount(Difficulty.beginner), 3);
      expect(twice.remainingInBag(Difficulty.beginner), 6);
    });

    test('discarding a trick not in the library throws ArgumentError', () {
      expect(
        () => bagsOf(four).discard(trick('nope', Difficulty.beginner)),
        throwsArgumentError,
      );
    });
  });

  group('T11: availability and redistribution', () {
    test('a landed (not discarded) trick returns after the bag cycles', () {
      final three = tier('b', 3, Difficulty.beginner);
      final (drawn, _) = drawMany(
        bagsOf(three),
        onlyBeginner,
        Random(11),
        12, // the whole bag (3 × 2) twice
      );
      expect(ids(drawn.sublist(6)), contains(drawn.first.id));
    });

    test('a weight-0 tier is never drawn even though it has tricks', () {
      final weights = DrawWeights(beginner: 1, intermediate: 1, advanced: 0);
      final bags = bagsOf(fullLibrary);
      expect(bags.isAvailable(Difficulty.advanced, weights), isFalse);
      final (drawn, _) = drawMany(bags, weights, Random(12), 500);
      expect(drawn.where((t) => t.difficulty == Difficulty.advanced), isEmpty);
    });

    test(
      'an all-discarded tier is unavailable; its weight moves elsewhere',
      () {
        final weights = DrawWeights(
          beginner: 80,
          intermediate: 20,
          advanced: 0,
        );
        var bags = bagsOf(fullLibrary);
        for (final t in beginners) {
          bags = bags.discard(t);
        }
        expect(bags.isAvailable(Difficulty.beginner, weights), isFalse);
        final (drawn, _) = drawMany(bags, weights, Random(13), 200);
        expect(
          drawn.every((t) => t.difficulty == Difficulty.intermediate),
          isTrue,
        );
      },
    );

    test('the weight moves whatever the tricks in the tier weigh', () {
      final classics = tier('c', 2, Difficulty.beginner, weight: 2);
      final library = [
        ...classics,
        ...tier('i', 2, Difficulty.intermediate, weight: 0.5),
        ...tier('a', 2, Difficulty.advanced),
      ];
      final weights = DrawWeights(beginner: 10, intermediate: 30, advanced: 60);
      final bags = bagsOf(library).discard(classics[0]).discard(classics[1]);
      expect(bags.isAvailable(Difficulty.beginner, weights), isFalse);
      // Still 30 : 60, not by number of copies.
      expect(drawOk(bags, weights, FakeRandom([29, 0])).trick.id, 'i0');
      expect(drawOk(bags, weights, FakeRandom([30, 0])).trick.id, 'a0');
    });

    group('redistribution is proportional (10/30/60, beginner gone)', () {
      final weights = DrawWeights(beginner: 10, intermediate: 30, advanced: 60);
      final library = [
        trick('b0', Difficulty.beginner),
        trick('i0', Difficulty.intermediate),
        trick('a0', Difficulty.advanced),
      ];
      final bags = bagsOf(library).discard(library[0]);

      // Total available weight is 90; FakeRandom throws if nextInt(max) is
      // called with a max that the scripted value doesn't fit.
      test('roll 29 of 90 picks intermediate', () {
        expect(drawOk(bags, weights, FakeRandom([29, 0])).trick.id, 'i0');
      });

      test('roll 30 of 90 picks advanced', () {
        expect(drawOk(bags, weights, FakeRandom([30, 0])).trick.id, 'a0');
      });

      test('the roll is over 90, not 100', () {
        expect(() => bags.draw(weights, FakeRandom([90, 0])), throwsStateError);
      });
    });

    test('a tier with no tricks in the library is unavailable', () {
      final weights = DrawWeights.defaultsFor(Difficulty.intermediate);
      final bags = bagsOf(intermediates);
      expect(bags.isAvailable(Difficulty.beginner, weights), isFalse);
      expect(bags.isAvailable(Difficulty.advanced, weights), isFalse);
      expect(bags.isAvailable(Difficulty.intermediate, weights), isTrue);
      final (drawn, _) = drawMany(bags, weights, Random(14), 100);
      expect(
        drawn.every((t) => t.difficulty == Difficulty.intermediate),
        isTrue,
      );
    });

    test('an empty bag with undiscarded tricks is still available', () {
      final two = tier('b', 2, Difficulty.beginner);
      final (_, emptied) = drawMany(
        bagsOf(two),
        onlyBeginner,
        Random(15),
        4, // 2 × 2
      );
      expect(emptied.remainingInBag(Difficulty.beginner), 0);
      expect(emptied.isAvailable(Difficulty.beginner, onlyBeginner), isTrue);
      expect(emptied.draw(onlyBeginner, Random(15)), isA<Drawn>());
    });

    test('all tricks discarded → NoDrawableTricks', () {
      final two = tier('b', 2, Difficulty.beginner);
      final bags = bagsOf(two).discard(two[0]).discard(two[1]);
      expect(bags.draw(onlyBeginner, Random(16)), isA<NoDrawableTricks>());
    });

    test('only weight-0 tiers have tricks left → NoDrawableTricks', () {
      var bags = bagsOf(fullLibrary);
      for (final t in beginners) {
        bags = bags.discard(t);
      }
      expect(bags.draw(onlyBeginner, Random(17)), isA<NoDrawableTricks>());
    });

    test('an empty library → NoDrawableTricks', () {
      expect(
        bagsOf(const []).draw(onlyBeginner, Random(18)),
        isA<NoDrawableTricks>(),
      );
    });
  });

  group('T8b: copies', () {
    final classic = trick('c', Difficulty.beginner, weight: 2);
    final normal = trick('n', Difficulty.beginner);
    final revert = trick('r', Difficulty.beginner, weight: 0.5);
    final mixed = [classic, normal, revert];

    /// Copies of the classic, the normal trick and the revert in the bag.
    List<int> copies(TrickBags bags) => [
      for (final t in mixed) bags.copiesInBag(t),
    ];

    test('a fresh bag: revert direction 1, normal 2, classic 4', () {
      final bags = bagsOf(mixed);
      expect(copies(bags), [4, 2, 1]);
      expect(bags.remainingInBag(Difficulty.beginner), 7);
      expect(bags.drawableCount(Difficulty.beginner), 3); // tricks, not cards
    });

    test('drawing takes one copy; the next draw skips the others and leaves '
        'them in the bag (T9c)', () {
      final first = drawOk(bagsOf(mixed), onlyBeginner, ZeroRandom());
      expect(first.trick.id, 'c');
      expect(copies(first.bags), [3, 2, 1]);

      // 6 cards, but only the 3 that aren't "c" are candidates.
      expect(
        () => first.bags.draw(onlyBeginner, FakeRandom([0, 3])),
        throwsStateError,
      );
      final second = drawOk(first.bags, onlyBeginner, ZeroRandom());
      expect(second.trick.id, 'n');
      expect(copies(second.bags), [3, 1, 1]);
    });

    test('only copies of the last trick left: an early reshuffle (T9c)', () {
      final (drawn, bags) = drawMany(
        bagsOf(mixed),
        onlyBeginner,
        ZeroRandom(),
        6,
      );
      expect(ids(drawn), ['c', 'n', 'r', 'c', 'n', 'c']);
      expect(copies(bags), [1, 0, 0]);

      // A fresh bag: the leftover "c" isn't added on top of the new 4.
      final next = drawOk(bags, onlyBeginner, ZeroRandom());
      expect(next.trick.id, 'n');
      expect(copies(next.bags), [4, 1, 1]);
    });

    test('an empty bag is refilled with every copy', () {
      final two = tier('b', 2, Difficulty.beginner);
      final (_, emptied) = drawMany(bagsOf(two), onlyBeginner, ZeroRandom(), 4);
      expect(emptied.remainingInBag(Difficulty.beginner), 0);
      final next = drawOk(emptied, onlyBeginner, ZeroRandom());
      expect(next.bags.remainingInBag(Difficulty.beginner), 3);
    });

    test('70,000 draws: a classic comes up 2 ×, a revert direction ½ × as '
        'often as a normal trick', () {
      final library = [
        ...tier('c', 10, Difficulty.beginner, weight: 2),
        ...tier('n', 10, Difficulty.beginner),
        ...tier('r', 10, Difficulty.beginner, weight: 0.5),
      ];
      final (drawn, _) = drawMany(
        bagsOf(library),
        onlyBeginner,
        Random(23),
        70000,
      );
      int times(double weight) => drawn.where((t) => t.weight == weight).length;
      expect(times(2) / times(1), closeTo(2, 0.05));
      expect(times(0.5) / times(1), closeTo(0.5, 0.02));
    });
  });

  group('T8c: minGame', () {
    for (final (minGame, outOf) in [
      (Difficulty.beginner, <Difficulty>[]),
      (Difficulty.intermediate, [Difficulty.beginner]),
      (Difficulty.advanced, [Difficulty.beginner, Difficulty.intermediate]),
    ]) {
      for (final game in Difficulty.values) {
        final out = outOf.contains(game);
        test('minGame ${minGame.name}: ${out ? 'left out of' : 'drawn in'} '
            'a ${game.name} game', () {
          final bags = bagsOf([
            trick('limited', Difficulty.beginner, minGame: minGame),
            trick('b0', Difficulty.beginner),
          ], gameDifficulty: game);
          expect(bags.drawableCount(Difficulty.beginner), out ? 1 : 2);
          final (drawn, _) = drawMany(bags, onlyBeginner, Random(20), 50);
          expect(ids(drawn).contains('limited'), !out);
        });
      }
    }

    test('a tier with only left-out tricks is unavailable; its weight '
        'moves (T11)', () {
      final weights = DrawWeights(beginner: 1, intermediate: 1, advanced: 0);
      final bags = bagsOf([
        trick('b0', Difficulty.beginner),
        trick('b1', Difficulty.beginner),
        trick('i0', Difficulty.intermediate, minGame: Difficulty.advanced),
      ], gameDifficulty: Difficulty.beginner);
      expect(bags.isAvailable(Difficulty.intermediate, weights), isFalse);
      final (drawn, _) = drawMany(bags, weights, Random(21), 50);
      expect(ids(drawn), isNot(contains('i0')));
    });

    test('duplicate ids throw even when both are left out', () {
      final limited = trick(
        'x',
        Difficulty.beginner,
        minGame: Difficulty.advanced,
      );
      expect(
        () => bagsOf([limited, limited], gameDifficulty: Difficulty.beginner),
        throwsArgumentError,
      );
    });
  });

  group('smoke: real assets/tricks.json', () {
    final library = parseTricks(File('assets/tricks.json').readAsStringSync())
        .tricks;

    for (final difficulty in Difficulty.values) {
      test('1,000 draws with ${difficulty.name} defaults never run dry', () {
        final weights = DrawWeights.defaultsFor(difficulty);
        final (drawn, _) = drawMany(
          bagsOf(library, gameDifficulty: difficulty),
          weights,
          Random(difficulty.index),
          1000,
        );
        expect(drawn, hasLength(1000));
      });
    }
  });
}
