# 1.2.0 (5) release-build walkthrough

Galaxy S24 Ultra (SM-S928B), 13 December 2026, release build of 1.2.0 (5)
signed with the upload key. The Play-installed 1.1.1 (4) is signed with the
Play app-signing key, so this build could not be installed over it. It ran
alongside it as `com.thecofounderstudio.islami.test` (a temporary
`applicationIdSuffix`, not committed). That copy started from a fresh
install, so the onboarding shows.

The adhan shots come from the same build with one more temporary change:
it scheduled one test adhan 50–75 s after the Time tab opened. The phone's
clock was not touched. (A declaration video recorded on the phone with it
was later replaced by the emulator take and removed from the history.)

Notification and lock-screen shots are cropped to the app's own cards.

| Shot | What it shows |
| --- | --- |
| 01–02 | First run, home |
| 03–04 | Mushaf pages 405 (the page with the widest gaps before 1.2.0) and 50: full lines, small gaps |
| 05 | Prayer times. The "Next Pray - 00:00" shown after Isha is fixed in the follow-up (shots 29-32) |
| 06–08 | Morning and evening azkar from Hisn al-Muslim, with virtue and source |
| 09–10 | Radio and a reciter's suras |
| 11–12 | A sura streaming: the mini-player and the full player with its queue |
| 13 | The media notification: seek bar, Stop, previous, pause, next |
| 14 | The same controls from the status-bar media chip |
| 15 | The adhan has started: the Quran is paused (Play shows), and the adhan notification has Stop (إيقاف) |
| 16–17 | The adhan on the lock screen, in full; Stop works without unlocking |
| 18–24 | Airplane mode: a sura that is not downloaded says so; a downloaded one plays from the file; prayer times, azkar and the Mushaf all open from saved data |
| 25 | After Stop, the system's "Play last song" brings back the same sura at the same place |
| 26 | The app opened after Android started it with no screen (a headset's Play after its process had been killed): it opens, and the sura is playing |

## Checked on the device

- Background play and the notification: a sura keeps playing on the home
  screen. The headset button pauses and plays. Next skips. Previous restarts
  the sura, then goes back one when pressed within 3 s. Stop removes the
  notification and ends the foreground service.
- The adhan wins:
  - When the adhan starts, the Quran pauses.
  - While it sounds, Play is refused from the media panel and from a headset.
  - When the adhan is stopped, or ends by itself after 3 min 25 s, the Quran
    resumes on its own.
- Offline (airplane mode): as in shots 18–24.
- Fixed during this walkthrough (separate commits):
  - The system's resume card and a headset's Play after Stop did nothing.
  - An app started with no screen hung before its first frame, and opening it
    then gave an ANR.

## Follow-up (emulator)

These shots cover the parts that changed after the first 1.2.0 (5) build.
They were taken on 13 December 2026 on the Android 16 emulator (Pixel 9 Pro
XL image, 1344x2992), from a release build of the same code. That build
(versionCode 4010) is for the emulator only and is never uploaded.

For shots 30-32, the emulator's clock was moved, and airplane mode was used
for 31. Both were restored afterwards. Shots 33-35 were taken while
rehearsing the declaration video, with the clock moved in the same way. No
physical device was used.

| Shot | What it shows |
| --- | --- |
| 27-28 | Mushaf pages 405 and 50: words one natural space apart, each full line fitted to the width as a whole (`docs/quran/spacing/`) |
| 29 | 23:45, after Isha: "Next Pray - 05:24", counting down to tomorrow's Fajr (05:10). Tomorrow's Fajr adhan is armed (`dumpsys alarm`: 2026-12-14 05:10) |
| 30 | 00:05, just after midnight: "Next Pray - 05:04". The Fajr alarm is still armed for 05:10 |
| 31 | 31 December, 21:30, offline, with January not downloaded: "Next Pray - Fajr", with no time made up and no 00:00 |
| 32 | The same evening online: January is fetched, "Next Pray - 07:46" counts down to 1 January's Fajr (05:18), and that adhan is armed |
| 33 | The Fajr adhan has started while a sura plays: the sura pauses (Play shows), and the adhan notification has إيقاف |
| 34 | After إيقاف, the adhan ends and the sura resumes by itself (Pause shows) |
| 35 | Stop on the media controls: playback and its controls end |
| 36 | The end of the morning azkar: «وقف لله تعالى», the book, its author and edition, and the chapter (the evening list ends the same way) |
| 37 | "About the texts" (formerly "About the Quran text"): the Quran credits, then Hisn al-Muslim with «وقف لله تعالى» |

The declaration video (`docs/release/fgs-video/islami-fgs-mediaplayback-1.2.0.mp4`)
shows 33-35 in one 75 s take; see `docs/release/foreground-service.md`.
