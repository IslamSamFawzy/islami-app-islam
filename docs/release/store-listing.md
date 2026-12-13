# Store listing (draft)

> Draft for review. The Arabic is the one users of this app will read first;
> the English is for the store's default locale. Character counts are Play's
> limits: 30 for the name, 80 for the short description, 4000 for the full one.

## App name (≤30 characters)

* English: **Islami: Quran, Adhan & Qibla** (28)
* Arabic: **إسلامي: قرآن وأذان وقبلة** (24)

The launcher label on the phone stays `Islami` — Play's listing name and the
app's own label are separate, and the short one is what fits under the icon.

## Short description (≤80 characters)

* English: **Prayer times, adhan, Quran, azkar, tasbeh and qibla — works offline.** (67)
* Arabic: **مواقيت الصلاة والأذان، القرآن، الأذكار، السبحة والقبلة — يعمل بدون إنترنت.** (74)

## Full description

### English

Islami keeps the day's prayers, the Quran and the adhkar in one quiet place —
and almost all of it works with no connection at all.

**Prayer times and the adhan**
See today's schedule and the countdown to the next prayer. Choose which prayers
call the adhan — all five, or only the ones you want — and it sounds at the
right minute, with the full recitation, even when the app is closed. A month of
times is downloaded at once, so after the first run the schedule is there
offline.

**The Quran**
The Mushaf of Madinah as it is printed: the King Fahd Complex's Uthmani text
and font, on the same 604 pages of 15 lines, each line breaking at the same
word. Turn the pages, tap an ayah, go to any sura, juz, page or ayah, and pinch
to zoom — all offline. Search the suras in English or Arabic (type "بقره" or
"Baqarah" or just "2"), and recently read suras open where you stopped.

**Fifty hadiths**
Fifty hadiths in Arabic, each with the narration it comes from, one card at a
time in a carousel you can swipe through.

**Recitations and radio**
Listen to Quran radio stations, or pick a reciter and play any sura. Download
the ones you want and they play offline, from the Downloads screen.

**Azkar, tasbeh and qibla**
Morning and evening adhkar, a tasbeh counter, and a qibla compass that works
from your last known location when you are offline.

**How to pray**
An illustrated step-by-step guide to the prayer, with the recitation for each
step and the hadith it rests on.

No account, no adverts, no tracking. What the app keeps, it keeps on your phone.

### Arabic

تطبيق إسلامي يجمع صلوات اليوم والقرآن والأذكار في مكان واحد هادئ، ويعمل معظمه
بدون إنترنت.

**مواقيت الصلاة والأذان**
مواقيت اليوم والوقت المتبقي للصلاة القادمة. اختر الصلوات التي يُرفع لها الأذان —
الخمس أو ما تشاء منها — ليُرفع في وقته بالأذان كاملًا حتى والتطبيق مغلق. تُحمَّل
مواقيت الشهر مرة واحدة، فتبقى متاحة بدون إنترنت.

**القرآن الكريم**
مصحف المدينة كما هو مطبوع: الرسم العثماني وخط مجمع الملك فهد، في الصفحات الـ604
نفسها بأسطرها الخمسة عشر، وكل سطر ينتهي عند الكلمة نفسها. تصفَّح الصفحات، والمس
آية لتحديدها، وانتقل إلى أي سورة أو جزء أو صفحة أو آية، وكبِّر بإصبعين — وكل ذلك
بدون إنترنت. ابحث عن السور بالعربية أو الإنجليزية (اكتب «بقره» أو «Baqarah» أو
«2»)، والسور التي قرأتها تُفتح من حيث توقفت.

**خمسون حديثًا**
خمسون حديثًا بالعربية مع تخريج كلٍّ منها، حديثًا حديثًا في عرض تتنقَّل بينه.

**التلاوات والإذاعات**
إذاعات قرآنية، أو اختر قارئًا واستمع لأي سورة. حمِّل ما تريد ليعمل بدون إنترنت.

**الأذكار والسبحة والقبلة**
أذكار الصباح والمساء، وسبحة إلكترونية، وبوصلة قبلة تعمل بآخر موقع معروف عند
انقطاع الإنترنت.

**طريقة الصلاة**
دليل مصوَّر خطوة بخطوة، مع ما يُقال في كل خطوة والدليل من السنة.

بلا حسابات، بلا إعلانات، وبلا تتبُّع. وما يحفظه التطبيق يبقى على هاتفك.

## Screenshots (8, in this order)

Captured on the `Pixel_9_Pro_XL` emulator at 1344×2992 (well over Play's
1080×1920 minimum), release build, normal dark theme. Files live in
`docs/release/screenshots/`; upload them to Play in this order.

| # | File | Exact state to capture |
|---|---|---|
| 1 | `01-prayer-times.png` | Time tab, prayer card showing today's date (Gregorian + Hijri), the three prayers with the next one raised, and the "Next Pray" countdown running. No offline banner. |
| 2 | `02-adhan-settings.png` | The gear screen: "Adhan notifications" on, all five prayer switches on, exact-alarm row absent (permission already granted). |
| 3 | `03-quran-list.png` | Quran tab with the "Most Recently" card showing Al-Baqarah and its "Ayah N" line, and the suras list beneath it. |
| 4 | `04-sura-reading.png` | The Mushaf reader on page 50: Aal-E-Imran's header, the basmala and 3:1–9 on 15 justified lines. |
| 5 | `05-reciters.png` | Radio tab on the Reciters toggle, the reciter list loaded. |
| 6 | `06-downloads.png` | Downloads screen with at least two saved suras under one reciter and the "Total on device" line. |
| 7 | `07-prayer-guide.png` | Salah tab, overview card with the figure mid-posture (not standing still). |
| 8 | `08-qibla.png` | Qibla compass resolved, needle drawn, with the bearing and "km to Mecca" beneath it. |

## Text credits

Shown in the app under the Mushaf reader's info button ("About the texts"),
as the sources' terms ask. Details are in `tool/quran_source/SOURCE.md` and
`tool/azkar_source/SOURCE.md`.

* Quran text and the Uthmanic Hafs font (v2.0): King Fahd Glorious Quran
  Printing Complex (KFGQPC), Madinah — https://qurancomplex.gov.sa
* The 604-page, 15-line layout (1421H print) and the sura-name font: Quranic
  Universal Library (QUL) by Tarteel — https://qul.tarteel.ai
* Juz, quarter and sajdah data (CC BY), and the Uthmani text the app is checked
  against: Tanzil Project — https://tanzil.net
* Morning and evening azkar: chapter 27 of Hisn al-Muslim (حصن المسلم من
  أذكار الكتاب والسنة) by Sa'id bin Ali bin Wahf al-Qahtani. The edition is
  مطبعة سفير، الرياض, distributed by مؤسسة الجريسي, and the text comes via
  ketabonline.com, book 3969.
  * The book allows free distribution with nothing removed, added or
    changed, provided «وقف لله تعالى» is written on it.
  * So the app shows, at the end of both azkar screens and on "About the
    texts":
    * «وقف لله تعالى»
    * «الأذكار من كتاب حصن المسلم من أذكار الكتاب والسنة — سعيد بن علي بن وهف
      القحطاني»
    * the edition.

## Category and contact

* Category: **Lifestyle** (Play has no dedicated Religion category; Lifestyle
  is where comparable prayer-time apps sit).
* Content rating questionnaire: no user-generated content, no ads, no
  purchases — expect "Everyone".
* Contact email: **admin@thecofounderstudio.com**
* Privacy-policy URL: **https://islamsamfawzy.github.io/islami-app-islam/privacy/**
  (served by GitHub Pages from `docs/privacy/index.html` in this repository).
* Website: none — the privacy-policy page is the only public page.
