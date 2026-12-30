# Content licensing: what blocks a public release

This file records, for each piece of third-party content the app ships, what its
terms actually say, what is missing, and what would have to be true before the
app could be published. It exists so the same question is not rediscovered later.

Nothing here is legal advice. Each item names the concrete evidence that would
close it.

## 1. Quran text — **unresolved**

- **What ships:** `assets/quran/quran.json`, the Uthmani Hafs text, 6236 ayahs,
  with the 604-page Madani page map, juz and sajdah data.
- **Where it came from:** the King Fahd Complex (KFGQPC) Uthmani text, taken
  unmodified from the `ara-quranuthmanihaf` edition of
  `github.com/fawazahmed0/quran-api`.
- **What the terms say:** the upstream repository is a distribution channel, not
  a licence grant. KFGQPC publishes the mushaf for free reading and
  distribution, but there is no licence file in the upstream repository stating
  that the text may be redistributed inside a third-party application. That is
  the gap.
- **What must be true to ship publicly:** one of
  - written permission from KFGQPC for redistribution inside an app, kept in this
    repository, **or**
  - the text replaced with an edition whose licence explicitly allows
    redistribution. Tanzil's terms (tanzil.net) allow non-commercial use with
    attribution and no modification, and require permission for commercial use;
    that is a clearer grant than the current one, and switching is a data swap,
    not a code change, **or**
  - the app published free of charge, non-commercially, with the source and
    attribution stated in the about screen.
- **Owner of the decision:** the app owner.

## 2. Adhan recordings — **unresolved**

- **What ships:** ten recordings in `assets/adhan/`
  (`adhan_makkah`, `adhan_madinah`, `adhan_aqsa`, `adhan_afasy`, `adhan_qatami`,
  `adhan_abdulbasit`, `adhan_hussary`, and three Fajr recordings).
- **Where they came from:** `github.com/Kiwifu/adhan-mp3`, a community
  collection. The files carry no artist or source metadata; only an ffmpeg
  encoder tag, so they were re-encoded by whoever assembled them.
- **What the terms say:** the collection states no licence. Recordings made
  inside the Two Holy Mosques are broadcast recordings, and neither the
  collector nor this app holds rights to them.
- **What must be true to ship publicly:** one of
  - permission from the collector and, where a muezzin or mosque is identifiable,
    from them, **or**
  - the set replaced with recordings carrying an explicit redistribution licence
    (CC0, CC-BY, or a written grant), with attribution shown in the about
    screen, **or**
  - the recordings removed from the build and the adhan left to the system
    notification sound.
- **Note:** the app is built so a voice can be swapped without touching the
  scheduling code, so this is a file swap plus one line in
  `lib/features/settings/data/adhan_voices.dart`.

## 3. Adhkar reminder audio — **resolved (25 Dec 2026)**

- **What ships:** eight clips in `android/app/src/main/res/raw/`
  (`zikr_0` to `zikr_7`), used as the sound on the adhkar reminder
  notifications.
- **Where they come from now:** OpenDua audio release v0.0.3,
  `https://audio.opendua.org/hisn/v0.0.3/OD-<id>.mp3`, recitation by Muhammad
  Jumah. Licensed CC BY 4.0 per `https://opendua.org/licence/audio`; the data
  licence (`https://opendua.org/licence/data`) requires crediting Hisn al-Muslim
  as the collection.
- **The mapping, and how each one was checked:** the catalogue at
  `https://opendua.org/v0.0.5/catalogue.json` was read for each id and its
  Arabic text compared with the dhikr being replaced; every file answered 200,
  starts with an ID3 tag, and its own title tag names the same id. `zikr_6` and
  `zikr_7` are the same text in the app's list, so both carry OD-092.

  | resource | id | duration | bytes |
  | --- | --- | --- | --- |
  | zikr_0 | OD-254 | 3.5 s | 35,912 |
  | zikr_1 | OD-096 | 6.4 s | 65,192 |
  | zikr_2 | OD-124 | 13.9 s | 140,072 |
  | zikr_3 | OD-240 | 2.4 s | 25,352 |
  | zikr_4 | OD-083 | 13.9 s | 140,072 |
  | zikr_5 | OD-087 | 17.1 s | 171,752 |
  | zikr_6 | OD-092 | 18.1 s | 182,072 |
  | zikr_7 | OD-092 | 18.1 s | 182,072 |

- **What the licence requires of the app:** the credit line, verbatim, with the
  licence link, on an about screen reachable from settings; no claim that
  OpenDua, Ihsan Labs or the Human Development Fund endorses the app. Both are
  in `lib/features/settings/presentation/about_screen.dart`.
- **What was not verified:** the recordings were not listened to. The ids,
  catalogue texts, durations and byte sizes were checked; that the recitation
  itself says what the text says cannot be checked from here.

## 4. Tafsir — **partly resolved**

- **What ships:** `assets/tafsir/muyassar.json` (2.6 MB); the branch also carries
  Jalalayn (2.8 MB) and As-Saadi (5.6 MB).
- **Where it came from:** `github.com/spa5k/tafsir_api`, whose repository is MIT,
  with the texts sourced from Quran.com's tafsir data.
- **What the terms say:** the MIT licence covers that repository's code. It does
  not by itself grant redistribution of the underlying texts. Al-Muyassar is
  published by the King Fahd Complex, and the classical works (Jalalayn,
  As-Saadi, Ibn Kathir) are old enough to be free of copyright as works, though
  a particular digitisation can carry its own terms.
- **What must be true:** confirm Quran.com's terms for redistributing their
  tafsir data, or take the classical texts from a source with an explicit grant.
  Al-Muyassar needs the same treatment as item 1.

## 5. Quran recitation audio — **not bundled**

Streamed at play time from the Islamic Network CDN (Al Quran Cloud). Nothing is
downloaded into the app, so nothing is redistributed. The app must keep it
stream-only, which it does.

## 6. The fifteen Egyptian Radio reciters — **decision waiting on him**

The audio library «الصوتيات» streams from mp3quran. The readers of the
Egyptian Radio generation it can offer are the eleven whose names the source
returns today (محمد رفعت، عبدالباسط عبدالصمد، محمود خليل الحصري، محمد صديق
المنشاوي، مصطفى إسماعيل، محمود علي البنا، محمد الطبلاوي، أحمد نعينع، محمود
عبدالحكم، أحمد الطرابلسي، العشري عمران). A further fifteen were asked for and
are not carried by any source the app can stream from:

محمد عمران، علي حزين، عبد الرحمن الدروي، محمد فريد السنديوني، منصور الشامي
الدمنهوري، أحمد سليمان السعدني، هاشم محمد هيبة، محمد حسن النادي، عبد العزيز
علي فرج، راغب مصطفى غلوش، طه الفشني، محمد الصيفي، علي محمود، عبد الفتاح
الشعشاعي، أبو العينين شعيشع.

Checked on 30 Dec 2026, not from memory: mp3quran's reciter endpoint returns
248 names and its radio endpoint 178, and none of the fifteen appears in
either under any normalised spelling; quran.com's recitation list returns 12
and none of them either. archive.org carries recordings of some of these men
but the items state no licence and the uploaders are not the rights holders,
which is not a licence. The Egyptian Radio and the National Media Authority
publish nothing reachable that states redistribution terms. These are
1930s–1970s recordings and Egyptian copyright terms are long; nothing read
establishes that any of them is free by age.

**Decision, for him:** the app carries them only from his own files, or from a
written permission he obtains. Until then they are absent rather than shown as
names that would not play. The tab says what it is: eleven readers of the
Egyptian Radio generation, every one of them playable.
