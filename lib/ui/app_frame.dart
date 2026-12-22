import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// The widest the app's column gets on a wide window (W3).
const double maxColumnWidth = 430;

/// Windows wider than tall and less tall than this are a phone on its side
/// (W4). Laptop windows are taller, so they never count.
const double sidewaysMaxHeight = 500;

/// Whether a window of [size] (dp) is a phone on its side (W4).
bool isSideways(Size size) =>
    size.width > size.height && size.height < sidewaysMaxHeight;

/// Frames the whole app, around MaterialApp's Navigator (in
/// `MaterialApp.builder`), so every page and dialog is inside it:
///
/// - **Wide windows (W3):** the app sits in a centered column at most
///   [maxColumnWidth] wide, full height, on an ink background. Phones are
///   narrower than that, so on a phone nothing changes.
/// - **A phone on its side (W4):** a full-screen "turn your phone upright"
///   message covers the app. The app stays in the tree (a running game keeps
///   its state) but is hidden, and [sidewaysOf] tells the Game page so it can
///   pause.
///
/// Important: the tree below is the **same shape** in every case; only
/// sizes and flags change. If a branch swapped the widgets around the
/// Navigator, Flutter would build a new Navigator and every open page,
/// including a running game, would be lost.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  /// The app (MaterialApp's Navigator).
  final Widget child;

  /// Whether the frame above [context] is showing the sideways message.
  /// False when there is no frame (single-screen tests).
  ///
  /// Reading it makes the caller rebuild (and run didChangeDependencies)
  /// whenever it changes, like `MediaQuery.of`.
  static bool sidewaysOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SidewaysScope>()?.sideways ??
      false;

  @override
  Widget build(BuildContext context) {
    // sizeOf, not of: this only rebuilds when the window size changes.
    final window = MediaQuery.sizeOf(context);
    final sideways = isSideways(window);
    // Upright: the column. Sideways: the hidden app is laid out as the phone
    // held upright (width and height swapped), so its screens lay out as
    // usual instead of overflowing a 360 dp tall window.
    final appSize = sideways
        ? window.flipped
        : Size(math.min(window.width, maxColumnWidth), window.height);

    return _SidewaysScope(
      sideways: sideways,
      child: ColoredBox(
        color: AppColors.ink,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // OverflowBox gives its child exactly appSize, even when that is
            // bigger than the window (sideways), and centers it.
            OverflowBox(
              minWidth: appSize.width,
              maxWidth: appSize.width,
              minHeight: appSize.height,
              maxHeight: appSize.height,
              // Offstage still builds and lays out its child, but doesn't
              // paint it or let it be tapped. State is kept.
              child: Offstage(
                offstage: sideways,
                // Pages and dialogs ask MediaQuery how big the screen is: tell
                // them the column's size, not the window's.
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(size: appSize),
                  child: child,
                ),
              ),
            ),
            // Added last, so the app above keeps its place in the Stack.
            if (sideways) const _TurnUprightMessage(),
          ],
        ),
      ),
    );
  }
}

/// Hands [sideways] down the tree to [AppFrame.sidewaysOf].
///
/// An InheritedWidget is how Flutter shares a value with everything below
/// (Theme and MediaQuery are built on it), and it tells the widgets that
/// read it when the value changes.
class _SidewaysScope extends InheritedWidget {
  const _SidewaysScope({required this.sideways, required super.child});

  final bool sideways;

  @override
  bool updateShouldNotify(_SidewaysScope oldWidget) =>
      sideways != oldWidget.sideways;
}

/// The full-screen "turn your phone upright" message (W4, D12).
class _TurnUprightMessage extends StatelessWidget {
  const _TurnUprightMessage();

  @override
  Widget build(BuildContext context) {
    // Material: the message sits outside every page's Scaffold, and text
    // without a Material above it gets Flutter's yellow warning underline.
    return Material(
      color: AppColors.cream,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.screen_rotation,
                  size: 48,
                  color: AppColors.ink,
                ),
                const SizedBox(height: 16),
                // Shrinks rather than wraps if the window is very narrow.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'TURN YOUR PHONE UPRIGHT',
                    style: AppTextStyles.headline.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Match That! plays in portrait.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: AppColors.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
