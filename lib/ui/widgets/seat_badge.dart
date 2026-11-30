import 'package:flutter/widgets.dart';
import 'package:match_that/engine/players.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/app_text_styles.dart';

/// The seat digit on a score card (D3): "1", not "01".
///
/// Inactive: the player's color with a 1 px ink border (D1). Active: ink
/// with a cream digit, so it stands out on the active card's color fill.
/// Kept in its own widget so the palette pass (tracker #8) can restyle it
/// in one place.
class SeatBadge extends StatelessWidget {
  const SeatBadge({
    super.key,
    required this.seat,
    required this.color,
    required this.active,
  });

  /// 0-based, like `Player.seat`; shown as `seat + 1`.
  final int seat;
  final PlayerColor color;
  final bool active;

  static const size = 16.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? AppColors.ink : color.color,
        border: Border.all(color: AppColors.ink),
      ),
      child: Text(
        '${seat + 1}',
        style: AppTextStyles.label.copyWith(
          fontSize: 10,
          height: 1,
          letterSpacing: 0,
          color: active ? AppColors.cream : AppColors.ink,
        ),
      ),
    );
  }
}
