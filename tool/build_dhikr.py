#!/usr/bin/env python3
"""Builds the dhikr counter's content from the bundled collections.

Every phrase is cut out of a narration that already ships in the app, between
two anchors, and the number it is counted to is the number the narration itself
gives. If an anchor is missing this script fails rather than shipping a sentence
of its own; a test then re-checks each phrase against the corpus.

Run from the repo root:  python3 tool/build_dhikr.py
"""
import json
import os

BOOKS = {
    'bukhari': 'assets/hadith/books/bukhari.json',
    'muslim': 'assets/hadith/books/muslim.json',
    'tirmidhi': 'assets/hadith/books/tirmidhi.json',
    'abudawud': 'assets/hadith/books/abudawud.json',
}
OUT = 'assets/dhikr/dhikr.json'

NAMES = {
    'bukhari': 'صحيح البخاري',
    'muslim': 'صحيح مسلم',
    'tirmidhi': 'جامع الترمذي',
    'abudawud': 'سنن أبي داود',
}


def _plain(text):
    out, idx = [], []
    for i, ch in enumerate(text):
        c = ord(ch)
        if (0x064B <= c <= 0x0658 or c in (0x0670, 0x0640)
                or 0x06D6 <= c <= 0x06DC or 0x06DF <= c <= 0x06E4
                or c in (0x06E7, 0x06E8) or 0x06EA <= c <= 0x06ED
                or c == 0x0621):
            continue
        if c in (0x0671, 0x0622, 0x0623, 0x0625):
            c = 0x0627
        elif c == 0x0649:
            c = 0x064A
        elif c == 0x0629:
            c = 0x0647
        elif c == 0x0624:
            c = 0x0648
        elif c == 0x0626:
            c = 0x064A
        out.append(chr(c))
        idx.append(i)
    return ''.join(out), idx


def slice_between(text, start, end, book, number):
    plain, idx = _plain(text)
    wanted = _plain(start)[0]
    at = plain.find(wanted)
    if at < 0:
        raise SystemExit(f'anchor not found in {book} {number}: {start!r}')
    first = idx[at]
    tail_plain, tail_idx = _plain(text[first:])
    stop = tail_plain.find(_plain(end)[0])
    if stop < 0:
        raise SystemExit(f'end anchor not found in {book} {number}: {end!r}')
    last = first + tail_idx[stop + len(_plain(end)[0]) - 1] + 1
    # Take the vowel marks that sit on the last letter with it.
    while last < len(text) and 0x064B <= ord(text[last]) <= 0x0652:
        last += 1
    return text[first:last]


def main():
    books = {}
    for key, path in BOOKS.items():
        with open(path, encoding='utf-8') as fh:
            data = json.load(fh)
        books[key] = {str(h['n']): h['t'] for h in data['hadiths']}

    entries = []

    def add(slug, book, number, start, end, target, label, short):
        text = slice_between(books[book][number], start, end, book, number)
        entries.append({
            'id': slug,
            'text': text,
            'target': target,
            'book': book,
            'bookName': NAMES[book],
            'number': number,
            'label': label,
            'short': short,
        })

    # 1. أستغفر الله، مائة مرة في اليوم — مسلم ٦٨٥٨.
    add('istighfar-100', 'muslim', '6858',
        'استغفر الله في اليوم', 'استغفر الله', 100, 'أستغفر الله', 'أستغفر الله')

    # 2. أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه — الترمذي ٣٥٧٧.
    add('istighfar-kabeer', 'tirmidhi', '3577',
        'استغفر الله العظيم', 'واتوب اليه', 1,
        'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه',
        'أستغفر الله العظيم')

    # 3. سيد الاستغفار — البخاري ٦٣٠٦.
    add('sayyid-alistighfar', 'bukhari', '6306',
        'اللهم انت ربي', 'الذنوب الا انت', 1, 'سيد الاستغفار', 'سيد الاستغفار')

    # 4. سبحان الله وبحمده، مائة مرة — البخاري ٦٤٠٥.
    add('tasbih-100', 'bukhari', '6405',
        'سبحان الله وبحمده', 'وبحمده', 100, 'سبحان الله وبحمده', 'سبحان الله وبحمده')

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, 'w', encoding='utf-8') as fh:
        json.dump({'note': 'كل ذكر مقتطف من رواية في التطبيق، وعدده من الرواية نفسها.',
                   'entries': entries}, fh, ensure_ascii=False, indent=1)
        fh.write('\n')
    for e in entries:
        print(f'{e["id"]:20} {e["book"]} {e["number"]:>5} ×{e["target"]:<4} {e["text"][:60]}')


if __name__ == '__main__':
    main()
