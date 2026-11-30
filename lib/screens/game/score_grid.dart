import 'package:flutter/widgets.dart';

import '../../engine/players.dart';
import '../../ui/widgets/score_card.dart';
import '../../ui/widgets/seat_grid.dart';

/// Every player's score card at once, no scrolling (D3): 2 columns for 2–4
/// players, 4 columns × 2 rows for 5–8, seat order across then down.
class ScoreGrid extends StatelessWidget {
  const ScoreGrid({
    super.key,
    required this.players,
    required this.scores,
    required this.activeSeat,
  });

  /// In seat order, as `GameState.players` is.
  final List<Player> players;
  final Map<String, int> scores;
  final int activeSeat;

  @override
  Widget build(BuildContext context) {
    return SeatGrid(
      columns: players.length <= 4 ? 2 : 4,
      children: [
        for (final player in players)
          ScoreCard(
            seat: player.seat,
            name: player.name,
            score: scores[player.id] ?? 0,
            color: player.color,
            active: player.seat == activeSeat,
          ),
      ],
    );
  }
}
