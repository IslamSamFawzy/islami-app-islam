# Edge-to-edge (1.1.1)

Play's recommended action for 1.1.0 (3): "From Android 15, apps targeting SDK
35 will display edge-to-edge by default… handle insets." We target 36.

## What changed

- `lib/core/theme/app_system_ui.dart` (new): `AppSystemUi.enableEdgeToEdge()`
  (called in `main()` before the first frame) and one `SystemUiOverlayStyle`
  for the whole app: light status/navigation icons, no colours, the system's
  contrast scrim kept behind 3-button navigation.
- `lib/main.dart`: edge-to-edge mode, and the style applied once around the
  whole app (`MaterialApp.builder` → `AnnotatedRegion`).
- `android/app/src/main/res/values*/styles.xml` (`NormalTheme`): transparent
  status and navigation bars, set in the theme rather than through the
  deprecated `Window.set…Color` calls.
- `MainActivity.kt`: unchanged. `WindowCompat.setDecorFitsSystemWindows` isn't
  needed: Flutter's edge-to-edge mode sets the same layout on Android 10+, and
  Android 15+ enforces it. On Android 7–9 Flutter re-applies its own
  `setSystemUiVisibility` flags on every resume, so a call there would be
  undone; those versions keep stopping above the navigation bar, which the
  same insets handle.

## Screens fixed

| Screen | Problem (before) | Fix |
|---|---|---|
| Quran tab (and any screen without an AppBar) | Status-bar icons dark on the dark background on Android 15/16 (`before-api35-3btn-quran`, `before-api36-3btn-quran`) | App-wide light-icon style |
| Mushaf reader → Go to (keyboard up) | Sheet grew under the status bar; the clock sat on the Sura/Ayah tabs (`before-api36-gesture-goto-page-keyboard`, `before-api35-3btn-…`, `before-api34-3btn-…`) | `useSafeArea: true` on the sheet |
| Azkar | Last card under the gesture bar / navigation buttons (`before-api36-gesture-azkar-end`, `before-api36-3btn-azkar-end`, `before-api35-…-azkar-end`) | List padding adds the bottom inset |
| Hadith details | The scrolling text ran to the screen bottom, so a long hadith's last lines sat under the navigation bar (found reading the code; hadith 1 in the screenshots is short) | `SafeArea(top: false)` |
| About the Quran text | Same, for the last link when the text is longer than the screen (large font) | `SafeArea(top: false)` |

Checked and unchanged (already inset correctly): bottom navigation bar and all
six tabs, Mushaf reader (page number and juz/hizb margin clear of both bars),
Go to → Sura/Page, Settings (adhan), Downloads, Intro, and the keyboard on the
Quran and radio search fields (the screen resizes above it). Read in the code
and seen in the release walkthrough rather than screenshotted per device: Qibla
(its own `SafeArea`), the reciter list and Downloads list (`AppBackground`'s
`SafeArea`), the Downloads delete dialog (centred `AlertDialog`), SnackBars
(Scaffold insets them) and the Splash (full-bleed art, no text near the edges).

## Devices

Emulators only (`emulator-5554`), release build 4004 (emulator-only build
number; not for upload) against the 1.1.0 code at `cf87a66`:

| Android | Image | Gesture | 3-button |
|---|---|---|---|
| 16 (API 36) | Pixel 9 Pro XL, `google_apis_playstore` | before + after | before (3 screens) + after |
| 15 (API 35) | Pixel 8, `google_apis` | before + after | before + after |
| 14 (API 34) | Pixel 6, `google_apis` | after | before + after |

Android 14 isn't required by Play's warning. It's included because that is
where the explicit edge-to-edge mode changes behaviour (1.1.0 stopped above an
opaque black navigation bar there).

Landscape: the app locks itself to portrait (`main.dart`); asking the emulator
for landscape leaves it in portrait (`after-api36-gesture-landscape-request`).
Android 16 ignores that lock only on large screens (≥ 600dp), which these
phone emulators aren't.

Note on Android 15, 3-button navigation: the back/home/recents icons draw dim
grey over the app on that image, in 1.1.0 and in 1.1.1 alike (same pixels,
68/70/79), while WindowManager reports light icons (`appearance=0`). Android 16
draws them white.

File names: `<before|after>-api<level>-<gesture|3btn>-<screen>.jpg`.
