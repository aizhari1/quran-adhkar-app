import 'package:adhan/adhan.dart';

void main() {
  final coords = Coordinates(30.0444, 31.2357);
  final date = DateComponents.from(DateTime.now());
  final params = CalculationMethod.egyptian.getParameters()
    ..madhab = Madhab.shafi;
  final t = PrayerTimes(coords, date, params);
  String f(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  print('FAJR ${f(t.fajr)}');
  print('SUNRISE ${f(t.sunrise)}');
  print('DHUHR ${f(t.dhuhr)}');
  print('ASR ${f(t.asr)}');
  print('MAGHRIB ${f(t.maghrib)}');
  print('ISHA ${f(t.isha)}');
}
