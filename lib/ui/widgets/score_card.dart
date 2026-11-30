import 'package:flutter/widgets.dart';
import 'package:match_that/engine/players.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/app_text_styles.dart';
import 'package:match_that/ui/widgets/seat_badge.dart';

/// One player's name and score on the Game screen (Figma Game).
///
/// The active player's card fills with their color (D2); the others are
/// cream. Every card keeps a 1 px ink border, because the player colors are
/// all close to the cream background (D1).
///
/// Each card starts with a [SeatBadge] (D3). It has no width of its own: it
/// fills the cell [ScoreGrid] gives it, and a name too long for that cell
/// ends in "…" (D3).
///
/// It takes plain values rather than a `Player`, so it's easy to build in
/// tests.
class ScoreCard extends StatelessWidget {
  const ScoreCard({
    super.key,
    required this.seat,
    required this.name,
    required this.score,
    required this.color,
    required this.active,
  });

  /// 0-based, like `Player.seat`.
  final int seat;
  final String name;
  final int score;
  final PlayerColor color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    // Container with a `decoration` draws a DecoratedBox: fill + border.
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: active ? color.color : AppColors.cream,
        border: Border.all(color: AppColors.ink),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SeatBadge(seat: seat, color: color, active: active),
              const SizedBox(width: 4),
              // Expanded: the name gets the width left after the badge, and
              // the ellipsis kicks in at that width.
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 12,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    // Inter is a *variable* font: one file, any weight. The
                    // `wght` axis is what actually makes it bold.
                    fontVariations: const [FontVariation.weight(700)],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              // Flexible + FittedBox: a big score shrinks to fit the card
              // instead of overflowing it.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('$score', style: AppTextStyles.title),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'PTS',
                style: AppTextStyles.label.copyWith(
                  fontSize: 9,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
