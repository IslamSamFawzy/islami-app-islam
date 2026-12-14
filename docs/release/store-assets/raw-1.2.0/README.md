# Raw store screenshots, 1.2.0

These are raw, unframed screenshots and logo files for the new Google Play
listing. They were taken on 14 December 2026.

## How they were taken

- **Device:** Android 16 emulator (Pixel 9 Pro XL image), 1344x2992 at
  480 dpi, portrait, full screen including the status bar. Lossless PNG
  from `screencap`, at native resolution and not scaled.
- **Build:** release build of 1.2.0 (versionCode 4011, emulator only, never
  uploaded). Its code is the same as 1.2.0 (5). The newer commits after
  it changed docs only. It is a release build, so there is no debug banner.
- **Status bar:** System UI demo mode set the clock to 12:00, battery full and
  not charging, Wi-Fi full, and no notification icons.
  - The emulator's own mobile icon showed "3G" with partial bars, and demo
    mode can't override it on this image.
  - So airplane mode was on with Wi-Fi back on. The status bar shows Wi-Fi
    and battery only.
- **App state:**
  - Location: Cairo (30.0444, 31.2357), time zone Africa/Cairo.
  - The adhan is on for all five prayers.
  - Five suras by Maher Al-Muaiqly are downloaded. The app's Mishary
    Alafasy entry has only a few suras, so he wasn't used.
  - The app's single dark theme. Arabic content is as shipped.
- **Clock:** the emulator's clock was set to 12:00 so the prayer countdown
  matches the status bar. For 04, it was set just before Asr (2:38 PM) so the
  adhan fired. Automatic time was restored afterwards.
- **Nothing personal is shown.** These are system items, not anyone's data:
  the emulator's default wallpaper, the "Demo SSID" Wi-Fi network, and the
  generic user avatar on the lock screen.

## Screenshots (1344x2992)

| File | What it shows |
| --- | --- |
| `02-mushaf.png` | Mushaf page 293: the end of al-Isra, the al-Kahf sura header, the basmala and al-Kahf 1–4. A full page with juz/hizb labels and the page number. Page 2 was also tried, but its seven lines leave the top third empty, so 293 is the nicer page |
| `03-prayer-times.png` | Time tab, Cairo, Monday 14 Dec 2026 / 5 Rajab 1448: Dhuhr 11:50, **Asr 2:38** (centred), Maghrib 4:57, and "Next Pray - 02:37" counting down (12:00 → Asr) |
| `04-adhan-lock.png` | The Asr adhan's notification "الأذان — حان وقت صلاة العصر" expanded with its **إيقاف** (Stop) button. This is the notification shade pulled down over the lock screen (see the notes) |
| `04b-adhan-lock-screen.png` | The same adhan on the lock screen itself: clock 2:39, Mon Dec 14, and the collapsed notification |
| `05-player.png` | Full player: سورة الملك, ماهر المعيقلي, seek bar at about half (4:02 / 8:26), playing, with the queue below |
| `05b-media-notification.png` | Notification shade: the media controls for سورة الملك / ماهر المعيقلي, mid-way, and no other notifications |
| `06-azkar.png` | Morning azkar: the Hisn al-Muslim preface, then Ayat al-Kursi with its فضله (virtue) and التخريج (reference) |
| `07-qibla.png` | Qibla compass from Cairo: 136° SE, 1,289 km to Mecca. **Not aligned** (see the notes) |
| `08-prayer-guide.png` | Salah guide, step 4 of 10, الركوع, caught at full bow mid-animation, with what to say and its hadith evidence |
| `09-quran-list.png` | Quran tab: Most Recently (Al-Kahf, Al-Isra) and the start of the sura list |
| `10-downloads.png` | Downloads: 21 MB, Maher Al-Muaiqly with Ya-Sin, Al-Mulk, Al-Ikhlas, Al-Falaq and An-Nas |

## Logo files

| File | Size | What it is |
| --- | --- | --- |
| `mosque-mark-1024.png` | 1024x1024, transparent | The mosque and crescent mark. A byte-for-byte copy of `assets/icon/ic_launcher_foreground.png`. The mark spans 593 px in the middle, with the adaptive-icon safe margin around it |
| `mosque-mark-trimmed.png` | 593x593, transparent | The same mark cropped to its edges, at original pixel size and not upscaled |
| `app-icon-512.png` | 512x512, opaque | The app icon: `assets/icon/ic_launcher.png` placed on its black launcher background (`#000000`) and scaled to 512 px |

`colors.md` lists the app's colours (AppColors) and fonts.

## Notes

- **Qibla heading.** The emulator's compass reads heading 0° (north). Its
  virtual sensors can only be changed through the emulator's console or the
  Extended Controls window, neither of which was available here. So the
  needle points to 136° instead of straight up, and the app's "aligned"
  state isn't shown.
  - To retake it aligned: in Extended Controls > Virtual sensors, turn the
    device until the app shows the Qibla straight ahead.
- **Lock screen.** On this Pixel image, a notification on the lock screen
  can't be expanded in place: tapping its arrow opens the shade over the
  lock screen. That is why there are two files:
  - 04 shows the Stop button;
  - 04b shows the lock screen itself.
  - 04b's top-left label reads "Airplane mode", because airplane mode was
    hiding the mobile icon. Crop it or cover it.
- **Status bar.** The demo clock reads 12:00 on every in-app shot. The
  lock-screen clock in 04b shows the real (moved) time, 2:39, just after
  Asr.
- **Transparency.** The screenshots are RGBA PNGs with every pixel opaque.
  Play's own screenshot slots want 24-bit PNG or JPEG, so export the framed
  versions without alpha.
