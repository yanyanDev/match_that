// Spec §10 step 8c — navigation through the real app (§7 D6, D14).
// Step 10 adds starting from a saved setup and saving it (§4e M2, M3).
// Written test-first.
//
// Pumps MyApp itself, so the SetupCubit is the one MyApp provides above
// MaterialApp: the test checks that it survives leaving Setup.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/cubits/game_cubit.dart';
import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/cubits/trick_library_loader.dart';
import 'package:match_that/engine/game_config.dart';
import 'package:match_that/engine/trick.dart';
import 'package:match_that/main.dart';
import 'package:match_that/screens/home_screen.dart';
import 'package:match_that/screens/game/game_screen.dart';
import 'package:match_that/screens/names_screen.dart';
import 'package:match_that/screens/setup_screen.dart';
import 'package:match_that/ui/widgets/option_box.dart';

import 'helpers/fake_setup_storage.dart';
import 'helpers/fake_wakelock.dart';
import 'helpers/game_helpers.dart';
import 'helpers/window_helpers.dart';

/// Pumps the real app with a [FakeWakelock] and a [FakeSetupStorage] in
/// place of the plugins (L4, M6). [initialSetup] is what main() would have
/// loaded at app start (M3).
Future<void> pumpApp(
  WidgetTester tester, {
  FakeWakelock? wakelock,
  FakeSetupStorage? storage,
  SetupState? initialSetup,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MyApp(
      library: TrickLibraryLoaded(equalLibrary(6)),
      wakelock: wakelock ?? FakeWakelock(),
      setupStorage: storage ?? FakeSetupStorage(),
      initialSetup: initialSetup,
    ),
  );
}

Future<void> tapStart(WidgetTester tester) async {
  await tester.tap(find.text('START'));
  await tester.pumpAndSettle();
}

Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Home START opens Setup; Back returns to Home (D14)', (
    tester,
  ) async {
    await pumpApp(tester);

    await tapStart(tester);
    expect(find.byType(SetupScreen), findsOneWidget);

    await pressBack(tester);
    expect(find.byType(SetupScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('the setup is kept after leaving Setup (D14)', (tester) async {
    await pumpApp(tester);
    await tapStart(tester);

    await tester.tap(find.byTooltip('Add player'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    await pressBack(tester); // Home
    await tapStart(tester); // a new Setup page, same SetupCubit
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('11. only the Game page keeps the screen awake (L3)', (
    tester,
  ) async {
    final wakelock = FakeWakelock();
    await pumpApp(tester, wakelock: wakelock);

    // Home → Setup → Names → back to Setup: the screen may sleep.
    await tapStart(tester);
    await tester.ensureVisible(find.text('PLAYER NAMES'));
    await tester.tap(find.text('PLAYER NAMES'));
    await tester.pumpAndSettle();
    expect(find.byType(NamesScreen), findsOneWidget);
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
    expect(wakelock.enables, 0);

    await tester.ensureVisible(find.text('START GAME'));
    await tester.tap(find.text('START GAME'));
    // Not pumpAndSettle: the real 100 ms game clock keeps scheduling
    // frames (see setup_screen_test 6). Pump past the page transition.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(wakelock.enabled, isTrue);

    // Remove everything: the Game page is disposed, which must release the
    // wakelock (and closes the Cubit, stopping the real clock). Playing to
    // Results needs a fake clock; that path is game_wakelock_test 10.
    await tester.pumpWidget(const SizedBox());
    expect(wakelock.enabled, isFalse);
  });

  testWidgets('New game in the pause menu: back to Setup with the setup kept, '
      'wakelock released, saved only once (D17, D14, L3, M2)', (tester) async {
    final wakelock = FakeWakelock();
    final storage = FakeSetupStorage();
    await pumpApp(tester, wakelock: wakelock, storage: storage);
    await tapStart(tester);
    await tester.tap(find.byTooltip('Add player'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('START GAME'));
    await tester.tap(find.text('START GAME'));
    // Not pumpAndSettle while the real game clock runs (see test 11).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final game = tester.element(find.byType(GameScreen)).read<GameCubit>();

    await pressBack(tester); // pauses (D11), which stops the clock
    await tester.tap(find.text('NEW GAME')); // 0–0: no question
    await tester.pumpAndSettle();

    expect(find.byType(GameScreen), findsNothing);
    expect(find.byType(SetupScreen), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // still 3 players
    expect(wakelock.enabled, isFalse);
    expect(wakelock.disables, 1);
    expect(game.isClosed, isTrue);
    // START GAME saved it; leaving the game doesn't save again (M2).
    expect(storage.saves, hasLength(1));
    expect(storage.saves.single.playerCount, 3);
  });

  testWidgets('Setup starts from the setup loaded at app start (M3, A4)', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialSetup: SetupState(
        names: ['Alex', 'Sam', 'Kim'],
        length: GameLength.full,
        difficulty: Difficulty.intermediate,
      ),
    );
    await tapStart(tester);

    expect(find.text('3'), findsOneWidget);
    OptionBox option(String title) =>
        tester.widget(find.widgetWithText(OptionBox, title));
    expect(option('FULL GAME').selected, isTrue);
    expect(option('Intermediate').selected, isTrue);
    final setup = tester.element(find.byType(SetupScreen)).read<SetupCubit>();
    expect(setup.state.names, ['Alex', 'Sam', 'Kim']);
  });

  group('web frame (W3, W4)', () {
    testWidgets('1280 × 800: Home sits in the centered 430 dp column', (
      tester,
    ) async {
      await pumpApp(tester);
      await resizeWindow(tester, laptopWindow);

      expect(
        tester.getRect(find.byType(HomeScreen)),
        const Rect.fromLTWH(425, 0, 430, 800),
      );
    });

    testWidgets('outside a game, turning sideways and back changes nothing', (
      tester,
    ) async {
      await pumpApp(tester);
      await resizeWindow(tester, sidewaysPhone);
      expect(find.text('TURN YOUR PHONE UPRIGHT'), findsOneWidget);

      await resizeWindow(tester, uprightPhone);
      expect(find.text('TURN YOUR PHONE UPRIGHT'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
