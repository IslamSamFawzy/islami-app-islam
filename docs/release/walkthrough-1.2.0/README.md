# 1.2.0 (5) release-build walkthrough

Galaxy S24 Ultra (SM-S928B), 13 December 2026, release build of 1.2.0 (5)
signed with the upload key. The Play-installed 1.1.1 (4) is signed with the
Play app-signing key, so this build could not be installed over it. It ran
alongside it as `com.thecofounderstudio.islami.test` (a temporary
`applicationIdSuffix`, not committed). That copy started from a fresh
install, so the onboarding shows.

The adhan shots and the FGS video come from the same build with one more
temporary change: it scheduled one test adhan 50–75 s after the Time tab
opened. The phone's clock was not touched.

Notification and lock-screen shots are cropped to the app's own cards.

| Shot | What it shows |
| --- | --- |
| 01–02 | First run, home |
| 03–04 | Mushaf pages 405 (the page with the widest gaps before 1.2.0) and 50: full lines, small gaps |
| 05 | Prayer times. "Next Pray - 00:00" after Isha is older than this release (see below) |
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

## Older than this release

After Isha, the Time tab shows "Next Pray - 00:00" instead of counting down
to tomorrow's Fajr. `TimeBloc` only searches today's times. Nothing in 1.2.0
touches this.
