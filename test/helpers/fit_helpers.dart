// Shared helpers for tests that check fit or overflow (§7 D10, D20).

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/players.dart';
import 'package:match_that/engine/trick.dart';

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

/// The Text that [finder] finds is laid out on a single line: labels shrink
/// rather than wrap (D20).
void expectOneLine(WidgetTester tester, Finder finder, {String? reason}) {
  // A Text draws through a RenderParagraph, which knows where every
  // character ended up: one box per run of the text on each line, so
  // distinct box tops = lines.
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  final length = paragraph.text.toPlainText().length;
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: length),
  );
  final lines = {for (final box in boxes) box.top}.length;
  expect(lines, 1, reason: '${reason ?? finder} is on $lines lines');
}

/// The Text that [finder] finds is drawn at its own font size: a FittedBox
/// around it had room and didn't scale it down.
void expectFullSize(WidgetTester tester, Finder finder, {String? reason}) {
  // getRect includes the scaling a FittedBox applies when painting; getSize
  // is the size before it.
  expect(
    tester.getRect(finder).width,
    moreOrLessEquals(tester.getSize(finder).width, epsilon: 0.01),
    reason: reason,
  );
}

/// The Text that [finder] finds is shown whole: not cut with "…".
void expectNotCut(WidgetTester tester, Finder finder, {String? reason}) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
}

/// The longest name in assets/tricks.json (40 characters; trick_test.dart
/// checks it). Four names tie: this one is the widest in Anton.
const longestTrick = 'Switch Front Finger Impossible BS Revert';

/// The most points a trick in assets/tricks.json is worth: 2 digits in the
/// points stamp (D18).
const mostPoints = 13;

/// [n] tricks, all with the longest name and the most points, so whichever
/// is drawn is the worst case. [stance] and [difficulty] set the labels on
/// the trick card's header row (D18, D21).
List<Trick> longLibrary(
  int n, {
  Stance stance = Stance.regular,
  Difficulty difficulty = Difficulty.beginner,
}) => [
  for (var i = 0; i < n; i++)
    Trick(
      id: 't$i',
      name: longestTrick,
      trick: longestTrick,
      stance: stance,
      modifier: null,
      points: mostPoints,
      difficulty: difficulty,
    ),
];
