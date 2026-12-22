// Test window sizes for the web frame (§4f W3, W4).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A laptop browser window (W3).
const laptopWindow = Size(1280, 800);

/// A phone on its side (W4).
const sidewaysPhone = Size(740, 360);

/// The smallest supported phone, upright (D20).
const uprightPhone = Size(360, 640);

/// Makes the test window [size] dp (pixel ratio 1) and draws the result.
/// Reset after the test.
Future<void> resizeWindow(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpAndSettle();
}
