# تراجم الرواة: تقريب التهذيب

`taqrib.json.gz` is the text of **تقريب التهذيب** by ابن حجر العسقلاني (ت ٨٥٢هـ),
edition: تحقيق محمد عوامة، دار الرشيد، ١٤٠٦هـ, as distributed by **OpenITI**
(`0852IbnHajarCasqalani.TaqribTahdhib.JK000121-ara1`), machine-read into
8,522 numbered entries.

- Source: https://github.com/OpenITI/0875AH/tree/master/data/0852IbnHajarCasqalani/0852IbnHajarCasqalani.TaqribTahdhib
- Licence of that text: **CC BY-NC-SA 4.0** (OpenITI). Share-alike, attribution,
  and **non-commercial**: this data may not be used in a paid app or one that
  carries advertising. Derived data keeps the same licence.
- The app bundles the file as an asset, decompresses it once on first use, and
  reads it offline. There is no API and no key.

## What was kept, what was added

Every entry keeps the book's own sentence, verbatim, in `text`. Nothing was
rewritten, shortened, or re-graded.

The other fields are mechanical readings of that same sentence, added so the app
can find an entry from a chain's short name:

- `n` — the book's own entry number.
- `name` — the sentence up to its first rank word or its generation phrase.
- `rank` — the first of the book's twelve ranks' phrases that the sentence
  contains (`ثقة`, `صدوق`, `مقبول`, …). Null when the sentence uses none of them.
  The app never shows this on its own; it shows the sentence.
- `tabaqa` — 1..12, from «من العاشرة» and its like. Null when absent.
- `death` — the words after «مات سنة». Null when absent.
- `norm` — `name` with diacritics removed and أ/إ/آ→ا, ى→ي, ة→ه, so a chain's
  spelling finds the book's spelling.

The 3,217 `$$$` cross-reference notes in the source (for example «صوابه إبراهيم
بن محمد») are not included: they point at other entries rather than describing
a narrator.
