# Foreground service declaration (draft)

Play asks every app that declares a foreground service type to justify it in
the console, and for `mediaPlayback` it asks for a short screen recording.

## 1.2.0 (5): two services of type mediaPlayback

1.2.0 adds background Quran playback, so the app now runs two foreground
services, both of type `mediaPlayback`:

1. `AdhanService` (the app's own), as before: plays the adhan at a prayer
   time the user switched on, with a notification that has **Stop**.
2. `com.ryanheise.audioservice.AudioService` (the audio_service library):
   plays the Quran recitation or Quran radio the user started in the app,
   while the app is in the background or the screen is locked, with a media
   notification (previous / play-pause / next / stop) and lock-screen
   controls. It leaves the foreground as soon as playback is paused, and
   stops with the notification's Stop or at the end of the queue.

The adhan always takes precedence: it pauses the recitation, which resumes
after it.

### Declaration text for 1.2.0 (Play Console → App content → Foreground service permissions)

> Islami is a prayer-times and Quran app. It uses foreground services of type
> mediaPlayback for two user-facing audio features:
>
> 1. Adhan: when a prayer time the user has switched on arrives, the app plays
>    the adhan (the call to prayer, two to three minutes of audio), including
>    when the app is closed. The notification names the prayer and has a Stop
>    button that ends the audio and the service. Users switch each prayer, or
>    all of them, off in the app's settings.
> 2. Quran recitation and Quran radio: when the user presses play on a sura or
>    a radio station, playback continues while the app is in the background
>    or the screen is locked, as in any audio player. A media notification and
>    the lock screen show what is playing with play/pause, previous, next and
>    Stop; Stop ends the audio and the service, and pausing takes the service
>    out of the foreground.
>
> Both start only from the user's own action (switching the adhan on, or
> pressing play) and do nothing but play audio to the user. If the adhan
> starts during a recitation, the recitation pauses and resumes when the
> adhan ends.

### Recording (1.2.0, versionCode 5)

`fgs-video/islami-fgs-mediaplayback-1.2.0.mp4`:
- One continuous take with no cuts: 4 min 31 s, 720x1560, H.264, 31.6 MB.
- Recorded on a Galaxy S24 Ultra (Android 17) from a release build of
  1.2.0 (5), signed with the upload key.

That build differed in two temporary ways, neither committed:
- It ran under the package id `com.thecofounderstudio.islami.test`, next to
  the Play-installed app.
- It scheduled one test adhan 50 s after the Time tab opened.

The phone's clock was not changed. Exact alarms were allowed for the test
package.

The notification shade never opens in the take, so no other app's
notification shows. The media controls come from the status-bar media chip.
The system log showed no other app posting a notification during the take.

Times are the phone's clock, shown in the status bar:

| Clock | What it shows |
|---|---|
| 10:42 | The app opens; Time tab |
| 10:42–10:43 | Radio → Reciters → a reciter → Al-Ma'idah plays; the mini-player, then the full player with its queue |
| 10:43 | Home: the recitation keeps playing. The status-bar chip opens the media controls (seek bar, Stop, previous, pause, next) |
| 10:43:28 | The adhan starts: its notification posts, and the recitation pauses |
| 10:43 | Media controls again: paused. Play is pressed and refused, because the adhan is playing |
| 10:43–10:46 | Home screen while the adhan plays (3 min 25 s) |
| 10:46:53 | The adhan ends, and the recitation resumes by itself |
| 10:47 | Media controls: playing. Stop is pressed: playback, the notification and the service end |

`adb screenrecord` records no audio. During the take:
- The media session reported PLAYING until the adhan started, PAUSED while
  it played (including after the refused Play), PLAYING when it ended, and
  NONE after Stop.
- `dumpsys activity services` showed `AdhanService` running from 22:43:28
  to 22:46:53.

The same build, on the same phone, also showed the adhan on the lock screen
in full, with Stop working without unlocking. Stills are in
`walkthrough-1.2.0/`, shots 13–17.

## What the service does (1.0–1.1.1: AdhanService only)

`AdhanService` (`android/app/src/main/kotlin/.../AdhanService.kt`) plays the
adhan — a two to three minute recitation — at a prayer time, from
`res/raw/adhan.mp3` (or `adhan_fajr.mp3` for Fajr). It is started by an exact
alarm set by the app, shows an ongoing notification for as long as it plays,
with a **Stop** action, and stops itself when the recitation ends.

## Suggested justification text

> The app is a prayer-times app. When a prayer time arrives it plays the adhan
> (the call to prayer) — an audio recitation of two to three minutes — which is
> the core function users install it for. Playback starts at a time the user
> has scheduled by switching that prayer on in the app's settings, and
> continues while the app is in the background or closed, so a foreground
> service of type mediaPlayback is required. The notification it posts shows
> which prayer it is and offers Stop, which ends both the audio and the
> service. Users can switch individual prayers, or all of them, off at any
> time in the app's settings screen.

## Why `mediaPlayback` is the right type

The service does one thing: play an audio file to the user, with a
notification that can stop it. It is not doing data sync, location work or
anything else in the background.

## The screen recording Play asks for

Record one pass, about 30-45 seconds, no narration needed:

1. Open the app and go to the **Time** tab, so the prayer times are visible.
2. Tap the **gear** and show the **Adhan notifications** master switch on, and
   the per-prayer switches — this is the user enabling it.
3. Go back to the Time tab. (For the recording, set one prayer a minute or two
   ahead — either by changing the device clock, or by recording at a real
   prayer time.)
4. Let the adhan fire with the app in the background or the screen locked, so
   the notification appears and the adhan is audible.
5. Tap **Stop** on the notification and show that the audio ends.

That covers what Play looks for: the user turning it on, the service running
with its notification, and the user being able to stop it.

## Recording (1.1.1, versionCode 4)

`fgs-video/islami-fgs-mediaplayback.mp4`: one continuous take, 40 s,
1080x2404, no cuts. Recorded on the Android 16 emulator from the 1.1.1 (4)
bundle itself (universal APK built from the signed AAB with bundletool, upload
key). The clock was set to just before Isha (18:19) and exact alarms were
allowed for the take.

| Video | What it shows |
|---|---|
| 0-4 s | Time tab, Isha next, volume icon crossed out (adhan off) |
| 4-11 s | Gear → Settings; the Adhan notifications switch turned on, per-prayer switches on |
| 11-15 s | Back on the Time tab (volume icon on), then Home |
| 15-26 s | Home screen until 18:19 |
| 26-36 s | Shade open; "الأذان / حان وقت صلاة العشاء" with "إيقاف" posts and stays while the adhan plays |
| 36-40 s | "إيقاف" tapped: notification gone ("No notifications"), shade closed |

`adb screenrecord` records no audio. During the take, `dumpsys audio` showed
the service's `MediaPlayer` (`USAGE_ALARM`) in `state:started` from 18:19:03
until the Stop tap at 18:19:13, and gone after it. In a rehearsal run with the
same build, `dumpsys activity services` showed `AdhanService` as a foreground
service of type `mediaPlayback` (`types=0x00000002`) while it played, and gone
after Stop. Stills: `01-time-tab.png`, `02-adhan-enabled.png`,
`03-adhan-playing-notification.png`, `04-after-stop.png`.
