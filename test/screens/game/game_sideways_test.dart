// Spec §10 step 11 — a phone on its side pauses the game (§4f W4), exactly
// like the app being hidden (§4d L1, L2). Written test-first.
//
// The Game screen is pumped inside the app's frame (framed: true), and the
// test window is turned by resizing it.

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/engine/game_state.dart';

import '../../helpers/game_helpers.dart';
import '../../helpers/game_screen_helpers.dart';
import '../../helpers/window_helpers.dart';

void main() {
  testWidgets('1. during play: turning sideways pauses, the clock stops', (
    tester,
  ) async {
    final (cubit, clock) = await pumpGame(tester, framed: true);
    await elapse(tester, clock, secs(3)); // countdown → play
    await elapse(tester, clock, secs(10)); // 50 s left

    await resizeWindow(tester, sidewaysPhone);
    expect(find.text('TURN YOUR PHONE UPRIGHT'), findsOneWidget);
    expect(cubit.state.paused, isTrue);
    expect(cubit.state.phase, GamePhase.attempting);
    expect(cubit.state.phaseRemaining, secs(50));

    final whilePaused = cubit.state;
    await elapse(tester, clock, secs(5)); // the clock is stopped (A1)
    expect(cubit.state, same(whilePaused));
  });

  testWidgets('2. L2: turning back shows the pause menu, nothing resumes', (
    tester,
  ) async {
    final (cubit, clock) = await pumpGame(tester, framed: true);
    await elapse(tester, clock, secs(3));

    await resizeWindow(tester, sidewaysPhone);
    await resizeWindow(tester, uprightPhone);

    expect(find.text('TURN YOUR PHONE UPRIGHT'), findsNothing);
    expect(cubit.state.paused, isTrue);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('RESUME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. during the countdown: paused (like L1)', (tester) async {
    final (cubit, clock) = await pumpGame(tester, framed: true);
    await elapse(tester, clock, secs(1));

    await resizeWindow(tester, sidewaysPhone);
    expect(cubit.state.paused, isTrue);
    expect(cubit.state.phase, GamePhase.countdown);
  });

  testWidgets('4. already paused: left alone', (tester) async {
    final (cubit, clock) = await pumpGame(tester, framed: true);
    await elapse(tester, clock, secs(3));
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(cubit.state.paused, isTrue);
    final paused = cubit.state;

    await resizeWindow(tester, sidewaysPhone);
    await resizeWindow(tester, uprightPhone);
    expect(cubit.state, same(paused));
  });

  testWidgets('5. a laptop window never pauses', (tester) async {
    final (cubit, clock) = await pumpGame(tester, framed: true);
    await elapse(tester, clock, secs(3));

    await resizeWindow(tester, laptopWindow);
    expect(cubit.state.paused, isFalse);
    expect(find.text('TURN YOUR PHONE UPRIGHT'), findsNothing);
  });
}
