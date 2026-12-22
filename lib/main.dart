import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:match_that/cubits/setup_cubit.dart';
import 'package:match_that/cubits/setup_storage.dart';
import 'package:match_that/cubits/trick_library_loader.dart';
import 'package:match_that/screens/game/screen_wakelock.dart';
import 'package:match_that/screens/home_screen.dart';
import 'package:match_that/screens/library_error_screen.dart';
import 'package:match_that/ui/app_frame.dart';
import 'package:match_that/ui/app_theme.dart';

Future<void> main() async {
  debugPaintSizeEnabled =
      false; // to visualize widget layout; "false" to disable
  // Flutter's services (here: reading bundled assets) need the binding
  // before runApp has created it.
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only (D12). SystemChrome talks to the OS (Android/iOS) about
  // things outside Flutter's own drawing: orientation, status bar, etc.
  // The native configs (AndroidManifest, Info.plist) also say portrait, so
  // the app doesn't flash in landscape before this line runs.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Loaded once at app start (A3); the asset is small, so this takes ms.
  final library = await loadTrickLibrary();
  // The last played setup, loaded next to the library (M3). Never throws:
  // nothing saved or anything unreadable gives the defaults (M4, M5).
  const setupStorage = PrefsSetupStorage();
  final savedSetup = await setupStorage.load();
  runApp(
    MyApp(
      library: library,
      setupStorage: setupStorage,
      initialSetup: savedSetup,
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.library,
    this.wakelock = const PluginWakelock(),
    this.setupStorage = const PrefsSetupStorage(),
    this.initialSetup,
  });

  final TrickLibraryResult library;

  /// Keeps the screen awake on the Game page (L3). Tests pass a fake (L4).
  final ScreenWakelock wakelock;

  /// Where Start game saves the setup (M2). Tests pass a fake (M6).
  final SetupStorage setupStorage;

  /// The setup loaded at app start (M3); `null` = the defaults (A4).
  final SetupState? initialSetup;

  @override
  Widget build(BuildContext context) {
    // The SetupCubit is provided ABOVE MaterialApp. Every page pushed on the
    // Navigator (Setup, Names, Game) is a sibling under MaterialApp, not a
    // child of the page that pushed it, so this is the one spot all of them
    // can see. Created once per app run: the setup survives leaving Setup,
    // a game and New game (D14). It starts from the saved setup (M3).
    return BlocProvider(
      create: (_) => SetupCubit(initialSetup),
      // RepositoryProvider: like BlocProvider, but for any plain object. Up
      // here for the same reason: Setup and the Game page are pushed under
      // MaterialApp. MultiRepositoryProvider just nests them, without the
      // indentation.
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ScreenWakelock>.value(value: wakelock),
          RepositoryProvider<SetupStorage>.value(value: setupStorage),
        ],
        child: MaterialApp(
          // One theme for every screen: colors, fonts, AppBar (lib/ui/).
          theme: buildAppTheme(),
          // builder wraps the Navigator, so every page and dialog sits inside
          // the frame: the column on wide windows (W3) and the "turn your
          // phone upright" message on a phone on its side (W4).
          builder: (_, child) => AppFrame(child: child!),
          home: switch (library) {
            TrickLibraryLoaded(:final tricks) => HomeScreen(library: tricks),
            TrickLibraryFailed(:final errors) => LibraryErrorScreen(
              errors: errors,
            ),
          },
        ),
      ),
    );
  }
}
