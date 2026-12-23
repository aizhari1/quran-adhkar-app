#!/usr/bin/env python3
"""Builds the children's section from the bundled sources.

Every line the section shows is a slice of a narration that is already in the
app, taken between two anchors and asserted to be present in that narration. No
step is written by hand and nothing is paraphrased: if a slice cannot be found,
this script fails instead of shipping a sentence of its own.

Run from the repo root:  python3 tool/build_kids.py
"""
import json
import os

BOOKS = {
    'bukhari': 'assets/hadith/books/bukhari.json',
    'muslim': 'assets/hadith/books/muslim.json',
    'abudawud': 'assets/hadith/books/abudawud.json',
}
OUT = 'assets/kids/kids.json'

ARABIC_NAMES = {
    'bukhari': 'صحيح البخاري',
    'muslim': 'صحيح مسلم',
    'abudawud': 'سنن أبي داود',
}


def load_book(path):
    with open(path, encoding='utf-8') as fh:
        data = json.load(fh)
    return {str(h['n']): h['t'] for h in data['hadiths']}, data['collection']['name_ar']


def _plain(text):
    """The searchable form, plus a map back to the original offsets."""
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


def _locate(text, anchor):
    """Where `anchor` sits in `text`, ignoring diacritics and letter shapes."""
    plain, idx = _plain(text)
    wanted = _plain(anchor)[0]
    at = plain.find(wanted)
    if at < 0:
        return None
    return idx[at], idx[at + len(wanted) - 1] + 1


def slice_between(text, start, end, book, number):
    """The narration's own words from `start` to the end of `end`, inclusive.

    Sliced from the vocalised text itself, so what the app shows is exactly what
    the corpus holds.
    """
    first = _locate(text, start)
    if first is None:
        raise SystemExit(f'anchor not found in {book} {number}: {start!r}')
    last = _locate(text[first[0]:], end)
    if last is None:
        raise SystemExit(f'end anchor not found in {book} {number}: {end!r}')
    return text[first[0]:first[0] + last[1]]


def main():
    books = {}
    for key, path in BOOKS.items():
        books[key] = load_book(path)

    entries = []

    # 1. الوضوء — عثمان's wudu, in the narration's own order.
    text = books['bukhari'][0]['159']
    wudu = [
        ('الكفان', slice_between(text, 'فأفرغ على كفيه', 'فغسلهما', 'bukhari', 159)),
        ('المضمضة والاستنشاق',
         slice_between(text, 'ثم أدخل يمينه', 'واستنشق', 'bukhari', 159)),
        ('الوجه', slice_between(text, 'ثم غسل وجهه', 'ثلاثًا', 'bukhari', 159)),
        ('اليدان إلى المرفقين',
         slice_between(text, 'ويديه إلى المرفقين', 'ثلاث مرار', 'bukhari', 159)),
        ('الرأس', slice_between(text, 'ثم مسح برأسه', 'برأسه', 'bukhari', 159)),
        ('الرجلان إلى الكعبين',
         slice_between(text, 'ثم غسل رجليه', 'إلى الكعبين', 'bukhari', 159)),
    ]
    entries.append({
        'id': 'wudu',
        'title': 'الوضوء خطوة خطوة',
        'subtitle': 'وضوء عثمان بن عفان كما وصفه',
        'book': 'bukhari',
        'number': '159',
        'steps': [{'label': label, 'text': frag} for label, frag in wudu],
    })

    # 2. مفتاح الصلاة.
    entries.append({
        'id': 'key',
        'title': 'مفتاح الصلاة',
        'subtitle': 'ما يفتح الصلاة وما يختمها',
        'book': 'abudawud',
        'number': '618',
        'quote': slice_between(books['abudawud'][0]['618'],
                               'مفتاح الصلاة', 'التسليم', 'abudawud', 618),
    })

    # 3. الصلاة خطوة خطوة — the Prophet's own teaching to the man who prayed.
    text = books['bukhari'][0]['793']
    prayer = [
        ('التكبير', slice_between(text, 'فكبر', 'فكبر', 'bukhari', 793)),
        ('القراءة', slice_between(text, 'ثم اقرأ ما تيسر', 'من القرآن', 'bukhari', 793)),
        ('الركوع', slice_between(text, 'ثم اركع', 'راكعًا', 'bukhari', 793)),
        ('الاعتدال قائمًا', slice_between(text, 'ثم ارفع', 'قائمًا', 'bukhari', 793)),
        ('السجود', slice_between(text, 'ثم اسجد حتى تطمئن ساجدًا',
                                 'ساجدًا', 'bukhari', 793)),
        ('الجلوس', slice_between(text, 'ثم ارفع حتى تطمئن جالسًا',
                                 'جالسًا', 'bukhari', 793)),
    ]
    entries.append({
        'id': 'prayer',
        'title': 'الصلاة خطوة خطوة',
        'subtitle': 'كما علّم النبي ﷺ من لم يُحسن الصلاة',
        'book': 'bukhari',
        'number': '793',
        'steps': [{'label': label, 'text': frag} for label, frag in prayer],
    })

    # 4. صلوا كما رأيتموني أصلي.
    entries.append({
        'id': 'sallu',
        'title': 'صلّوا كما رأيتموني أصلي',
        'subtitle': 'الأمر الذي جعل التعليم من النبي ﷺ',
        'book': 'bukhari',
        'number': '631',
        'quote': slice_between(books['bukhari'][0]['631'],
                               'وصلوا كما رأيتموني', 'أكبركم', 'bukhari', 631),
    })

    # 5. التشهد.
    entries.append({
        'id': 'tashahhud',
        'title': 'التشهد',
        'subtitle': 'كما علّمه النبي ﷺ ابن مسعود',
        'book': 'bukhari',
        'number': '6265',
        'quote': slice_between(books['bukhari'][0]['6265'],
                               'التحيات لله', 'عبده ورسوله', 'bukhari', 6265),
    })

    # 6. الصلاة على النبي في التشهد.
    entries.append({
        'id': 'salawat',
        'title': 'الصلاة على النبي ﷺ في التشهد',
        'subtitle': 'كما سأل كعب بن عجرة النبي ﷺ',
        'book': 'bukhari',
        'number': '3370',
        'quote': slice_between(books['bukhari'][0]['3370'],
                               'اللهم صل على محمد', 'إبراهيم', 'bukhari', 3370),
    })

    # 7. أركان الإسلام.
    entries.append({
        'id': 'pillars',
        'title': 'أركان الإسلام الخمسة',
        'subtitle': 'قوله ﷺ: بُني الإسلام على خمس',
        'book': 'bukhari',
        'number': '8',
        'quote': slice_between(books['bukhari'][0]['8'],
                               'بني الإسلام على خمس', 'رمضان', 'bukhari', 8),
    })

    # 8. ما الإسلام وما الإيمان وما الإحسان — three answers, in his words.
    text = books['muslim'][0]['99']
    entries.append({
        'id': 'three',
        'title': 'ما الإسلام، وما الإيمان، وما الإحسان',
        'subtitle': 'أجوبة النبي ﷺ حين سُئل',
        'book': 'muslim',
        'number': '99',
        'steps': [
            {'label': 'الإسلام', 'text': slice_between(
                text, 'لا تشرك بالله', 'رمضان', 'muslim', 99)},
            {'label': 'الإيمان', 'text': slice_between(
                text, 'أن تؤمن بالله', 'القدر كله', 'muslim', 99)},
            {'label': 'الإحسان', 'text': slice_between(
                text, 'أن تخشى الله كأنك', 'يراك', 'muslim', 99)},
        ],
    })

    payload = {
        'title': 'ركن الأطفال',
        'note': 'كل سطر هنا مقتطف من نصّ حديث في التطبيق نفسه، بترتيبه، '
                'ومن البطاقة يُفتح الحديث كاملًا.',
        'entries': entries,
    }
    # The illustrations are attached to the generated file by hand, one card
    # per step the set he sent covers. Regenerating the words must not drop
    # them, so carry any image already on disk onto the matching step.
    if os.path.exists(OUT):
        with open(OUT, encoding='utf-8') as fh:
            old = json.load(fh)
        by_step, by_entry = {}, {}
        for e in old.get('entries', []):
            if e.get('image'):
                by_entry[e['id']] = e['image']
            for st in e.get('steps', []):
                if st.get('image'):
                    by_step[(e['id'], st['label'])] = st['image']
        for e in entries:
            if e['id'] in by_entry:
                e['image'] = by_entry[e['id']]
            for st in e.get('steps', []):
                img = by_step.get((e['id'], st['label']))
                if img:
                    st['image'] = img

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, 'w', encoding='utf-8') as fh:
        json.dump(payload, fh, ensure_ascii=False, separators=(',', ':'))
    size = os.path.getsize(OUT)
    print(f'{OUT}  {size} bytes, {len(entries)} entries')
    for entry in entries:
        n = len(entry.get('steps', [])) or 1
        print(f"  {entry['id']:10s} {entry['book']} {entry['number']:>4} "
              f"{n} piece(s)")


if __name__ == '__main__':
    main()
