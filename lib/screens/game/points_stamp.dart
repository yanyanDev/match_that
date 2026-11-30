import 'package:flutter/widgets.dart';

import '../../ui/app_colors.dart';
import '../../ui/app_text_styles.dart';

/// The trick's points as a large Anton number in an outlined box, with
/// "PTS" underneath (D18). Hidden in sudden death, where no points are
/// scored (S5).
///
/// It sits at the right end of the timer row, so it must never be taller
/// than the timer number (D20 budgets that row by the timer's height). To
/// keep that true at every timer size, everything in the stamp (padding,
/// gap, "PTS") is a fixed share of [numberSize], and [numberSizeFor] ties
/// [numberSize] to the timer number.
class PointsStamp extends StatelessWidget {
  const PointsStamp({
    super.key,
    required this.points,
    required this.numberSize,
  });

  final int points;

  /// Font size of the points number.
  final double numberSize;

  static const label = 'PTS';

  /// The stamp's number size for a timer number of [timerSize]: 64 → 36.
  static double numberSizeFor(double timerSize) => timerSize * 9 / 16;

  static TextStyle numberStyle(double size) =>
      AppTextStyles.display.copyWith(fontSize: size);

  static TextStyle labelStyle(double numberSize) => AppTextStyles.label
      .copyWith(fontSize: numberSize / 4, letterSpacing: 1, height: 1);

  static EdgeInsets _padding(double numberSize) => EdgeInsets.symmetric(
    horizontal: numberSize / 6,
    vertical: numberSize / 12,
  );

  static double _gap(double numberSize) => numberSize / 18;

  static const _border = 1.0;

  /// How tall the stamp is at [numberSize]. [textHeight] measures one line
  /// of text the way the screen will draw it (text size setting included),
  /// so the trick card can budget for the stamp before building it.
  static double heightFor(
    int points,
    double numberSize, {
    required double Function(String text, TextStyle style) textHeight,
  }) =>
      textHeight('$points', numberStyle(numberSize)) +
      _gap(numberSize) +
      textHeight(label, labelStyle(numberSize)) +
      _padding(numberSize).vertical +
      2 * _border;

  @override
  Widget build(BuildContext context) {
    // Outlined only, no fill: the cream card shows through (no tint, D18).
    return Container(
      padding: _padding(numberSize),
      decoration: BoxDecoration(border: Border.all(color: AppColors.ink)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$points', style: numberStyle(numberSize)),
          SizedBox(height: _gap(numberSize)),
          Text(label, style: labelStyle(numberSize)),
        ],
      ),
    );
  }
}
