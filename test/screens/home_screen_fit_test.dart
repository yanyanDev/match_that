// Tracker #1 — the Home title must not break mid-word, and Home must fit at
// 360 × 640 dp, also at large system text sizes (§7 D10, D20). Written
// test-first.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/home_screen.dart';
import 'package:match_that/ui/app_text_styles.dart';
import 'package:match_that/ui/app_theme.dart';
import 'package:match_that/ui/widgets/primary_button.dart';

import '../helpers/fit_helpers.dart';

/// The title, whether its words are separated by a space or a line break.
final title = find.textContaining(RegExp(r'MATCH\s+THAT!'));

/// How many lines [word] of the title is spread over.
int linesOf(WidgetTester tester, String word) {
  // A Text widget draws through a RenderParagraph, which knows where every
  // character ended up: one box per run of the selection on each line.
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: title, matching: find.byType(RichText)),
  );
  final start = paragraph.text.toPlainText().indexOf(word);
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + word.length),
  );
  return {for (final box in boxes) box.top}.length;
}

void main() {
  setUpAll(loadAppFonts);

  test('the real Anton is loaded', () {
    final painter = TextPainter(
      text: const TextSpan(text: 'MATCH', style: AppTextStyles.display),
      textDirection: TextDirection.ltr,
    )..layout();
    // About 2.59 em × 116 (Anton, kerned). The test font would give
    // 5 em = 580.
    expect(painter.width, closeTo(300.1, 0.5));
    painter.dispose();
  });

  for (final textScale in [1.0, 1.3, 2.0]) {
    testWidgets('360 × 640, text scale $textScale: title words stay whole and '
        'Home fits', (tester) async {
      useSmallScreen(tester, textScale: textScale);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const HomeScreen(library: []),
        ),
      );

      // Collect every problem, so one run reports them all.
      final layoutError = tester.takeException();
      final titleRect = tester.getRect(title);
      final startRect = tester.getRect(find.byType(PrimaryButton));
      final problems = [
        for (final word in ['MATCH', 'THAT!'])
          if (linesOf(tester, word) != 1)
            '"$word" is split over ${linesOf(tester, word)} lines',
        if (titleRect.left < 0 || titleRect.right > smallScreen.width)
          'the title leaves the screen sideways: $titleRect',
        if (startRect.bottom > smallScreen.height)
          'START ends at ${startRect.bottom}, below the screen',
        if (layoutError != null) 'layout error: $layoutError',
      ];
      expect(problems, isEmpty);
    });
  }
}
