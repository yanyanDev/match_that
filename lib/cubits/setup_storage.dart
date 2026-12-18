/// Keeping the last setup on the device (spec §4e M1, M3, M5, M6).
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'saved_setup.dart';
import 'setup_cubit.dart';

/// Loads and saves the last setup. Injectable, so Cubit and widget tests use
/// an in-memory fake (M6), like the wakelock (L4).
abstract interface class SetupStorage {
  /// The saved setup, or the defaults when there's none or it can't be read
  /// (M3, M4, M5). Never throws.
  Future<SetupState> load();

  /// Keeps [setup] for the next launch. A failure is ignored (M5).
  Future<void> save(SetupState setup);
}

/// The real storage: one JSON value in shared_preferences (M1). On web the
/// plugin uses the browser's local storage (M6).
///
/// Storage errors never block play (M5): they're logged in debug builds so
/// they aren't silently lost while developing, then ignored.
class PrefsSetupStorage implements SetupStorage {
  /// `prefs:` opens the store; tests pass one that throws. (A private
  /// named parameter: callers write `prefs:`, the field stays private.)
  const PrefsSetupStorage({this._prefs = SharedPreferences.getInstance});

  /// The key the setup is stored under (M1).
  static const key = 'last_setup';

  final Future<SharedPreferences> Function() _prefs;

  @override
  Future<SetupState> load() async {
    try {
      final source = (await _prefs()).getString(key);
      // Nothing saved yet: first launch (M3).
      if (source == null) return SetupState.initial();
      return decodeSetup(source);
    } catch (error) {
      // Includes a value of the wrong type: getString throws on it.
      if (kDebugMode) debugPrint('Loading the last setup failed: $error');
      return SetupState.initial();
    }
  }

  @override
  Future<void> save(SetupState setup) async {
    try {
      await (await _prefs()).setString(key, encodeSetup(setup));
    } catch (error) {
      if (kDebugMode) debugPrint('Saving the setup failed: $error');
    }
  }
}
