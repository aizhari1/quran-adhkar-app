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

## 3. Adhkar reminder audio — **unresolved**

- **What ships:** eight clips in `android/app/src/main/res/raw/`
  (`zikr_0` to `zikr_7`), 5 to 17 seconds each, used as the sound on the adhkar
  reminder notifications.
- **Where they came from:** `github.com/rn0x/Adhkar-json` (the `audio/` folder),
  which has no licence file.
- **What must be true to ship publicly:** permission from that repository's
  owner, or replacement with clips under an explicit licence, or removal, in
  which case the reminders fall back to the default notification sound.
- **Sources checked for a replacement (25 Dec 2026), none of them good enough:**
  - `archive.org/details/adhkar_201608` — one 39-minute file, the uploader
    declares CC0 1.0, but names no reciter and no creator. A CC0 claim by an
    anonymous uploader over someone else's recording is not a grant this app can
    rely on.
  - `archive.org/details/adhkar-morning_202007` — morning adhkar, Public Domain
    Mark, credited to Miran Gharib (2020). A 2020 recording of a living reciter
    is not public domain; the mark is the uploader's assertion, not a licence.
  - Wikimedia Commons — one file only, «الصلاة الإبراهيمية.mp3», CC BY-SA 4.0,
    own work by أحمد ناجي. Genuine, but it is one dhikr, and share-alike would
    attach to the clip and its credit line.
  - Openverse audio search for dhikr/adhkar/tasbih — a pronunciation clip, one
    CC BY-NC-SA music track, and a lecture. Nothing usable: non-commercial rules
    out a paid release.
  - GitHub search — several `adhkar-audio` repositories, none carrying a licence
    file, which is the same problem as the current source.
  - **The remaining honest routes:** written permission from the owner of
    `rn0x/Adhkar-json`, replacing the spoken clips with the app's own chime
    (`res/raw/calm_chime.mp3`, drawn for this app) so nothing third-party ships,
    or recording the eight clips ourselves.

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
