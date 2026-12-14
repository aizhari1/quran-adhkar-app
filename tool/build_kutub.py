#!/usr/bin/env python3
"""Builds the six-book assets from the Unlicense Arabic hadith corpus.

Run from the repo root:  python3 tool/build_kutub.py

The corpus is the fawazahmed0/hadith-api mirror, whose LICENSE is the Unlicense
("This is free and unencumbered software released into the public domain"). Each
edition is fetched from jsDelivr, and only the fields the app shows are kept:

  hadithnumber -> n   (kept verbatim, including the x.2 split numbers)
  text         -> t   (kept verbatim, character for character)

Dropped: the English chapter names, the English grades, the `reference` block
and `arabicnumber`, which duplicates `hadithnumber` in every edition. None of
those are shown in the app, and translating the chapter names into Arabic would
be the app inventing headings the source does not carry in Arabic.

Nothing in `t` is touched: no truncation, no diacritic stripping, no
normalisation. The search index is built at run time from the same text.
"""
import json
import os
import urllib.request

BASE = "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-{}.min.json"
OUT = "assets/hadith/books"

# In the traditional order of the six books. The Arabic titles are the
# collections' own names; the corpus itself carries only English metadata.
BOOKS = [
    ("bukhari", "صحيح البخاري", "الإمام البخاري"),
    ("muslim", "صحيح مسلم", "الإمام مسلم"),
    ("abudawud", "سنن أبي داود", "الإمام أبو داود"),
    ("tirmidhi", "جامع الترمذي", "الإمام الترمذي"),
    ("nasai", "سنن النسائي", "الإمام النسائي"),
    ("ibnmajah", "سنن ابن ماجه", "الإمام ابن ماجه"),
]

FETCHED = "2026-12-14"


def fetch(edition):
    cache = f"/workspace/hadith-src/h_{edition}.json"
    if os.path.exists(cache):
        with open(cache, "rb") as fh:
            return fh.read()
    url = BASE.format(edition)
    with urllib.request.urlopen(url, timeout=120) as response:
        raw = response.read()
    os.makedirs(os.path.dirname(cache), exist_ok=True)
    with open(cache, "wb") as fh:
        fh.write(raw)
    return raw


def main():
    os.makedirs(OUT, exist_ok=True)
    index = []
    for edition, name_ar, author_ar in BOOKS:
        source = json.loads(fetch(edition))
        hadiths = [
            {"n": h["hadithnumber"], "t": h["text"]} for h in source["hadiths"]
        ]
        asset = {
            "collection": {
                "id": edition,
                "name_ar": name_ar,
                "author_ar": author_ar,
                "edition": f"ara-{edition}",
                "count": len(hadiths),
                "source_url": BASE.format(edition),
                "license": "Unlicense (public domain)",
                "fetched": FETCHED,
            },
            "hadiths": hadiths,
        }
        path = os.path.join(OUT, f"{edition}.json")
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(asset, fh, ensure_ascii=False, separators=(",", ":"))
        size = os.path.getsize(path)
        index.append(
            {
                "id": edition,
                "name_ar": name_ar,
                "author_ar": author_ar,
                "count": len(hadiths),
                "bytes": size,
            }
        )
        print(f"{edition:10s} {len(hadiths):6d} narrations  {size/1e6:6.2f} MB")

    with open(os.path.join(OUT, "_index.json"), "w", encoding="utf-8") as fh:
        json.dump(
            {
                "title": "الكتب الستة",
                "source": BASE.format("<edition>"),
                "license": "Unlicense (public domain)",
                "fetched": FETCHED,
                "books": index,
            },
            fh,
            ensure_ascii=False,
            separators=(",", ":"),
        )
    total = sum(b["count"] for b in index)
    print(f"total {total} narrations")


if __name__ == "__main__":
    main()
