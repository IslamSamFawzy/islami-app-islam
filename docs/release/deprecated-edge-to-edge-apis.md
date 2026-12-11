# Deprecated edge-to-edge APIs (Play, 1.1.0)

Play's recommended action for 1.1.0 (3): the app uses
`Window.setStatusBarColor`, `setNavigationBarColor` and
`setNavigationBarDividerColor`, deprecated in Android 15, "starting in
`io.flutter.plugin.platform`" and at one obfuscated location, `B.f.t`.

## Where the calls are

**`B.f.t`.** From the 1.1.0 (3) R8 mapping (`pg_map_id 5da5303`, the file
uploaded with that build):

```
androidx.core.view.DisplayCutoutCompat$$ExternalSyntheticApiModelOutline0 -> B.f:
    void ...ExternalSyntheticApiModelOutline0.m(android.view.Window,int) -> t
```

This is not code from androidx. It is an outline R8 synthesised for an API newer
than minSdk 24, filed under the first class that needed one. The 1.1.0 dex
shows its body and its only caller:

- `B.f.t` is `invoke-virtual Window.setNavigationBarDividerColor(I)V`.
- It is called once, from `io.flutter.plugin.platform.e`, which the mapping
  names `io.flutter.plugin.platform.PlatformPlugin`.

So both locations Play lists are Flutter's `PlatformPlugin`.

**Flutter 3.41.7's embedding** (`flutter.jar`, disassembled) has two places:

| Class.method | Calls | When |
|---|---|---|
| `PlatformPlugin.setSystemChromeSystemUIOverlayStyle` | `setStatusBarColor`, `setNavigationBarColor`, `setNavigationBarDividerColor` (API 28+, so R8 outlines it: `B.f.t`) | Each one only if the style sent from Dart carries that colour (null-checked) |
| `FlutterActivity.configureStatusBarForFullscreenFlutterExperience` | `setStatusBarColor(0x40000000)` | Every activity start, below Android 15 |

## What we changed

`lib/` never set a `SystemUiOverlayStyle`, `AnnotatedRegion` or
`setSystemUIOverlayStyle` itself. The colour came from Flutter's `AppBar`. Its
default style sets `statusBarColor` (transparent under Material 3), so every
screen with an AppBar made the engine call `setStatusBarColor`.

The app now has one colourless style (`AppSystemUi.style`: icon brightness and
contrast flags only). It is applied around the whole app and through
`AppBarTheme.systemOverlayStyle`. `test/core/theme/theme_manager_test.dart`
checks both. With that style, `PlatformPlugin` makes none of the three calls at
runtime. The bars are transparent through `NormalTheme` in `styles.xml`
instead.

## Can the warning be removed from our side?

No. Play reports the call sites in the shipped code, not the calls that run.
Both methods above sit in the Flutter engine's embedding. Every Flutter app
contains them, and R8 keeps them because the platform channel can reach them.
They will still be in the 1.1.1 dex. Only the obfuscated name of the outline
may change.

Upstream status:

- Flutter treats the warning as harmless.
  [flutter/flutter#169810](https://github.com/flutter/flutter/issues/169810)
  was closed with "This warning will not impact users".
- Flutter 3.44 and later wrap `PlatformPlugin`'s three calls in
  `SDK_INT < 35` checks (#180061). The calls remain in the code, so Play's scan
  will most likely still report them. That is an inference: no source says the
  warning disappears on any Flutter version.

Removing them would mean patching the engine, which we don't do. Upgrading
Flutter is a separate decision.
