# Recitation references

Two files the phoneme recogniser is judged against, both derived from
**Quran-Lab/zipformer_p-arabic-v3** and used under the **Quran-Lab No-Profit
License 1.3** (NPL-1.3): free to use, study, adapt and redistribute; the model
is never sold, and nobody is charged for it or for a feature it powers. مدكر
sells nothing and carries no ads.

- `tokens_v3.txt` — the model's own symbol table, 251 symbols, `<blank>` = 250.
  The model's card warns that decoding without it produces garbage: the raw
  phoneme ids are offset by one against the CTC output layer. Copied unchanged
  from the package that ships the model.
- `quran_phonemes.json` — the canonical phonemisation of all 6,236 ayat, word by
  word, in that same alphabet. Taken from the model card's
  `ordered_quran_phonemes.json` (`verses[*].aya_phonemes_list`), with everything
  the app does not read dropped. 1.6 MB instead of 12.8 MB.

Checked across the whole Qur'an before any of it was used to judge a
recitation: 389,593 phoneme characters, and every one of them is a symbol in
`tokens_v3.txt`. Word counts match the ayah text for all 6,236 ayat. The test
that holds this is `test/quran_phonemes_test.dart`.

The app uses these to say which of an ayah's words the model did not hear. It
never uses them to say a recitation is wrong.
