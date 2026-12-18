// Spec §10 step 10 — the saved setup as JSON (§4e M1, M4, M6).
// Written test-first.
//
// encodeSetup / decodeSetup are pure functions: no storage, no Flutter. Each
// M4 fallback has its own test. Raw JSON strings are built with jsonEncode
// so each test reads as "this is what was on the device".

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/cubits/saved_setup.dart';
import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/engine/game_config.dart';
import 'package:match_that/engine/players.dart';
import 'package:match_that/engine/trick.dart';

/// A valid version-1 value, with any field replaced or removed by [change].
String saved([void Function(Map<String, Object?> json)? change]) {
  final json = <String, Object?>{
    'version': 1,
    'mode': 'turnBased',
    'length': 'full',
    'difficulty': 'advanced',
    'names': ['Alex', 'Sam', 'Kim'],
  };
  change?.call(json);
  return jsonEncode(json);
}

/// Expects [s] to be exactly the defaults (A4).
void expectDefaults(SetupState s) {
  expect(s.mode, GameMode.turnBased);
  expect(s.names, ['', '']);
  expect(s.length, GameLength.quickplay);
  expect(s.difficulty, Difficulty.beginner);
}

void main() {
  group('encode (M1)', () {
    test('a round trip gives back the same setup', () {
      final setup = SetupState(
        names: ['Alex', '', ' Kim '], // blank and untrimmed stay as typed
        length: GameLength.full,
        difficulty: Difficulty.advanced,
      );

      final back = decodeSetup(encodeSetup(setup));

      expect(back.mode, GameMode.turnBased);
      expect(back.names, ['Alex', '', ' Kim ']);
      expect(back.length, GameLength.full);
      expect(back.difficulty, Difficulty.advanced);
    });

    test('one JSON object with "version": 1, enums by name, no colors', () {
      final json = jsonDecode(
        encodeSetup(SetupState(names: const ['Alex', ''])),
      );

      expect(json, {
        'version': 1,
        'mode': 'turnBased',
        'length': 'quickplay',
        'difficulty': 'beginner',
        'names': ['Alex', ''],
      });
    });
  });

  group('decode: a valid value', () {
    test('loads every field', () {
      final s = decodeSetup(saved());

      expect(s.mode, GameMode.turnBased);
      expect(s.names, ['Alex', 'Sam', 'Kim']);
      expect(s.length, GameLength.full);
      expect(s.difficulty, Difficulty.advanced);
    });

    test('loaded names go through the usual checks (A4)', () {
      final s = decodeSetup(saved((j) => j['names'] = ['Sam', 'sam']));

      expect(s.names, ['Sam', 'sam']);
      expect(s.canStart, isFalse);
    });
  });

  group('decode: one field falls back, the rest are kept (M4)', () {
    test('unknown mode → turnBased', () {
      final s = decodeSetup(saved((j) => j['mode'] = 'chaos'));

      expect(s.mode, GameMode.turnBased);
      expect(s.names, ['Alex', 'Sam', 'Kim']);
      expect(s.length, GameLength.full);
      expect(s.difficulty, Difficulty.advanced);
    });

    test('"rush" → turnBased: not playable in v1', () {
      final s = decodeSetup(saved((j) => j['mode'] = 'rush'));

      expect(s.mode, GameMode.turnBased);
      expect(s.names, ['Alex', 'Sam', 'Kim']);
      expect(s.length, GameLength.full);
      expect(s.difficulty, Difficulty.advanced);
    });

    test('unknown length → quickplay', () {
      final s = decodeSetup(saved((j) => j['length'] = 'marathon'));

      expect(s.length, GameLength.quickplay);
      expect(s.names, ['Alex', 'Sam', 'Kim']);
      expect(s.difficulty, Difficulty.advanced);
    });

    test('unknown difficulty → beginner', () {
      final s = decodeSetup(saved((j) => j['difficulty'] = 'pro'));

      expect(s.difficulty, Difficulty.beginner);
      expect(s.names, ['Alex', 'Sam', 'Kim']);
      expect(s.length, GameLength.full);
    });

    test('a missing or non-text field → its default', () {
      final s = decodeSetup(
        saved((j) {
          j.remove('length');
          j['difficulty'] = 2;
        }),
      );

      expect(s.length, GameLength.quickplay);
      expect(s.difficulty, Difficulty.beginner);
      expect(s.names, ['Alex', 'Sam', 'Kim']);
    });
  });

  group('decode: bad names → 2 blank names, the rest kept (M4)', () {
    void expectBlankNames(String source) {
      final s = decodeSetup(source);
      expect(s.names, ['', '']);
      expect(s.length, GameLength.full);
      expect(s.difficulty, Difficulty.advanced);
    }

    test('names not a list', () {
      expectBlankNames(saved((j) => j['names'] = 'Alex'));
    });

    test('names not all text', () {
      expectBlankNames(saved((j) => j['names'] = ['Alex', 3]));
    });

    test('names missing', () {
      expectBlankNames(saved((j) => j.remove('names')));
    });

    test('a count below the mode\'s limits (P1)', () {
      expectBlankNames(saved((j) => j['names'] = ['Alex']));
    });

    test('a count above the mode\'s limits (P1)', () {
      expectBlankNames(saved((j) => j['names'] = List.filled(9, '')));
    });

    test('a name over 12 characters', () {
      expectBlankNames(saved((j) => j['names'] = ['Alex', 'A' * 13]));
    });

    test('12 characters plus spaces is fine: measured trimmed, like P3a', () {
      final s = decodeSetup(saved((j) => j['names'] = ['  ${'A' * 12}  ', '']));
      expect(s.names, ['  ${'A' * 12}  ', '']);
    });
  });

  group('decode: everything falls back (M4)', () {
    test('not JSON', () => expectDefaults(decodeSetup('{oops')));

    test('JSON but not an object', () => expectDefaults(decodeSetup('[]')));

    test('version missing', () {
      expectDefaults(decodeSetup(saved((j) => j.remove('version'))));
    });

    test('unknown version', () {
      expectDefaults(decodeSetup(saved((j) => j['version'] = 2)));
    });
  });
}
