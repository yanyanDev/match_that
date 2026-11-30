import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/game_cubit.dart';
import '../../engine/game_state.dart';
import '../../engine/trick.dart';
import '../../ui/app_colors.dart';
import '../../ui/app_text_styles.dart';
import 'game_display.dart';
import 'trick_card_fit.dart';

/// The trick being attempted (Figma 04): difficulty, points, the name only
/// (T5), and the timer, except in sudden death, which has none (S3).
///
/// When height runs out, the trick name shrinks first, then the timer
/// number (D20); see [fitTrickCard].
class TrickCard extends StatelessWidget {
  const TrickCard({
    super.key,
    required this.trick,
    required this.trickTime,
    required this.showTimer,
  });

  final Trick trick;
  final Duration trickTime;
  final bool showTimer;

  /// The fixed gaps inside the card, so the measuring below and the layout
  /// can't disagree.
  static const _headerGap = 16.0;
  static const _barGap = 12.0;
  static const _barHeight = 8.0;

  @override
  Widget build(BuildContext context) {
    final points = trick.points == 1 ? '1 POINT' : '${trick.points} POINTS';
    final noTimer = 'NO TIMER · ONE TRY EACH';
    final noTimerStyle = AppTextStyles.label.copyWith(color: AppColors.grey);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(border: Border.all(color: AppColors.ink)),
      // LayoutBuilder hands its builder the constraints from the parent:
      // here the height left by the Expanded the card sits in, minus the
      // padding. That's the space the name and timer must share (D20).
      child: LayoutBuilder(
        builder: (context, constraints) {
          final measure = _TextMeasurer(
            // The screen's text size setting, so we measure the text exactly
            // as Text will draw it.
            scaler: MediaQuery.textScalerOf(context),
            // Text merges its style into the inherited DefaultTextStyle (from
            // the theme), so the measuring must too, or it wraps differently.
            base: DefaultTextStyle.of(context).style,
            direction: Directionality.of(context),
            maxWidth: constraints.maxWidth,
          );
          final header = measure.height(points, AppTextStyles.label);
          final sizes = fitTrickCard(
            available: constraints.maxHeight - header - _headerGap,
            nameHeight: (size) => measure.height(
              trick.name,
              AppTextStyles.headline.copyWith(fontSize: size),
            ),
            timerHeight: showTimer
                ? (size) =>
                      measure.baselineRowHeight([
                        ('88', TimerReadout.numberStyle(size)),
                        (TimerReadout.unit, AppTextStyles.label),
                      ]) +
                      _barGap +
                      _barHeight
                : (_) => measure.height(noTimer, noTimerStyle),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    trick.difficulty.name.toUpperCase(),
                    style: AppTextStyles.label,
                  ),
                  const Spacer(),
                  Text(points, style: AppTextStyles.label),
                ],
              ),
              const SizedBox(height: _headerGap),
              Text(
                trick.name,
                style: AppTextStyles.headline.copyWith(fontSize: sizes.name),
              ),
              const Spacer(),
              if (showTimer)
                TimerReadout(trickTime: trickTime, numberSize: sizes.timer)
              else
                Text(noTimer, style: noTimerStyle),
            ],
          );
        },
      ),
    );
  }
}

/// Lays text out off-screen to see how tall it will be (TextPainter is what
/// Text uses under the hood).
class _TextMeasurer {
  const _TextMeasurer({
    required this.scaler,
    required this.base,
    required this.direction,
    required this.maxWidth,
  });

  final TextScaler scaler;
  final TextStyle base;
  final TextDirection direction;
  final double maxWidth;

  TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: base.merge(style)),
    textDirection: direction,
    textScaler: scaler,
  )..layout(maxWidth: maxWidth);

  /// The height of [text], wrapped at [maxWidth].
  double height(String text, TextStyle style) {
    final painter = _layout(text, style);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  /// The height of a Row of one-line [texts] aligned on their baseline: the
  /// tallest part above the baseline plus the deepest part below it.
  double baselineRowHeight(List<(String, TextStyle)> texts) {
    var above = 0.0;
    var below = 0.0;
    for (final (text, style) in texts) {
      final painter = _layout(text, style);
      final baseline = painter.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      above = max(above, baseline);
      below = max(below, painter.height - baseline);
      painter.dispose();
    }
    return above + below;
  }
}

/// Seconds left (rounded up, G3) and a progress bar.
///
/// Its own BlocBuilder: the Cubit emits every 100 ms, but `buildWhen` lets
/// a rebuild through only when the shown second or the bar changes (D4).
/// The rest of the screen doesn't rebuild for ticks at all.
///
/// [numberSize] is the seconds' font size; the trick card lowers it when
/// space runs out, after shrinking the trick name (D20).
class TimerReadout extends StatelessWidget {
  const TimerReadout({
    super.key,
    required this.trickTime,
    this.numberSize = 64,
  });

  final Duration trickTime;
  final double numberSize;

  static const unit = 'SECONDS LEFT';

  static TextStyle numberStyle(double size) =>
      AppTextStyles.display.copyWith(fontSize: size);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GameCubit, GameState>(
      buildWhen: (previous, current) =>
          timerChanged(previous, current, trickTime),
      builder: (context, state) {
        final left = state.phaseRemaining;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('${secondsUp(left)}', style: numberStyle(numberSize)),
                const SizedBox(width: 12),
                const Text(unit, style: AppTextStyles.label),
              ],
            ),
            const SizedBox(height: TrickCard._barGap),
            Container(
              height: TrickCard._barHeight,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.ink),
              ),
              // FractionallySizedBox sizes its child to a fraction of the
              // space it's given: here, the share of the time that's left.
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: barStep(left, trickTime) / barSteps,
                child: const ColoredBox(color: AppColors.ink),
              ),
            ),
          ],
        );
      },
    );
  }
}
