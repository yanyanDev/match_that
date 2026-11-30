import 'package:flutter/widgets.dart';

import '../../engine/players.dart';
import '../../ui/app_colors.dart';
import '../../ui/app_text_styles.dart';
import '../../ui/widgets/seat_badge.dart';
import '../../ui/widgets/seat_grid.dart';

/// Every player's name and current score in the pause menu (D19): a compact
/// two-column list in seat order, across then down, so 8 players fit in 4
/// rows without scrolling.
///
/// The current player's row fills with their color (D2) and its seat badge
/// is active, so the mark never depends on color alone. In sudden death,
/// the seats in [outSeats] show OUT beside their score.
class StandingsList extends StatelessWidget {
  const StandingsList({
    super.key,
    required this.players,
    required this.scores,
    required this.currentSeat,
    this.outSeats = const {},
  });

  /// In seat order, as `GameState.players` is.
  final List<Player> players;
  final Map<String, int> scores;
  final int currentSeat;
  final Set<int> outSeats;

  @override
  Widget build(BuildContext context) {
    return SeatGrid(
      columns: 2,
      spacing: 6,
      children: [
        for (final player in players)
          StandingRow(
            seat: player.seat,
            name: player.name,
            score: scores[player.id] ?? 0,
            color: player.color,
            current: player.seat == currentSeat,
            out: outSeats.contains(player.seat),
          ),
      ],
    );
  }
}

/// One player in [StandingsList]: seat badge, name ("…" if too long, D3),
/// score, and OUT when they're not still in sudden death.
///
/// Plain values rather than a `Player`, so it's easy to build in tests.
class StandingRow extends StatelessWidget {
  const StandingRow({
    super.key,
    required this.seat,
    required this.name,
    required this.score,
    required this.color,
    required this.current,
    required this.out,
  });

  final int seat;
  final String name;
  final int score;
  final PlayerColor color;
  final bool current;
  final bool out;

  @override
  Widget build(BuildContext context) {
    // Grey for players who are out; the OUT text is the real cue.
    final ink = out ? AppColors.grey : AppColors.ink;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: current ? color.color : null,
        border: Border.all(color: AppColors.ink),
      ),
      child: Row(
        children: [
          SeatBadge(seat: seat, color: color, active: current),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(
                fontSize: 13,
                color: ink,
                fontVariations: const [FontVariation.weight(700)],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$score',
            style: AppTextStyles.title.copyWith(
              fontSize: 16,
              height: 1,
              color: ink,
            ),
          ),
          if (out) ...[
            const SizedBox(width: 6),
            Text(
              'OUT',
              style: AppTextStyles.label.copyWith(
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
