import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/game_cubit.dart';
import '../../engine/game_state.dart';
import '../../engine/trick.dart';
import '../../ui/app_colors.dart';
import '../../ui/app_text_styles.dart';
import 'difficulty_meter.dart';
import 'game_display.dart';
import 'points_stamp.dart';
import 'trick_card_fit.dart';

/// The trick being attempted (Figma 04, D18): the difficulty meter on top
/// with the stance label at its right (D21), the name only (T5), then the
/// timer with the points stamp at its right. Sudden death has no timer (S3)
/// and no points (S5), but keeps the stance.
///
/// No tint by difficulty (D18): the card is only an ink outline.
///
/// When height runs out, the trick name shrinks first, then the timer
/// number and the stamp with it (D20); see [fitTrickCard].
class TrickCard extends StatelessWidget {
  const TrickCard({
    super.key,
    required this.trick,
    required this.trickTime,
    required this.showTimer,
    required this.showPoints,
  });

  final Trick trick;
  final Duration trickTime;
  final bool showTimer;
  final bool showPoints;

  /// The fixed gaps inside the card, so the measuring below and the layout
  /// can't disagree.
  static const _headerGap = 16.0;
  static const _barGap = 12.0;
  static const _barHeight = 8.0;

  @override
  Widget build(BuildContext context) {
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
          final stance = stanceLabel(trick.stance);
          // The meter is as tall as its bars or its label.
          final header = max(
            DifficultyMeter.barHeight,
            measure.height(
              DifficultyMeter.nameOf(trick.difficulty),
              DifficultyMeter.labelStyle,
            ),
          );
          // The stance label's text is bigger than the level name, so it makes
          // the row taller than the meter. That extra height comes out of the
          // empty gap below, so the name starts at the same place and neither
          // it nor the timer shrinks for the label (D21).
          final headerRow = max(
            header,
            measure.baselineRowHeight([
              (
                DifficultyMeter.nameOf(trick.difficulty),
                DifficultyMeter.labelStyle,
              ),
              (stance, AppTextStyles.label),
            ]),
          );
          final gap = max(0.0, _headerGap - (headerRow - header));
          // The stamp shares the bottom row, so that row is as tall as the
          // taller of the two. PointsStamp keeps itself the shorter one;
          // the max() is a guard in case a restyle changes that.
          double stampHeight(double timerSize) => showPoints
              ? PointsStamp.heightFor(
                  trick.points,
                  PointsStamp.numberSizeFor(timerSize),
                  textHeight: measure.height,
                )
              : 0;
          final sizes = fitTrickCard(
            available: constraints.maxHeight - header - _headerGap,
            nameHeight: (size) => measure.height(
              trick.name,
              AppTextStyles.headline.copyWith(fontSize: size),
            ),
            timerHeight: showTimer
                ? (size) =>
                      max(
                        measure.baselineRowHeight([
                          ('888', TimerReadout.numberStyle(size)),
                          (TimerReadout.unit, AppTextStyles.label),
                        ]),
                        stampHeight(size),
                      ) +
                      _barGap +
                      _barHeight
                : (size) => max(
                    measure.height(noTimer, noTimerStyle),
                    stampHeight(size),
                  ),
          );

          final stamp = showPoints
              ? PointsStamp(
                  points: trick.points,
                  numberSize: PointsStamp.numberSizeFor(sizes.timer),
                )
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Aligned on the text baseline, so the level name and the
              // bigger stance label read as one line.
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  DifficultyMeter(difficulty: trick.difficulty),
                  const SizedBox(width: 12),
                  // The rest of the row; the label shrinks if that's too
                  // narrow, and never wraps (D20).
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(stance, style: AppTextStyles.label),
                    ),
                  ),
                ],
              ),
              SizedBox(height: gap),
              Text(
                trick.name,
                style: AppTextStyles.headline.copyWith(fontSize: sizes.name),
              ),
              const Spacer(),
              if (showTimer)
                TimerReadout(
                  trickTime: trickTime,
                  numberSize: sizes.timer,
                  trailing: stamp,
                )
              else
                _TrailingRow(
                  trailing: stamp,
                  child: Text(noTimer, style: noTimerStyle),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// [child] taking the row's width, with an optional [trailing] widget (the
/// points stamp) at the right, both standing on the same bottom edge.
class _TrailingRow extends StatelessWidget {
  const _TrailingRow({required this.child, this.trailing});

  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: child),
        if (trailing != null) ...[const SizedBox(width: 12), trailing],
      ],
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
/// space runs out, after shrinking the trick name (D20). [trailing] (the
/// points stamp, D18) sits at the right end of the number row; the bar
/// stays full width underneath.
class TimerReadout extends StatelessWidget {
  const TimerReadout({
    super.key,
    required this.trickTime,
    this.numberSize = 64,
    this.trailing,
  });

  final Duration trickTime;
  final double numberSize;
  final Widget? trailing;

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
            _TrailingRow(
              trailing: trailing,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('${secondsUp(left)}', style: numberStyle(numberSize)),
                  const SizedBox(width: 12),
                  // With 3 digits and the stamp, "SECONDS LEFT" may not fit:
                  // it shrinks (never wraps), so the row never grows taller
                  // than the card measured it.
                  const Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(unit, style: AppTextStyles.label),
                    ),
                  ),
                ],
              ),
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
