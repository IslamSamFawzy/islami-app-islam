# R8 optimized resource shrinking (1.1.1)

Play's recommended action for 1.1.0 (3): "Optimized resource shrinking isn't
enabled; upgrade AGP to 9.0+". We build with AGP 8.11.1, and `minify` and
`shrinkResources` are already on.

## AGP 8.11.1 doesn't have the property

[Enable app optimization with R8](https://developer.android.com/build/shrink-code)
says:

> "The 8.12.0 version of AGP introduces optimized resource shrinking, which
> aims to integrate resource and code optimization to create even smaller and
> faster apps."
>
> "To enable the new optimized resource shrinking pipeline for AGP 8.12 or
> 8.13, add the following to your project's `gradle.properties` file:
> `android.r8.optimizedResourceShrinking=true`"
>
> "If you are using AGP 9.0.0 or a newer version, you don't need to set
> `android.r8.optimizedResourceShrinking=true`. Optimized resource shrinking is
> automatically applied when `isShrinkResources = true` is enabled in your build
> configuration."

The [AGP 9.0 release notes](https://developer.android.com/build/releases/agp-9-0-0-release-notes)
list it among the changed defaults: "`android.r8.optimizedResourceShrinking` …
`false` → `true`".

We checked the AGP jars' option tables (`BooleanOption`) ourselves:

- 8.10.1 and 8.11.1 don't contain `android.r8.optimizedResourceShrinking`.
- 8.12.0 adds it as experimental.
- 8.11.1 has only an undocumented experimental `android.r8.optimizedShrinking`.

On 8.11.1 the property would do nothing, so it isn't set. We don't enable the
undocumented flag for a production build.

## What it would give

| AAB | Bytes |
|---|---|
| 1.1.0 (3), on Play | 52,266,967 |
| 1.1.1 code, AGP 8.11.1 (what ships) | 52,264,550 |
| 1.1.1 code, AGP 8.13.1 + `android.r8.optimizedResourceShrinking=true` (experiment, not kept) | 51,925,811 (−338,739, −0.65%) |

All three are signed release bundles with the same R8 rules. The experiment
used emulator-only build numbers and was reverted.

## AGP 9 and our Flutter

We're on Flutter 3.41.7. It doesn't officially support AGP 9:

- 3.41's tooling still templates AGP 8.11.1 (`templateAndroidGradlePluginVersion`).
- While 3.41 was current, the Flutter migration guide said: "Please **do not**
  update your Flutter app for Android to AGP 9" and "Flutter apps using plugins
  are currently incompatible with AGP 9".
- Later releases change this:
  [migrate-to-built-in-kotlin](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin)
  says "Flutter 3.44 added temporary support for the legacy KGP in AGP 9 and
  later", and 3.47 added built-in Kotlin.
- [android-build-tool-minimum-versions](https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions)
  says "Flutter 3.50 requires Android Gradle Plugin 9.1.1 … Android Gradle
  Plugin 10 isn't supported."

So the routes are:

1. AGP 8.12/8.13 plus the property on the current Flutter. 8.13.1 built here
   without changes to the app, but that build wasn't installed or walked
   through, and it would need its own walkthrough.
2. A Flutter upgrade to 3.44 or later, then AGP 9.

Both are owner decisions. Neither is in 1.1.1.

Decision (2026-12-11): deferred until we upgrade Flutter to 3.44+; then AGP and the flag go in together, with a full release walkthrough.

## Release walkthrough (1.1.1 code, release build, Android 16 emulator)

Release APK, R8 as shipped, build 4005 (emulator only). Screenshots are in
`walkthrough-1.1.1/`.

| Check | Result |
|---|---|
| Radio stream | Plays (AudioFlinger track active, frames advancing) |
| Reciter stream (Al-Fatiha) | Plays |
| Download, then airplane mode, offline playback | Downloads (367 KB); plays offline from Downloads |
| Downloads screen | Lists the sura and total; the "delete all" dialog opens centred; cancel keeps the file; the per-sura bin deletes it |
| Prayer times offline (cold start, airplane mode) | "Offline — showing saved data", times shown |
| Adhan settings | Opens; alarms registered at the displayed times (Asr 14:37, Maghrib 16:56, Isha 18:19) |
| Adhan firing | With exact alarms allowed, clock set to 14:36:30: Asr fired at 14:37:02 offline. Foreground `AdhanService`, "حان وقت صلاة العصر" notification, alarm-usage audio. "إيقاف" stops it. |
| Qibla | Compass and distance (19° N, 13,203 km) |
| Hadith loop | Back from the first hadith wraps to the last (49 → 50 hadiths) |
| Mushaf | Pages 1, 293 and 604; Go to → Page; resume reopens page 604 after a force-stop |
| Salah tab | Animates; rakʿah table |
| About the Quran text | Opens from the reader |

Logcat over the whole run shows no crashes, `ClassNotFound`, `NoSuchMethod`,
`MissingPlugin` or Flutter errors, so no keep rules were added.

The emulator was put back afterwards: automatic time on, network on, exact
alarms back to default.
