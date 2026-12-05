// Tracker #22: at playtest 2 a tap on MISSED or MATCHED sometimes had to be
// repeated. These tests try the three suspects (spec D4, G4, A1):
//   1. the buttons look enabled while taps are ignored (countdown, reveal);
//   2. a rebuild during a press loses the tap;
//   3. moving the finger a little while pressing cancels the tap.
//
// Setup and helpers (real GameCubit, FakeClock, ZeroRandom) are in
// test/helpers/game_screen_helpers.dart.

import 'dart:ui' show GestureSettings;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/game_state.dart';
import 'package:match_that/ui/widgets/primary_button.dart';
import 'package:match_that/ui/widgets/secondary_button.dart';

import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';

final matchedButton = find.widgetWithText(PrimaryButton, 'MATCHED');
final missedButton = find.widgetWithText(SecondaryButton, 'MISSED');

/// Whether [button] takes taps: its InkWell has an onTap. A disabled
/// BlockButton passes null, which also greys it out.
bool isEnabled(WidgetTester tester, Finder button) =>
    tester
        .widget<InkWell>(
          find.descendant(of: button, matching: find.byType(InkWell)),
        )
        .onTap !=
    null;

void main() {
  group('1. reveal / countdown: buttons vs. ignored taps (G4, D4)', () {
    testWidgets('1a. countdown: no call buttons on screen', (tester) async {
      await pumpGame(tester);

      expect(find.text('GET READY'), findsOneWidget);
      expect(matchedButton, findsNothing);
      expect(missedButton, findsNothing);
    });

    testWidgets('1b. attempting: both buttons on screen and enabled', (
      tester,
    ) async {
      final (_, clock) = await pumpGame(tester);
      await elapse(tester, clock, secs(3));

      expect(isEnabled(tester, matchedButton), isTrue);
      expect(isEnabled(tester, missedButton), isTrue);
    });

    testWidgets('1c. reveal: no call buttons in either half', (tester) async {
      final (cubit, clock) = await pumpGame(tester, config: timed(target: 10));
      await elapse(tester, clock, secs(3));
      await tapLabel(tester, 'MATCHED');

      expect(cubit.state.phase, GamePhase.reveal);
      expect(matchedButton, findsNothing); // first half: +1 P1
      expect(missedButton, findsNothing);

      await elapse(tester, clock, ms(500)); // second half: NEW TRICK
      expect(cubit.state.phase, GamePhase.reveal);
      expect(matchedButton, findsNothing);
      expect(missedButton, findsNothing);
    });

    testWidgets('1d. paused: a tap on MATCHED is swallowed (U1)', (
      tester,
    ) async {
      final (cubit, clock) = await pumpGame(tester);
      await elapse(tester, clock, secs(3));
      final center = tester.getCenter(matchedButton);

      cubit.pause();
      await tester.pumpAndSettle();
      await tester.tapAt(center);
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 0);
    });
  });

  group('2. rebuild during a press (A1, D4)', () {
    testWidgets('2a. MATCHED held through 5 ticks of 100 ms still counts', (
      tester,
    ) async {
      final (cubit, clock) = await pumpGame(tester, config: timed(target: 10));
      await elapse(tester, clock, secs(3));

      final gesture = await tester.startGesture(
        tester.getCenter(matchedButton),
      );
      for (var i = 0; i < 5; i++) {
        clock.elapse(ms(100));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 1);
      expect(cubit.state.phase, GamePhase.reveal);
    });

    testWidgets('2b. still counts when the shown second changes mid-press', (
      tester,
    ) async {
      final (cubit, clock) = await pumpGame(tester, config: timed(target: 10));
      await elapse(tester, clock, secs(3));
      await elapse(tester, clock, ms(950)); // 59.05 s left, shows 60
      expect(find.text('60'), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(matchedButton),
      );
      clock.elapse(ms(100)); // 58.95 s: the timer rebuilds to 59
      // Two pumps: the new state reaches BlocBuilder through a stream a
      // moment later, so one pump can still draw the old one (see elapse).
      await tester.pump();
      await tester.pump();
      expect(find.text('59'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 1);
    });

    testWidgets('2c. ticks do not rebuild the buttons', (tester) async {
      final (_, clock) = await pumpGame(tester);
      await elapse(tester, clock, secs(3));

      // PlayView makes a new PrimaryButton on every build, so the very same
      // instance after the ticks means PlayView didn't rebuild.
      final before = tester.widget<PrimaryButton>(matchedButton);
      for (var i = 0; i < 5; i++) {
        clock.elapse(ms(100));
        await tester.pump();
      }
      expect(
        identical(tester.widget<PrimaryButton>(matchedButton), before),
        isTrue,
      );
    });
  });

  group('3. finger movement while pressing', () {
    testWidgets('3a. MATCHED: 25 dp move inside the button still counts', (
      tester,
    ) async {
      final (cubit, clock) = await pumpGame(tester, config: timed(target: 10));
      await elapse(tester, clock, secs(3));
      final rect = tester.getRect(matchedButton);

      final gesture = await tester.startGesture(rect.center);
      await gesture.moveBy(const Offset(25, 0));
      expect(rect.contains(rect.center + const Offset(25, 0)), isTrue);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 1);
    });

    testWidgets('3b. phone-like 8 dp slop: a 10 dp move still counts', (
      tester,
    ) async {
      // Android reports its own touch slop (usually 8 dp); tests default to
      // 18 dp. 2.625 is pumpGame's device pixel ratio.
      tester.view.gestureSettings = const GestureSettings(
        physicalTouchSlop: 8 * 2.625,
      );
      addTearDown(tester.view.resetGestureSettings);
      final (cubit, clock) = await pumpGame(tester, config: timed(target: 10));
      await elapse(tester, clock, secs(3));

      final gesture = await tester.startGesture(
        tester.getCenter(matchedButton),
      );
      await gesture.moveBy(const Offset(10, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 1);
    });

    testWidgets('3c. MISSED: 25 dp move inside the button still counts', (
      tester,
    ) async {
      final (cubit, clock) = await pumpGame(tester);
      await elapse(tester, clock, secs(3));

      final gesture = await tester.startGesture(tester.getCenter(missedButton));
      await gesture.moveBy(const Offset(-25, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.missCount, 1);
    });

    testWidgets('3d. press MATCHED, slide to MISSED\'s center: no call', (
      tester,
    ) async {
      final (cubit, clock) = await pumpGame(tester);
      await elapse(tester, clock, secs(3));

      final gesture = await tester.startGesture(
        tester.getCenter(matchedButton),
      );
      await gesture.moveTo(tester.getCenter(missedButton));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 0);
      expect(cubit.state.missCount, 0);
    });

    testWidgets('3e. press near MATCHED\'s inner edge, slide 20 dp onto '
        'MISSED: no call', (tester) async {
      final (cubit, clock) = await pumpGame(tester);
      await elapse(tester, clock, secs(3));
      final start =
          tester.getRect(matchedButton).centerLeft + const Offset(2, 0);
      final end = start - const Offset(20, 0);
      expect(tester.getRect(missedButton).contains(end), isTrue);

      final gesture = await tester.startGesture(start);
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(cubit.state.landedCount, 0);
      expect(cubit.state.missCount, 0);
    });
  });
}
