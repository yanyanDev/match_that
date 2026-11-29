// Shared helpers for tests that check fit or overflow (§7 D10, D20).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
