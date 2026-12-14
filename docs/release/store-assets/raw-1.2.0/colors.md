# Islami: colours and fonts

The colours come from `lib/core/theme/app_colors.dart`, and the theme from
`lib/core/theme/theme_manager.dart`. The app has one theme, and it is dark.
Every screen colour in the app comes from this list.

## Colours

| Name (AppColors) | Hex | Where it is used |
| --- | --- | --- |
| `primaryColor` (gold) | `#E2BE7F` | Brand gold: titles, icons, the bottom tab bar, the gold cards (azkar, reciters, downloads), the Mushaf text and borders |
| `backgroundColor` (dark) | `#202020` | Screen background behind the photos, and the text on gold |
| `titleTextColor` | `#202020` | Text and icons on gold (tab bar labels, gold pills) |
| `textColor` (cream) | `#FEFFE8` | Body text on dark |
| `white` | `#FFFFFF` | Icons inside the dark tab pill |
| `cardGradientTop` | `#262019` | Dark cards (Azkar, Qibla), gradient from the top… |
| `cardGradientBottom` | `#0A0806` | …to the bottom |
| `pillSelectedTop` | `#5A4F3D` | Selected prayer pill on the Pray Time card: top… |
| `pillSelectedMiddle` | `#262019` | …middle… |
| `pillSelectedBottom` | `#060504` | …bottom |
| `pillTop` | `#2A2218` | The other prayer pills: top… |
| `pillBottom` | `#0A0805` | …bottom |

The launcher icon's background is `#000000`
(`android/app/src/main/res/values/colors.xml`, `ic_launcher_background`).

The mosque mark itself is a gold gradient. These are colours sampled from
`mosque-mark-1024.png`, not values from the code:

| Part of the mark | Sampled |
| --- | --- |
| Minarets, upper | `#D7B582` |
| Dome | `#F3CB81` |
| Body | `#E2BD7F` (≈ `primaryColor`) |
| Crescent, bottom | `#FBD181` |

## Fonts

| Family (pubspec) | File | Used for |
| --- | --- | --- |
| `Janna` | `assets/fonts/janna-lt-Bold.ttf` (Janna LT Bold) | All interface text, Arabic and Latin (set on the theme) |
| `UthmanicHafs` | `assets/fonts/uthmanic_hafs_v20.ttf` (KFGQPC Uthmanic Script HAFS v2.0) | The Mushaf pages and the Quran text in the azkar |
| `SurahName` | `assets/fonts/surah-name-v4.ttf` (QUL) | The sura-name ligatures in the Mushaf's sura headers |

KFGQPC's licence forbids changing the Uthmanic Hafs font file, and
permission for the sura-name font is still pending with QUL. Both fonts can
appear in screenshots of the app, but don't use either one to set captions
in the store graphics. Use Janna, or another font you're licensed to use.
