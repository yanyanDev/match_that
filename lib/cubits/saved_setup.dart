/// The last setup as JSON, for storing on the device (spec §4e M1, M4).
///
/// Pure functions: no storage, no Flutter. The storage (M6) calls them.
library;

import 'dart:convert';

import '../engine/game_config.dart';
import '../engine/players.dart';
import '../engine/trick.dart';
import 'setup_cubit.dart';

/// The format version written into every saved setup (M1). A value with any
/// other version (or none) is ignored and the defaults are used (M4).
const setupFormatVersion = 1;

/// The modes a saved setup may load as. Only turn-based is playable in v1,
/// so any other mode (Rush included) counts as unknown: a saved Rush would
/// cap the stepper at 4 with no Mode row to undo it. Step 12 widens this
/// when Rush ships.
const _playableModes = [GameMode.turnBased];

/// The setup as one JSON value (M1): mode, length, difficulty and the names
/// as typed, one per seat. Enums are stored by name. Colors aren't saved:
/// they follow the seat (P3b).
String encodeSetup(SetupState setup) => jsonEncode({
  'version': setupFormatVersion,
  'mode': setup.mode.name,
  'length': setup.length.name,
  'difficulty': setup.difficulty.name,
  'names': setup.names,
});

/// The setup stored in [source]. Never throws (M4):
/// - not JSON, not a JSON object, or a missing or unknown version → all
///   defaults;
/// - an unknown mode, length or difficulty → that field's default;
/// - names that aren't a list of text, a count outside the mode's limits
///   (P1) or a name over [maxNameLength] → 2 blank names.
///
/// The names then go through the usual checks (A4), like typed ones.
SetupState decodeSetup(String source) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException {
    return SetupState.initial();
  }
  if (json is! Map<String, Object?> || json['version'] != setupFormatVersion) {
    return SetupState.initial();
  }

  final mode = _byName(_playableModes, json['mode']) ?? GameMode.turnBased;
  return SetupState(
    mode: mode,
    names: _names(json['names'], mode) ?? const ['', ''],
    length: _byName(GameLength.values, json['length']) ?? GameLength.quickplay,
    difficulty:
        _byName(Difficulty.values, json['difficulty']) ?? Difficulty.beginner,
  );
}

/// The value in [values] called [name], or `null` if there's none (also when
/// [name] isn't text).
T? _byName<T extends Enum>(List<T> values, Object? name) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}

/// The saved names, or `null` if they can't be used in [mode].
List<String>? _names(Object? names, GameMode mode) {
  if (names is! List || names.any((name) => name is! String)) return null;
  final typed = names.cast<String>();
  if (!mode.allows(typed.length)) return null;
  // Measured like buildPlayers (P3a): trimmed, in code points.
  if (typed.any((name) => name.trim().runes.length > maxNameLength)) {
    return null;
  }
  return typed;
}
