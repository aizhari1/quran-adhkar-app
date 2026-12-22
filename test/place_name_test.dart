// The app names a fix without a network call. These are the answers it must
// give for points a user of this app actually sits at.
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/core/place/place_index.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('names Egyptian towns with their governorate', () async {
    final index = await PlaceIndex.load();

    final tanta = index.nearest(30.7865, 31.0004)!;
    expect(tanta.name, contains('طنطا'));
    expect(tanta.region, isNotEmpty);
    expect(tanta.country, 'مصر');
    expect(tanta.distanceKm, lessThan(15));

    final cairo = index.nearest(30.0444, 31.2357)!;
    expect(cairo.name, contains('القاهرة'));
    expect(cairo.country, 'مصر');

    // A village-sized point between towns still lands on the nearest town.
    final zefta = index.nearest(30.7142, 31.2443)!;
    expect(zefta.distanceKm, lessThan(10));
  });

  test('names places outside Egypt', () async {
    final index = await PlaceIndex.load();
    final london = index.nearest(51.5074, -0.1278)!;
    expect(london.name, 'لندن');
    expect(london.country, 'بريطانيا');
    expect(london.distanceKm, lessThan(15));

    final makkah = index.nearest(21.4225, 39.8262)!;
    expect(makkah.country, 'السعودية');
    expect(makkah.distanceKm, lessThan(30));
  });

  test('distance is real', () async {
    final km = PlaceIndex.distanceKm(30.0444, 31.2357, 24.7136, 46.6753);
    expect(km, closeTo(1634, 40)); // Cairo to Riyadh
  });
}
