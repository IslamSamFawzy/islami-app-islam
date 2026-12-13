import 'dart:async';

import 'package:flutter/services.dart';

/// How the app sits under the status and navigation bars.
///
/// The app draws edge to edge on every Android version that allows it: behind
/// the status bar and the navigation bar, with each screen insetting its own
/// content (SafeArea, or the list padding). Android 15+ forces this for apps
/// targeting SDK 35; asking for it explicitly makes Android 10–14 match.
/// Flutter's edgeToEdge mode needs Android 10 (API 29); on 7–9 the app keeps
/// stopping above the navigation bar, which the same insets handle.
abstract class AppSystemUi {
  /// Light icons for the single dark theme.
  ///
  /// No colours: the bars are transparent through the Android theme
  /// (NormalTheme in res/values*/styles.xml), and a colour here would make the
  /// engine call Window.setStatusBarColor / setNavigationBarColor /
  /// setNavigationBarDividerColor, which Android 15 deprecates and ignores.
  /// The navigation bar keeps the system's contrast scrim, so the 3-button
  /// icons stay readable over the gold tab bar.
  static const SystemUiOverlayStyle style = SystemUiOverlayStyle(
    statusBarIconBrightness: Brightness.light,
    // iOS reads this one: the status bar sits over a dark background.
    statusBarBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: true,
  );

  static Future<void> enableEdgeToEdge() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  /// Portrait, edge to edge: asked of the activity at launch and again each
  /// time the app comes to the front.
  ///
  /// Never awaited. The media session can start the app with no activity (a
  /// headset's Play, the system's media card): Android then runs `main()`
  /// alone, the engine leaves these calls unanswered, and awaiting one would
  /// hold startup until the app is opened, and then for good (an ANR).
  static void apply() {
    unawaited(
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]),
    );
    unawaited(enableEdgeToEdge());
  }
}
