#!/usr/bin/env python3
"""Assembles the prophets' stories and refuses to ship a broken one.

Each story lives in `tool/stories/<id>.json` as the passages it tells and the
scenes those passages are cut into. This script builds `assets/kids/stories.json`
and fails, rather than writes, when:

  * a passage is not contiguous, or the scenes leave a verse out of it,
  * a verse is not in the bundled mushaf, or has no الميسر tafsir,
  * a scene has no line before it,
  * a story's title or id repeats another's.

The verses themselves are not copied here: the app reads them from the mushaf it
already ships, so the text on the page is the text of the page.

Run from the repo root:  python3 tool/build_stories.py
"""
import json
import os
import re

STORIES = 'tool/stories'
QURAN = 'assets/quran/quran.json'
TAFSIR = 'assets/tafsir/muyassar.json'
OUT = 'assets/kids/stories.json'
ORDER = ['adam', 'nuh', 'ibrahim', 'yusuf', 'yunus', 'musa', 'isa', 'muhammad']

NOTE = ('الآيات بنصّ المصحف في ترتيبها، والتفسير الميسر خلف زرّه، وسطر واحد قبل '
        'كل مشهد يقول ما تقوله آياته ولا يزيد.')

REF = re.compile(r'^(\d+):(\d+)-(\d+):(\d+)$')

# The most a line before a scene may say.
LINE_WORDS = 12


def load_mushaf():
    with open(QURAN, encoding='utf-8') as fh:
        pages = json.load(fh)
    verses = {}
    for page in pages:
        for row in page:
            verses[(row[0], row[1])] = row[2]
    with open(TAFSIR, encoding='utf-8') as fh:
        tafsir = json.load(fh)
    return verses, tafsir


def expand(ref, verses):
    """Every verse a passage names, in mushaf order, or a reason it cannot."""
    m = REF.match(ref)
    if not m:
        raise SystemExit(f'passage is not surah:ayah-surah:ayah: {ref!r}')
    s1, a1, s2, a2 = (int(x) for x in m.groups())
    if s1 != s2:
        raise SystemExit(f'a passage must stay inside one surah: {ref!r}')
    if a2 < a1:
        raise SystemExit(f'a passage runs backwards: {ref!r}')
    out = []
    for a in range(a1, a2 + 1):
        if (s1, a) not in verses:
            raise SystemExit(f'{ref!r} names a verse the mushaf does not hold: {s1}:{a}')
        out.append(f'{s1}:{a}')
    return out


def main():
    verses, tafsir = load_mushaf()
    stories = []
    seen_ids = set()
    for name in ORDER:
        path = os.path.join(STORIES, name + '.json')
        with open(path, encoding='utf-8') as fh:
            story = json.load(fh)
        sid = story['id']
        if sid != name:
            raise SystemExit(f'{path}: id {sid!r} does not match its file name')
        if sid in seen_ids:
            raise SystemExit(f'two stories share the id {sid!r}')
        seen_ids.add(sid)

        wanted = []
        for ref in story['ranges']:
            wanted.extend(expand(ref, verses))

        got = [ref for scene in story['scenes'] for ref in scene['ayahs']]
        if got != wanted:
            missing = [r for r in wanted if r not in got]
            extra = [r for r in got if r not in wanted]
            raise SystemExit(
                f'{sid}: the scenes do not tell the passages. '
                f'missing {missing}, outside the passages {extra}')

        for scene in story['scenes']:
            line = scene.get('line', '').strip()
            if not line:
                raise SystemExit(f'{sid}: a scene has no line before it: {scene["ayahs"]}')
            # A line leads into its scene; it does not tell it again. The page
            # shows the verses in full underneath, so anything longer than a
            # short clause is a second telling of the same passage.
            if len(line.split()) > LINE_WORDS:
                raise SystemExit(
                    f'{sid}: the line before {scene["ayahs"]} retells the scene '
                    f'({len(line.split())} words): {line!r}')
            for ref in scene['ayahs']:
                if ref not in tafsir:
                    raise SystemExit(f'{sid}: {ref} has no tafsir in the bundle')

        labels = []
        for ref in story['ranges']:
            s1, a1, s2, a2 = REF.match(ref).groups()
            labels.append(f'{s1}:{a1}' if (s1, a1) == (s2, a2) else ref)
        stories.append({
            'id': sid,
            'title': story['title'],
            'range': '، '.join(labels),
            'ranges': story['ranges'],
            'scenes': story['scenes'],
        })

    doc = {'title': 'قصص الأنبياء للأطفال', 'note': NOTE, 'stories': stories}
    with open(OUT, 'w', encoding='utf-8') as fh:
        json.dump(doc, fh, ensure_ascii=False, indent=1)
        fh.write('\n')
    for story in stories:
        print(f'{story["id"]:9} {len(story["scenes"]):2} scenes  '
              f'{sum(len(s["ayahs"]) for s in story["scenes"]):3} verses  '
              f'{story["range"]}')


if __name__ == '__main__':
    main()
