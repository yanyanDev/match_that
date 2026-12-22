// Spec §10 step 11 — the app's web frame (§4f W3, W4).
// Written test-first.
//
// The frame sits in MaterialApp.builder, around the root Navigator, so
// every page and dialog is inside it. These tests pump a small app with the
// frame and plain pages; the Game screen's part (W4 pauses) is in
// test/screens/game/game_sideways_test.dart.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/app_frame.dart';
import 'package:match_that/ui/app_theme.dart';

import '../helpers/fit_helpers.dart';
import '../helpers/window_helpers.dart';

const _page = Key('page');
const _message = 'TURN YOUR PHONE UPRIGHT';

/// What the page saw in its last build: MediaQuery's size and
/// [AppFrame.sidewaysOf].
Size? seenSize;
bool? seenSideways;

/// A framed app whose home page has a button that opens a dialog and one
/// that pushes a second page.
Future<void> pumpFramed(WidgetTester tester, Size window) async {
  await resizeWindow(tester, window);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      builder: (_, child) => AppFrame(child: child!),
      home: Builder(
        builder: (context) {
          seenSize = MediaQuery.sizeOf(context);
          seenSideways = AppFrame.sidewaysOf(context);
          return Scaffold(
            key: _page,
            body: Column(
              children: [
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const AlertDialog(content: Text('DIALOG')),
                  ),
                  child: const Text('OPEN DIALOG'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('SECOND PAGE')),
                    ),
                  ),
                  child: const Text('PUSH'),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  tearDown(() {
    seenSize = null;
    seenSideways = null;
  });

  group('W4: isSideways', () {
    test('wider than tall and under 500 dp tall', () {
      expect(isSideways(sidewaysPhone), isTrue);
      expect(isSideways(const Size(600, 499)), isTrue);
    });

    test('500 dp tall or more, upright, or square: not sideways', () {
      expect(isSideways(const Size(600, 500)), isFalse);
      expect(isSideways(laptopWindow), isFalse);
      expect(isSideways(uprightPhone), isFalse);
      expect(isSideways(const Size(400, 400)), isFalse);
    });
  });

  group('W3: wide windows', () {
    testWidgets('1280 × 800: a centered 430 dp column, full height', (
      tester,
    ) async {
      await pumpFramed(tester, laptopWindow);

      expect(
        tester.getRect(find.byKey(_page)),
        const Rect.fromLTWH(425, 0, 430, 800),
      );
      expect(seenSize, const Size(430, 800));
    });

    testWidgets('1280 × 800: an ink background around the column', (
      tester,
    ) async {
      await pumpFramed(tester, laptopWindow);

      final background = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(AppFrame),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(background.color, AppColors.ink);
    });

    testWidgets('1280 × 800: a dialog opens inside the column', (tester) async {
      await pumpFramed(tester, laptopWindow);

      await tester.tap(find.text('OPEN DIALOG'));
      await tester.pumpAndSettle();

      final dialog = tester.getRect(find.byType(AlertDialog));
      expect(dialog.left, greaterThanOrEqualTo(425));
      expect(dialog.right, lessThanOrEqualTo(855));
      // The dimmed barrier behind it covers the column, not the window.
      final barrier = tester.getRect(find.byType(ModalBarrier).last);
      expect(barrier, const Rect.fromLTWH(425, 0, 430, 800));
    });

    testWidgets('360 × 640: the page fills the window, as before (D20)', (
      tester,
    ) async {
      await pumpFramed(tester, uprightPhone);

      expect(
        tester.getRect(find.byKey(_page)),
        const Rect.fromLTWH(0, 0, 360, 640),
      );
      expect(seenSize, uprightPhone);
      expect(find.text(_message), findsNothing);
    });
  });

  group('W4: phone on its side', () {
    testWidgets('740 × 360: the message replaces the app', (tester) async {
      await pumpFramed(tester, sidewaysPhone);

      expect(find.text(_message), findsOneWidget);
      // find skips offstage widgets: the page is kept, but not shown.
      expect(find.text('OPEN DIALOG'), findsNothing);
      expect(seenSideways, isTrue);
    });

    testWidgets('740 × 360: the message fits, with the real fonts', (
      tester,
    ) async {
      await pumpFramed(tester, sidewaysPhone);

      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.text(_message));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(sidewaysPhone.width));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(sidewaysPhone.height));
    });

    testWidgets('no message on a laptop or an upright phone', (tester) async {
      await pumpFramed(tester, laptopWindow);
      expect(find.text(_message), findsNothing);
      expect(seenSideways, isFalse);

      await resizeWindow(tester, uprightPhone);
      expect(find.text(_message), findsNothing);
      expect(seenSideways, isFalse);
    });

    testWidgets('turning back shows the app again, pages kept', (tester) async {
      await pumpFramed(tester, uprightPhone);
      await tester.tap(find.text('PUSH'));
      await tester.pumpAndSettle();

      await resizeWindow(tester, sidewaysPhone);
      expect(find.text(_message), findsOneWidget);

      await resizeWindow(tester, uprightPhone);
      expect(find.text(_message), findsNothing);
      // Same Navigator, same pages: the frame never rebuilt the app.
      expect(find.text('SECOND PAGE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('no frame above: sidewaysOf is false', (tester) async {
    await resizeWindow(tester, sidewaysPhone);
    late bool sideways;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          sideways = AppFrame.sidewaysOf(context);
          return const SizedBox();
        },
      ),
    );
    expect(sideways, isFalse);
  });
}
