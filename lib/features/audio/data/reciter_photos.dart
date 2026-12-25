/// The six featured readers who have a portrait, and nobody else.
///
/// Four were sent by the app's owner for this purpose. Two come from Wikimedia
/// Commons and are public domain; both are credited on the about screen. Every
/// other reader keeps the monogram the shelf draws, which is the app's own
/// lettering rather than a stand-in for a face.
///
/// The match is on the family name inside the reader's name as the catalogue
/// spells it, because the catalogue's spellings are what the tiles show.
class ReciterPhoto {
  const ReciterPhoto(this.match, this.asset);
  final String match;
  final String asset;
}

const List<ReciterPhoto> reciterPhotos = [
  ReciterPhoto('المنشاوي', 'assets/reciters/minshawi.jpg'),
  ReciterPhoto('الحصري', 'assets/reciters/husary.jpg'),
  ReciterPhoto('نعينع', 'assets/reciters/naina.jpg'),
  ReciterPhoto('الطبلاوي', 'assets/reciters/tablawi.jpg'),
  ReciterPhoto('رفعت', 'assets/reciters/rifat.jpg'),
  ReciterPhoto('مصطفى إسماعيل', 'assets/reciters/ismail.jpg'),
];

/// The portrait for a reader, or null when there is none — in which case the
/// shelf keeps its monogram.
String? reciterPhotoAsset(String name) {
  for (final p in reciterPhotos) {
    if (name.contains(p.match)) return p.asset;
  }
  return null;
}
