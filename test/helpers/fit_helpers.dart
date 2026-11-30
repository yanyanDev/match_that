// Shared helpers for tests that check fit or overflow (§7 D10, D20).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/players.dart';

/// Loads the app's real fonts, so text measures as it does on a phone.
///
/// Without this, `flutter test` draws text with a test font whose characters
/// are all squares, much wider than Anton, Inter or IBM Plex Mono (D10).
///
/// Call it in `setUpAll`. The family names and asset paths must match
/// pubspec.yaml.
Future<void> loadAppFonts() async {
  // rootBundle (reading assets) needs the test binding to exist.
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'Anton': 'fonts/Anton-Regular.ttf',
    'Inter': 'fonts/Inter-VariableFont_opsz,wght.ttf',
    'IBM Plex Mono': 'fonts/IBMPlexMono-Medium.ttf',
  };
  for (final MapEntry(key: family, value: asset) in fonts.entries) {
    final loader = FontLoader(family)..addFont(rootBundle.load(asset));
    await loader.load();
  }
}

/// The smallest supported screen, in dp (D20).
const smallScreen = Size(360, 640);

/// The status bar included in [smallScreen]'s height (D20).
const statusBarHeight = 24.0;

/// Makes the test screen [smallScreen] with a status bar, no bottom inset
/// (gesture navigation, D20) and the system text size set to [textScale].
/// Everything is reset after the test.
void useSmallScreen(WidgetTester tester, {double textScale = 1.0}) {
  // The test view is set in physical pixels: dp × pixel ratio.
  const ratio = 3.0;
  const insets = FakeViewPadding(top: statusBarHeight * ratio);
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = smallScreen * ratio;
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// 8 players (P1 max) with 12-character names (P3a max), the D20 worst case.
final eightPlayers = [
  for (var seat = 0; seat < 8; seat++)
    Player(
      id: 'p${seat + 1}',
      seat: seat,
      name: 'Long Name 0${seat + 1}', // 12 characters (P3a max)
      color: PlayerColor.forSeat(seat),
    ),
];

/// [finder] finds exactly one widget, and it lies inside [smallScreen],
/// below the status bar.
void expectWithinScreen(WidgetTester tester, Finder finder, {String? reason}) {
  final rect = tester.getRect(finder);
  final why = reason ?? finder.describeMatch(Plurality.one);
  expect(rect.left, greaterThanOrEqualTo(0), reason: why);
  expect(rect.right, lessThanOrEqualTo(smallScreen.width), reason: why);
  expect(rect.top, greaterThanOrEqualTo(statusBarHeight), reason: why);
  expect(rect.bottom, lessThanOrEqualTo(smallScreen.height), reason: why);
}

/// Nothing overflowed, and every one of [texts] is on screen (see
/// [expectWithinScreen]).
void expectOnScreen(WidgetTester tester, List<String> texts) {
  expect(tester.takeException(), isNull);
  for (final text in texts) {
    expectWithinScreen(tester, find.text(text), reason: text);
  }
}
