# Handoff — state as of 2026-12-14 11:27 EET

## Where the work stands
Working tree of the Athkar app (Flutter 3.24.5, minSdk 24, targetSdk 35,
applicationId com.example.quran_adhkar_app). Base of this work is `8cb3853`
(public main). Everything below is in this tree.

Shipped APK: built from `60586eb` on branch `athkar/build-2026-12-14`,
71,816,668 bytes, sha256 6c4d7b3c18fbe546004af6e4eb3a00ae8207938331c6cdbbf267f16b273730c4.
It does NOT contain the radio work.

## Done and verified (analyze clean, 6/6 tests, stills inspected)
- Qibla: bearing, distance and degrees printed; declination from Android
  `GeomagneticField` (platform World Magnetic Model) via MethodChannel `athkar/geomag`,
  as a function of the coordinate; +/-3 degree alignment; honest magnetic-only fallback
  when no model is available.
- Place picker: `lib/features/qibla/data/places_eg.dart` (27 governorates, 123 places,
  search + `nearestPlace`), `presentation/place_picker.dart`, route `/placepicker` (stills).
  Device location wins over the saved place; saved place is fallback; asks when neither.
- Ayah screen: labelled «المصدر ‹» tafsir menu (the stray ellipsis was the three-dot icon),
  surah name in the band, duplicate empty rule row dropped.
- Share image with bundled Muyassar tafsir; ayah widget + notification tap route through the
  launcher intent; four clock-band greeting; daily ayah card on Home; startup after first frame.
- Radio: `lib/features/radio/presentation/radio_screen.dart`, route `/radio`, tile in sections.
  Station إذاعة القرآن الكريم من القاهرة, https://stream.radiojar.com/8s5u5tpdtwzuv
  (HTTPS, audio/mpeg; identity confirmed by two independent station directories).
- `docs/CONTENT_LICENSING.md`: redistribution terms for Quran text, adhan audio, adhkar audio.

## Known, unresolved
- `lib/core/routing/app_router.dart` preview route passes live=true, so a still can show an
  "aligned" qibla state with no sensor. Gate it on an explicit preview flag.
- Release build is signed with `signingConfigs.debug`. If that keystore is regenerated a new
  APK will not install over the old one. Generate a real release keystore before relying on
  in-place updates.

## Reciters — research complete, nothing built
MP3Quran v4, permanent reciter codes: `muhammad-minshawi` (r1 chosen), `mahmoud-husary` (r1),
`mahmoud-banna` (r1), `abdulbasit-abdulsamad` (r3). All four: murattal, Hafs, complete coverage,
`has_ayah_timings` true.
Ayah timings: `GET /v4/recitations/{code}/surahs/{n}/ayah-timings` ->
`{"data":{"surah":1,"complete":true,"ayahs":[[ayah,startMs,endMs],...]}}`.
`complete:false` is a normal state: play the whole surah without ayah sync, never refuse playback.
Ayah timings only, no word/letter highlight. Cache timings with the audio, same key.
Auto-save: three states, default Wi-Fi only; a file counts only when bytes == Content-Length;
partials discarded, not resumed; «من الجهاز» vs «من النت»; storage screen with deletes.

## Queue (parent-approved order)
radio (done) -> reciters with ayah-synced playback and auto-save -> sebha/counter fix
(targets 33/100/1000/unlimited, custom dhikr, three stats) -> adhkar type + more adhkar/tasbih ->
Hijri calendar with fasting reminders and occasion countdowns -> prayer month table + city prayers ->
hadith (fawazahmed0/hadith-api, The Unlicense, grades verbatim) -> asma husna
(rn0x/Names_Of_Allah_Json, MIT) -> quiz generated from the bundled corpus with the source shown ->
ayah image designer (backgrounds drawn in code) -> stories/seerah HELD (no licensed Arabic text) ->
audit leftovers (dark mode, long Arabic at smallest font, back/rotation).

## Environment notes
- Release build: `bash /tmp/gbuild.sh`; cold ~2 min, warm ~50 s. Kill stale Gradle daemons first.
- Visual check: copy `lib/` into a web copy, `flutter build web --no-tree-shake-icons`, serve with
  `python3 -m http.server`, screenshot headless Chrome at 390x844.
- `build/` and `.dart_tool/` are now gitignored; do not commit them again.
