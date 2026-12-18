// Spec §10 step 10 — storing the last setup on the device (§4e M1, M3, M5).
// Written test-first.
//
// SharedPreferences.setMockInitialValues swaps the real plugin for an
// in-memory store, so these tests run the real PrefsSetupStorage without a
// device. Each test starts from its own store.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/cubits/setup_storage.dart';
import 'package:match_that/engine/game_config.dart';
import 'package:match_that/engine/trick.dart';
import 'package:shared_preferences/shared_preferences.dart';

void expectDefaults(SetupState s) {
  expect(s.names, ['', '']);
  expect(s.length, GameLength.quickplay);
  expect(s.difficulty, Difficulty.beginner);
}

void main() {
  test('first launch: nothing stored → the defaults (M3)', () async {
    SharedPreferences.setMockInitialValues({});

    expectDefaults(await const PrefsSetupStorage().load());
  });

  test('save then load gives back the setup (M1)', () async {
    SharedPreferences.setMockInitialValues({});
    const storage = PrefsSetupStorage();

    await storage.save(
      SetupState(
        names: ['Alex', '', 'Kim'],
        length: GameLength.full,
        difficulty: Difficulty.advanced,
      ),
    );
    final s = await storage.load();

    expect(s.names, ['Alex', '', 'Kim']);
    expect(s.length, GameLength.full);
    expect(s.difficulty, Difficulty.advanced);
  });

  test('stored as one versioned JSON value under "last_setup" (M1)', () async {
    SharedPreferences.setMockInitialValues({});

    await const PrefsSetupStorage().save(
      SetupState(names: const ['Alex', 'Sam']),
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'last_setup'});
    final json = jsonDecode(prefs.getString('last_setup')!);
    expect(json['version'], 1);
    expect(json['names'], ['Alex', 'Sam']);
  });

  test('an unreadable value → the defaults (M4)', () async {
    SharedPreferences.setMockInitialValues({'last_setup': '{oops'});

    expectDefaults(await const PrefsSetupStorage().load());
  });

  test('a value of the wrong type → the defaults (M4, M5)', () async {
    SharedPreferences.setMockInitialValues({'last_setup': 42});

    expectDefaults(await const PrefsSetupStorage().load());
  });

  group('storage errors never reach the caller (M5)', () {
    Future<SharedPreferences> broken() async =>
        throw Exception('no storage here');

    test('a failed load gives the defaults', () async {
      expectDefaults(await PrefsSetupStorage(prefs: broken).load());
    });

    test('a failed save is ignored', () async {
      await expectLater(
        PrefsSetupStorage(prefs: broken)
            .save(SetupState(names: const ['Alex', 'Sam'])),
        completes,
      );
    });
  });
}
