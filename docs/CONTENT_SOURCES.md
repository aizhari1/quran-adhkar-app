# Content Sources & Integrity

## Quran Text
- Preferred: Tanzil.net Uthmani text (documented, widely used, clear licensing for non-commercial / attribution).
- Alternative open sources: Quran.com data dumps, King Fahd Complex published text where redistribution is permitted.
- **Rule**: Never generate or rewrite any ayah with AI. Import only verified files and keep source metadata in the database.

## Riwayat
- Hafs an Asim: primary, always available.
- Warsh, Qalun, Shu'bah, Al-Duri: only enable when a verified distinct text dataset is present. Otherwise mark `isAvailable = false`.

## Adhkar
- Primary reference: Hisn al-Muslim (Fortress of the Muslim) – authentic collections from Qur'an & Sunnah.
- Sources must be stored per item (Bukhari, Muslim, Abu Dawud, etc.).

## Audio
- Only use providers that explicitly allow streaming / offline download for the intended use (e.g. certain open Quran audio archives).
- Never invent or hard-code unverified URLs.
- Document each reciter + riwayah availability.

## Tafsir & Translations
- Use openly licensed or publisher-permitted packs (e.g. Sahih International, various open tafsirs).
- Keep original Arabic Quran text immutable across all interface languages.


## Quran text in use
assets/quran/quran.json: fawazahmed0/quran-api (branch 1), edition ara-quranuthmanihaf; page/juz from info.json.

Adhkar: Seen-Arabic/Morning-And-Evening-Adhkar-DB (morning/evening), rn0x/Adhkar-json (other sections).

## Hadith text in use
assets/hadith/nawawi40.json: `fawazahmed0/hadith-api`, edition `ara-nawawi`
(الأربعون النووية), 42 hadith, fetched 2026-12-14. That repository is released
under The Unlicense (public domain), so redistribution is not in question.
The text is stored verbatim, takhrij included, and the app adds no grading, no
summary and no paraphrase: what a reader sees under a hadith is the source's own
sentence about who narrated it.

Riyad al-Salihin is **not** in that API. Its ten collections are abudawud,
bukhari, dehlawi, ibnmajah, malik, muslim, nasai, nawawi, qudsi and tirmidhi.
Adding Riyad needs a different source whose terms allow redistribution, and its
grading has to come from that source, not from us.
