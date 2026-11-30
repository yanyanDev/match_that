// Pure Dart (no Flutter import): the trick card's shrink order (D20), kept
// apart from the widget so it can be unit-tested without laying out text.

/// The font sizes the trick card uses: the trick name and the timer number.
class TrickCardSizes {
  const TrickCardSizes({required this.name, required this.timer});

  final double name;
  final double timer;

  // Value equality, so tests can compare with `expect(a, b)`.
  @override
  bool operator ==(Object other) =>
      other is TrickCardSizes && other.name == name && other.timer == timer;

  @override
  int get hashCode => Object.hash(name, timer);

  @override
  String toString() => 'TrickCardSizes(name: $name, timer: $timer)';
}

/// The largest sizes for which the trick name and the timer fit in
/// [available] dp of height, shrinking in the order D20 sets: **the trick
/// name first**, down to [minName], **then the timer number**, down to
/// [minTimer]. If even the minimums don't fit, it returns them (the Game
/// screen fit test catches that case).
///
/// [nameHeight] and [timerHeight] say how tall each part is at a font size.
/// The widget measures real text; tests pass simple made-up functions.
///
/// The minimums are tuning values: at 360 × 640 dp with 8 players, the
/// longest trick name (37 characters) fits at 24 with the timer at full size.
TrickCardSizes fitTrickCard({
  required double available,
  required double Function(double fontSize) nameHeight,
  required double Function(double fontSize) timerHeight,
  double maxName = 44,
  double minName = 24,
  double maxTimer = 64,
  double minTimer = 40,
  double step = 2,
}) {
  bool fits(double name, double timer) =>
      nameHeight(name) + timerHeight(timer) <= available;

  for (var name = maxName; name >= minName; name -= step) {
    if (fits(name, maxTimer)) {
      return TrickCardSizes(name: name, timer: maxTimer);
    }
  }
  for (var timer = maxTimer - step; timer >= minTimer; timer -= step) {
    if (fits(minName, timer)) {
      return TrickCardSizes(name: minName, timer: timer);
    }
  }
  return TrickCardSizes(name: minName, timer: minTimer);
}
