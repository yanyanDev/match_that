import 'package:flutter/widgets.dart';

import '../../engine/trick.dart';
import '../../ui/app_colors.dart';
import '../../ui/app_text_styles.dart';

/// A trick's difficulty as 1–3 filled bars with the level name in small mono
/// text beside them (D18). The bars carry the meaning, not a color, so it
/// works for colorblind players and never clashes with player colors.
class DifficultyMeter extends StatelessWidget {
  const DifficultyMeter({super.key, required this.difficulty});

  final Difficulty difficulty;

  static const barHeight = 12.0;
  static const _barWidth = 6.0;
  static const _barGap = 3.0;

  static final labelStyle = AppTextStyles.label.copyWith(
    fontSize: 10,
    letterSpacing: 1.5,
  );

  /// The level name, e.g. "BEGINNER".
  static String nameOf(Difficulty difficulty) => difficulty.name.toUpperCase();

  @override
  Widget build(BuildContext context) {
    // Beginner = 1 bar, intermediate = 2, advanced = 3 (enum order).
    final filled = difficulty.index + 1;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: _barGap),
          Container(
            width: _barWidth,
            height: barHeight,
            decoration: BoxDecoration(
              color: i < filled ? AppColors.ink : null,
              border: Border.all(color: AppColors.ink),
            ),
          ),
        ],
        const SizedBox(width: 8),
        Text(nameOf(difficulty), style: labelStyle),
      ],
    );
  }
}
