// Tracker #22 — BlockButton's forgivingTap flag (spec D4): a call counts if
// the finger is released anywhere on the button it pressed, even after
// moving. Only MISSED and MATCHED turn it on (PlayView). Written test-first.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/ui/app_colors.dart';
import 'package:match_that/ui/widgets/block_button.dart';
import 'package:match_that/ui/widgets/primary_button.dart';

import '../../helpers/pump_themed.dart';

void main() {
  testWidgets('forgivingTap: a plain tap on MATCHED calls exactly once', (
    tester,
  ) async {
    var calls = 0;
    await pumpThemed(
      tester,
      PrimaryButton(
        label: 'MATCHED',
        onPressed: () => calls++,
        height: 72,
        showArrow: false,
        forgivingTap: true,
      ),
    );

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    // Two detectors sit on the button; only one may win the tap.
    expect(calls, 1);
  });

  testWidgets('forgivingTap: a moved press inside the button calls once', (
    tester,
  ) async {
    var calls = 0;
    await pumpThemed(
      tester,
      PrimaryButton(
        label: 'MATCHED',
        onPressed: () => calls++,
        height: 72,
        forgivingTap: true,
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PrimaryButton)),
    );
    await gesture.moveBy(const Offset(25, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls, 1);
  });

  testWidgets('forgivingTap: disabled mid-press, a moved press never calls', (
    tester,
  ) async {
    var calls = 0;
    // The screen can swap onPressed to null while a finger is down.
    final onPressed = ValueNotifier<VoidCallback?>(() => calls++);
    addTearDown(onPressed.dispose);
    await pumpThemed(
      tester,
      ValueListenableBuilder<VoidCallback?>(
        valueListenable: onPressed,
        builder: (_, callback, _) => BlockButton(
          label: 'MATCHED',
          onPressed: callback,
          fill: AppColors.lime,
          disabledFill: AppColors.cream,
          height: 72,
          forgivingTap: true,
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(BlockButton)),
    );
    await gesture.moveBy(const Offset(25, 0));
    onPressed.value = null; // disabled while the finger is still down
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls, 0);
  });

  testWidgets('forgivingTap: disabled from the start, a moved press is '
      'harmless', (tester) async {
    await pumpThemed(
      tester,
      const BlockButton(
        label: 'MATCHED',
        onPressed: null,
        fill: AppColors.lime,
        disabledFill: AppColors.cream,
        forgivingTap: true,
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(BlockButton)),
    );
    await gesture.moveBy(const Offset(25, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
