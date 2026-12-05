import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/app_text_styles.dart';

/// The shared shape of the app's buttons: full width, square corners, no
/// shadow, mono label on the left and an optional arrow on the right.
///
/// Screens use [PrimaryButton] or [SecondaryButton], which only choose the
/// fill and border. Keeping the layout here means the two can't drift apart.
class BlockButton extends StatelessWidget {
  const BlockButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.fill,
    required this.disabledFill,
    this.border,
    this.height = 56,
    this.showArrow = false,
    this.forgivingTap = false,
  });

  final String label;

  /// Called on tap. `null` disables the button: grey label, no taps.
  final VoidCallback? onPressed;

  final Color fill;
  final Color disabledFill;

  /// Outline color, or `null` for no outline. Always 1 px (D1).
  final Color? border;

  final double height;
  final bool showArrow;

  /// A press counts if the finger is released anywhere on the button, even
  /// after moving (D4, tracker #22). Without it, Flutter cancels a tap once
  /// the finger moves past the touch slop (about 8 dp on Android), even
  /// inside the button. Only MISSED and MATCHED turn it on.
  final bool forgivingTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled ? AppColors.ink : AppColors.grey;
    final border = this.border;

    return SizedBox(
      width: double.infinity,
      height: height,
      // Material paints the fill (and outline); InkWell on top handles the
      // tap and draws the ripple.
      child: Material(
        color: enabled ? fill : disabledFill,
        // RoundedRectangleBorder with no radius = square corners.
        shape: RoundedRectangleBorder(
          side: border == null
              ? BorderSide.none
              : BorderSide(color: enabled ? border : AppColors.grey),
        ),
        child: _withForgivingTap(
          context,
          InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(color: foreground),
                    ),
                  ),
                  if (showArrow) ...[
                    const Spacer(),
                    Icon(Icons.arrow_forward, color: foreground),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// With [forgivingTap], puts a second tap detector around [inkWell].
  ///
  /// Every detector under a finger joins the "gesture arena" and only one
  /// wins. A plain tap goes to the InkWell (the inner one), so this one never
  /// fires and there's no double call. Once the finger moves past the slop,
  /// the InkWell drops out; this detector has no slop, so it's left alone and
  /// wins. On release it calls [onPressed] only if the finger is still on the
  /// button: sliding onto the other button never counts.
  Widget _withForgivingTap(BuildContext context, Widget inkWell) {
    if (!forgivingTap) return inkWell;
    final onPressed = this.onPressed;
    return RawGestureDetector(
      // The InkWell already gives screen readers a tap; a second one here
      // would make it call twice.
      excludeFromSemantics: true,
      gestures: {
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              () => TapGestureRecognizer(
                debugOwner: this,
                preAcceptSlopTolerance: null, // never give up for moving
                postAcceptSlopTolerance: null,
              ),
              // Runs on every build, so a disabled button (onPressed null)
              // leaves onTapUp null and the detector stops joining the arena.
              (recognizer) => recognizer.onTapUp = onPressed == null
                  ? null
                  : (details) {
                      final size = context.size;
                      if (size != null &&
                          (Offset.zero & size).contains(
                            details.localPosition,
                          )) {
                        onPressed();
                      }
                    },
            ),
      },
      child: inkWell,
    );
  }
}
