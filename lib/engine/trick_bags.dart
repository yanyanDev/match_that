/// Trick draw state (spec T8–T11). Pure Dart, immutable.
library;

import 'dart:math';

import 'draw_weights.dart';
import 'trick.dart';

/// The outcome of [TrickBags.draw]. `sealed` means these are the only two
/// subclasses, so a `switch` over a [DrawResult] must handle both.
sealed class DrawResult {
  const DrawResult();
}

/// A trick was drawn. [bags] is the new state to use from now on.
final class Drawn extends DrawResult {
  const Drawn(this.trick, this.bags);

  final Trick trick;
  final TrickBags bags;

  @override
  String toString() => 'Drawn($trick)';
}

/// No tier is available (T11): the game should end as if by End game.
final class NoDrawableTricks extends DrawResult {
  const NoDrawableTricks();

  @override
  String toString() => 'NoDrawableTricks()';
}

/// One shuffle bag per difficulty tier, plus the permanently discarded tricks.
///
/// A bag holds **copies**: each trick is in it 2 × its weight times, so a
/// trick with a higher weight is drawn more often (T8b).
///
/// Immutable (T9b): [draw] and [discard] return a new [TrickBags] and leave
/// this one untouched, so undo can simply keep the old object.
class TrickBags {
  const TrickBags._(
    this._library,
    this._tierOf,
    this._bags,
    this._discardedIds,
    this.lastDrawnId,
  );

  /// A fresh state for a game of [gameDifficulty], with every trick in its
  /// tier's bag. Tricks whose minGame is above [gameDifficulty] are left out,
  /// as if they weren't in the [library] (T8c).
  ///
  /// Throws [ArgumentError] if two tricks share an id.
  factory TrickBags(
    Iterable<Trick> library, {
    required Difficulty gameDifficulty,
  }) {
    final seenIds = <String>{};
    final tierOf = <String, Difficulty>{};
    final byTier = {for (final d in Difficulty.values) d: <Trick>[]};
    for (final trick in library) {
      if (!seenIds.add(trick.id)) {
        throw ArgumentError.value(trick.id, 'library', 'Duplicate trick id');
      }
      final minGame = trick.minGame;
      if (minGame != null && minGame.index > gameDifficulty.index) continue;
      tierOf[trick.id] = trick.difficulty;
      byTier[trick.difficulty]!.add(trick);
    }
    final frozen = Map<Difficulty, List<Trick>>.unmodifiable({
      for (final entry in byTier.entries)
        entry.key: List<Trick>.unmodifiable(entry.value),
    });
    return TrickBags._(
      frozen,
      Map.unmodifiable(tierOf),
      Map.unmodifiable({
        for (final entry in frozen.entries) entry.key: _copiesOf(entry.value),
      }),
      const {},
      null,
    );
  }

  /// Every trick this game can draw, by tier. Never changes during a game.
  final Map<Difficulty, List<Trick>> _library;

  /// Tier of every trick id in the library.
  final Map<String, Difficulty> _tierOf;

  /// Copies not yet drawn in the current cycle (never includes discards).
  final Map<Difficulty, List<Trick>> _bags;

  final Set<String> _discardedIds;

  /// Id of the trick drawn most recently, in any tier (used by T9c).
  final String? lastDrawnId;

  /// Ids removed for the rest of the game (T10). Read-only.
  Set<String> get discardedIds => _discardedIds;

  /// How many copies, of all tricks together, are still in [tier]'s bag.
  int remainingInBag(Difficulty tier) => _bags[tier]!.length;

  /// How many copies of [trick] are still in its tier's bag.
  int copiesInBag(Trick trick) =>
      _bags[trick.difficulty]!.where((copy) => copy.id == trick.id).length;

  /// How many tricks (not copies) in [tier] have not been discarded.
  int drawableCount(Difficulty tier) => _drawable(tier).length;

  /// A tier is available if its weight is above 0 and it has at least one
  /// undiscarded trick (T11).
  bool isAvailable(Difficulty tier, DrawWeights weights) =>
      weights.weightOf(tier) > 0 && drawableCount(tier) > 0;

  /// Rolls a tier, then draws a trick from that tier's bag (T8, T9).
  ///
  /// Never returns the trick drawn just before, unless it is the only
  /// drawable one (T9c).
  ///
  /// Uses [random] exactly twice: `nextInt(total weight of the tiers it can
  /// draw from)` for the tier, then `nextInt(candidate count)` for the trick.
  DrawResult draw(DrawWeights weights, Random random) {
    final available = [
      for (final tier in Difficulty.values)
        if (isAvailable(tier, weights)) tier,
    ];
    if (available.isEmpty) return const NoDrawableTricks();

    // T9c: skip a tier that could only repeat the last trick. If that's all
    // there is, the trick is the only drawable one and may repeat.
    final withoutRepeat = [
      for (final tier in available)
        if (_drawable(tier).any(_isNotLastDrawn)) tier,
    ];
    final mayRepeat = withoutRepeat.isEmpty;
    final tier = _rollTier(
      mayRepeat ? available : withoutRepeat,
      weights,
      random,
    );

    List<Trick> candidatesIn(List<Trick> bag) =>
        mayRepeat ? bag : bag.where(_isNotLastDrawn).toList();

    var bag = _bags[tier]!;
    var candidates = candidatesIn(bag);
    if (candidates.isEmpty) {
      // Lazy reshuffle: a new bag with every undiscarded trick in the tier.
      // The old one is empty, or has only copies of the last trick. Those
      // are dropped: kept, they would pile up in a small tier.
      bag = _copiesOf(_drawable(tier));
      candidates = candidatesIn(bag);
    }

    final picked = candidates[random.nextInt(candidates.length)];
    return Drawn(
      picked,
      _copyWith(
        bags: _replaceBag(tier, _withoutOneCopy(bag, picked)),
        lastDrawnId: picked.id,
      ),
    );
  }

  /// Removes [trick], with all its copies, for the rest of the game, even
  /// across reshuffles (T10).
  ///
  /// Discarding the same trick twice is harmless. Throws [ArgumentError] if
  /// [trick] isn't in the library.
  TrickBags discard(Trick trick) {
    final tier = _tierOf[trick.id];
    if (tier == null) {
      throw ArgumentError.value(trick.id, 'trick', 'Not in the library');
    }
    if (_discardedIds.contains(trick.id)) return this;

    return _copyWith(
      bags: _replaceBag(tier, _without(_bags[tier]!, trick.id)),
      discardedIds: Set.unmodifiable({..._discardedIds, trick.id}),
    );
  }

  /// Maps a roll in `[0, total)` onto the available tiers, in tier order.
  /// Rolling only over available tiers is what redistributes the weight of
  /// unavailable ones proportionally (T11).
  static Difficulty _rollTier(
    List<Difficulty> available,
    DrawWeights weights,
    Random random,
  ) {
    final total = available.fold(
      0,
      (sum, tier) => sum + weights.weightOf(tier),
    );
    var roll = random.nextInt(total);
    for (final tier in available) {
      final weight = weights.weightOf(tier);
      if (roll < weight) return tier;
      roll -= weight;
    }
    throw StateError('unreachable: roll $roll outside total $total');
  }

  bool _isNotLastDrawn(Trick trick) => trick.id != lastDrawnId;

  List<Trick> _drawable(Difficulty tier) => [
    for (final trick in _library[tier]!)
      if (!_discardedIds.contains(trick.id)) trick,
  ];

  /// A full bag for [tricks]: 2 × weight copies of each (T8b). Dealt in
  /// rounds (every trick once, then again those with copies left), so with a
  /// Random that always picks the first, tricks come out in library order.
  static List<Trick> _copiesOf(List<Trick> tricks) {
    int copies(Trick trick) => (2 * trick.weight).round();
    final rounds = tricks.fold(0, (most, trick) => max(most, copies(trick)));
    return List.unmodifiable([
      for (var round = 0; round < rounds; round++)
        for (final trick in tricks)
          if (copies(trick) > round) trick,
    ]);
  }

  /// [bag] after drawing [trick] from it. Copies are all alike, so it
  /// doesn't matter which one goes.
  static List<Trick> _withoutOneCopy(List<Trick> bag, Trick trick) =>
      List.unmodifiable([...bag]..remove(trick));

  static List<Trick> _without(List<Trick> bag, String id) => List.unmodifiable([
    for (final trick in bag)
      if (trick.id != id) trick,
  ]);

  Map<Difficulty, List<Trick>> _replaceBag(Difficulty tier, List<Trick> bag) =>
      Map.unmodifiable({..._bags, tier: bag});

  TrickBags _copyWith({
    Map<Difficulty, List<Trick>>? bags,
    Set<String>? discardedIds,
    String? lastDrawnId,
  }) => TrickBags._(
    _library,
    _tierOf,
    bags ?? _bags,
    discardedIds ?? _discardedIds,
    lastDrawnId ?? this.lastDrawnId,
  );

  @override
  String toString() =>
      'TrickBags(bags: ${{for (final tier in Difficulty.values) tier.name: remainingInBag(tier)}}, discarded: ${_discardedIds.length}, last: $lastDrawnId)';
}
