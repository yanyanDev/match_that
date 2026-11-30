import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/game_cubit.dart';
import '../../engine/game_state.dart';
import '../../ui/app_colors.dart';
import '../../ui/app_text_styles.dart';
import '../../ui/widgets/primary_button.dart';
import '../../ui/widgets/secondary_button.dart';
import 'standings_list.dart';

/// The pause menu panel (R2): the standings (D19), then Resume, Undo last
/// call, End game, New game (§7 screen 7).
///
/// Drawn by the Game screen on top of the game while `state.paused` is true,
/// rather than opened with showDialog: it can never be out of step with the
/// game state (e.g. after an undo, which keeps the game paused, U6).
class PauseMenu extends StatelessWidget {
  const PauseMenu({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameCubit>();
    // In sudden death, everyone not still in (eliminated or never tied) is
    // OUT (D19). remainingPlayers is the engine's list of who's still in.
    final stillIn = {for (final p in state.remainingPlayers) p.seat};
    final outSeats = state.inSuddenDeath
        ? {
            for (final p in state.players)
              if (!stillIn.contains(p.seat)) p.seat,
          }
        : const <int>{};

    // 16 dp around and inside the panel (24 before D19), so the standings
    // and all four buttons fit at 360 × 640 dp (D20).
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cream,
            border: Border.all(color: AppColors.ink),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('PAUSED', style: AppTextStyles.headline),
              const SizedBox(height: 16),
              const Text('STANDINGS', style: AppTextStyles.label),
              const SizedBox(height: 8),
              StandingsList(
                players: state.players,
                scores: state.scores,
                currentSeat: state.currentPlayer.seat,
                outSeats: outSeats,
              ),
              const SizedBox(height: 16),
              // Resume runs the 3-2-1 countdown first (U2).
              PrimaryButton(label: 'RESUME', onPressed: game.resume),
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'UNDO LAST CALL',
                // null = disabled: nothing to undo (U3, U4).
                onPressed: state.canUndo ? game.undo : null,
              ),
              // Hidden, not just disabled, at 0–0 (U8).
              if (state.canEndGame) ...[
                const SizedBox(height: 12),
                SecondaryButton(label: 'END GAME', onPressed: game.endGame),
              ],
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'NEW GAME',
                onPressed: () => _newGame(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Leaves the game for Setup, asking first if anyone has scored (D17).
  ///
  /// Popping the Game page disposes it, which closes the GameCubit and
  /// releases the wakelock (L3). PopScope only stops system Back, not this.
  Future<void> _newGame(BuildContext context) async {
    // Taken before the await: afterwards this context may be out of date.
    final navigator = Navigator.of(context);
    if (state.anyoneScored) {
      // The Future completes when the dialog closes: true for LEAVE, false
      // for STAY, null for system Back or a tap outside (also Stay).
      final leave = await showDialog<bool>(
        context: context,
        builder: (_) => const _LeaveDialog(),
      );
      if (leave != true) return;
    }
    navigator.pop();
  }
}

/// "Leave this game?" with Stay and Leave (D17).
class _LeaveDialog extends StatelessWidget {
  const _LeaveDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: AppColors.ink),
      ),
      content: Text(
        'Leave this game? Scores will be lost.',
        style: AppTextStyles.body.copyWith(color: AppColors.ink),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('STAY', style: AppTextStyles.button),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('LEAVE', style: AppTextStyles.button),
        ),
      ],
    );
  }
}
