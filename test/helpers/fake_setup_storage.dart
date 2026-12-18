import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/cubits/setup_storage.dart';

/// A [SetupStorage] kept in memory. No plugin: tests read [saves] to see
/// what was saved, and pass [saved] to start from a stored setup.
class FakeSetupStorage implements SetupStorage {
  FakeSetupStorage({this.saved});

  /// What [load] returns; `null` = nothing stored (the defaults).
  SetupState? saved;

  /// Every setup passed to [save], oldest first.
  final List<SetupState> saves = [];

  @override
  Future<SetupState> load() async => saved ?? SetupState.initial();

  @override
  Future<void> save(SetupState setup) async {
    saves.add(setup);
    saved = setup;
  }
}
