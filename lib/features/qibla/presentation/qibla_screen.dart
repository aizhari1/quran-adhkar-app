import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../data/places_eg.dart';
import '../../../core/place/place_index.dart';
import 'place_picker.dart';
import '../../prayer_times/presentation/prayer_times_screen.dart'
    show prayerTimesProvider;
import '../data/compass.dart';
import '../qibla_math.dart';

/// What the screen is showing right now. Every one of these is a state the user
/// can be in, and every one of them says what to do next.
enum QiblaStage {
  locating,
  permissionNeeded,
  denied,
  locationOff,
  ready,
  sensorMissing,
}

/// Injected state for the screenshot route. Never used by the real screen.
class QiblaPreview {
  const QiblaPreview({
    required this.stage,
    this.heading = 0,
    this.accuracy = CompassAccuracy.high,
    this.lat = 30.0444,
    this.lng = 31.2357,
    this.place = 'القاهرة',
    this.declination,
  });

  final QiblaStage stage;
  final double heading;
  final CompassAccuracy accuracy;
  final double lat;
  final double lng;
  final String place;
  final double? declination;
}

class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key, this.preview});

  final QiblaPreview? preview;

  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen> {
  QiblaStage _stage = QiblaStage.locating;
  CompassAccuracy _accuracy = CompassAccuracy.low;
  double _heading = 0;
  double _lat = 30.0444;
  double _lng = 31.2357;
  String _place = '';
  StreamSubscription<CompassReading>? _sub;
  bool _busy = false;
  bool _wasPoor = false;
  bool _calibrated = false;

  /// Degrees the magnetometer reads east of true north at the current place,
  /// from the platform's World Magnetic Model. Null until it answers, and null
  /// for good on a platform that cannot answer.
  double? _declination;

  @override
  void initState() {
    super.initState();
    final preview = widget.preview;
    if (preview != null) {
      _stage = preview.stage;
      _heading = preview.heading;
      _accuracy = preview.accuracy;
      _lat = preview.lat;
      _lng = preview.lng;
      _place = preview.place;
      _declination = preview.declination;
      return;
    }
    _boot();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// The place by name, from the bundled gazetteer: the town and its
  /// governorate, worked out on the device with no geocoder call. The short
  /// list this screen used before is the fallback, so a fix is never unnamed.
  Future<String> _placeName(double lat, double lng) async {
    try {
      final place = (await PlaceIndex.load()).nearest(lat, lng);
      if (place != null && place.distanceKm <= 80) return place.label;
    } catch (_) {
      // fall through to the short list
    }
    return nearestPlace(lat, lng)?.name ?? 'موقعك الحالي';
  }

  /// A saved place means the screen opens on the dial without asking for
  /// anything: the permission is a one-time cost, not a per-visit one.
  Future<void> _boot() async {
    try {
      await _restoreOrAsk();
    } catch (_) {
      // A platform without the location plugin must not leave a spinner up.
      if (mounted) setState(() => _stage = QiblaStage.permissionNeeded);
    }
  }

  Future<void> _restoreOrAsk() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLat = prefs.getDouble('lat');
    final savedLng = prefs.getDouble('lng');
    final savedName = prefs.getString('place');

    final serviceOn = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();
    final granted = permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    if (!mounted) return;

    // Where the phone is now beats a place saved weeks ago, so a granted
    // permission is used first and the saved place is only the fallback.
    if (granted && serviceOn) {
      await _locate();
      if (!mounted || _stage == QiblaStage.ready) return;
    }

    if (savedLat != null && savedLng != null && mounted) {
      setState(() {
        _lat = savedLat;
        _lng = savedLng;
        _place = savedName ?? 'المكان المحفوظ';
        _stage = QiblaStage.ready;
      });
      _startCompass();
      _refreshDeclination();
      return;
    }

    // Nothing saved and no permission: say so and ask, instead of quietly
    // computing the qibla from somewhere the user is not.
    setState(() {
      _stage = serviceOn ? QiblaStage.permissionNeeded : QiblaStage.locationOff;
    });
  }

  /// The explanation comes before this, so the system dialog is never the first
  /// thing the user sees.
  Future<void> _locate() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _stage = QiblaStage.locationOff;
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _stage = QiblaStage.denied;
        });
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 20),
      );
      final prefs = await SharedPreferences.getInstance();
      // Name the fix from the bundled list, so the screen can say which place
      // the bearing is for instead of showing bare numbers.
      final name = await _placeName(position.latitude, position.longitude);
      await prefs.setDouble('lat', position.latitude);
      await prefs.setDouble('lng', position.longitude);
      await prefs.setString('place', name);
      ref.read(prayerTimesProvider.notifier).setLocation(
            position.latitude,
            position.longitude,
            name,
          );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _lat = position.latitude;
        _lng = position.longitude;
        _place = name;
        _stage = QiblaStage.ready;
      });
      _startCompass();
      _refreshDeclination();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _say('تعذّر تحديد موقعك دلوقتي. جرّب تاني أو اختار مدينتك.');
    }
  }

  /// The bearing is a true bearing; the magnetometer reads magnetic north. The
  /// difference is the declination at this coordinate, so it is looked up again
  /// whenever the place changes instead of being assumed for one country.
  Future<void> _refreshDeclination() async {
    final lat = _lat;
    final lng = _lng;
    final value = await const CompassService().declination(lat, lng);
    if (!mounted || lat != _lat || lng != _lng) return;
    setState(() => _declination = value);
  }

  void _startCompass() {
    _sub?.cancel();
    _sub = const CompassService().watch().listen((reading) {
      if (!mounted) return;
      if (!reading.available) {
        setState(() => _stage = QiblaStage.sensorMissing);
        return;
      }
      setState(() {
        _heading = _smooth(_heading, reading.heading);
        if (reading.accuracy == CompassAccuracy.low) {
          _wasPoor = true;
          _calibrated = false;
        } else if (_wasPoor) {
          _calibrated = true;
          _wasPoor = false;
        }
        _accuracy = reading.accuracy;
      });
    });
  }

  /// Circular low-pass: the needle follows the sensor but does not twitch with
  /// every reading.
  double _smooth(double current, double next) {
    final turn = QiblaMath.shortestTurn(current, next);
    return (current + turn * 0.22 + 360) % 360;
  }

  void _say(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickCity() async {
    final place = await QiblaPlacePicker.show(context, current: _place);
    if (place == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('lat', place.lat);
    await prefs.setDouble('lng', place.lng);
    await prefs.setString('place', place.name);
    ref.read(prayerTimesProvider.notifier).setLocation(
          place.lat,
          place.lng,
          place.name,
        );
    if (!mounted) return;
    setState(() {
      _lat = place.lat;
      _lng = place.lng;
      _place = place.name;
      _declination = null;
      _stage = QiblaStage.ready;
    });
    _startCompass();
    _refreshDeclination();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('القبلة'),
          actions: [
            if (_stage == QiblaStage.ready || _stage == QiblaStage.sensorMissing)
              IconButton(
                tooltip: 'تحديث موقعي',
                onPressed: _busy ? null : _locate,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              ),
          ],
        ),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    switch (_stage) {
      case QiblaStage.locating:
        return const Center(child: CircularProgressIndicator());
      case QiblaStage.permissionNeeded:
        return _Message(
          icon: Icons.location_on_outlined,
          title: 'محتاجين موقعك عشان نحدد اتجاه القبلة',
          body:
              'بنستخدم موقعك لحساب اتجاه الكعبة من المكان اللي إنت فيه. الموقع بيتحفظ على تليفونك وبيتستخدم كمان لمواقيت الصلاة، ومش بيتبعت لأي حد.',
          primaryLabel: 'اسمح بالوصول للموقع',
          onPrimary: _locate,
          secondaryLabel: 'أو اختار مدينتك',
          onSecondary: _pickCity,
          busy: _busy,
        );
      case QiblaStage.denied:
        return _Message(
          icon: Icons.location_disabled_outlined,
          title: 'الموقع مش مسموح للتطبيق',
          body:
              'من غير الموقع مش هنقدر نحسب اتجاه الكعبة. تقدر تسمح بالموقع من إعدادات التطبيق، أو اختار مدينتك ونجيب الاتجاه منها.',
          primaryLabel: 'افتح إعدادات التطبيق',
          onPrimary: () => Geolocator.openAppSettings(),
          secondaryLabel: 'اختار مدينتك',
          onSecondary: _pickCity,
        );
      case QiblaStage.locationOff:
        return _Message(
          icon: Icons.gps_off_outlined,
          title: 'خدمة الموقع مقفولة',
          body:
              'شغّل خدمة الموقع من إعدادات التليفون، أو اختار مدينتك ونجيب الاتجاه منها.',
          primaryLabel: 'افتح إعدادات الموقع',
          onPrimary: () => Geolocator.openLocationSettings(),
          secondaryLabel: 'اختار مدينتك',
          onSecondary: _pickCity,
        );
      case QiblaStage.sensorMissing:
        return _DialBody(
          bearing: QiblaMath.bearing(_lat, _lng),
          heading: 0,
          distanceKm: QiblaMath.distanceKm(_lat, _lng),
          place: _place,
          accuracy: CompassAccuracy.low,
          live: false,
          note: 'الموبايل ده مفيهوش بوصلة، فالسهم بيقول اتجاه القبلة من الشمال بس. '
              'وجّه الموبايل ناحية الشمال، وبعدين لفّه بمقدار الدرجة اللي فوق.',
          onChangePlace: _pickCity,
        );
      case QiblaStage.ready:
        final bearing = QiblaMath.bearing(_lat, _lng);
        return _DialBody(
          bearing: bearing,
          // The magnetometer reads magnetic north; the bearing is true north.
          // Without a declination the dial can only be honest about which north
          // it is using, so it is left on magnetic and says so below.
          heading: _declination == null
              ? _heading
              : (_heading + _declination!) % 360,
          declination: _declination,
          distanceKm: QiblaMath.distanceKm(_lat, _lng),
          place: _place,
          accuracy: _accuracy,
          live: true,
          calibrating: _accuracy == CompassAccuracy.low,
          calibrated: _calibrated,
          onChangePlace: _pickCity,
        );
    }
  }
}

// ------------------------------------------------------------------ messages

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(26, 20, 26, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.mutedGold.withOpacity(.12),
              ),
              child: Icon(icon, size: 32, color: AppColors.mutedGold),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.7,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : onPrimary,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  backgroundColor: AppColors.deepEmerald,
                ),
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(primaryLabel),
              ),
            ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: onSecondary,
                child: Text(secondaryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------- dial

class _DialBody extends StatelessWidget {
  const _DialBody({
    required this.bearing,
    required this.heading,
    required this.distanceKm,
    this.declination,
    required this.place,
    required this.accuracy,
    required this.live,
    this.calibrating = false,
    this.calibrated = false,
    this.note,
    required this.onChangePlace,
  });

  final double bearing;
  final double heading;
  final double distanceKm;

  /// Null when the platform gave no magnetic model: the dial is then showing
  /// magnetic north and the screen says so.
  final double? declination;
  final String place;
  final CompassAccuracy accuracy;
  final bool live;
  final bool calibrating;
  final bool calibrated;
  final String? note;
  final VoidCallback onChangePlace;

  @override
  Widget build(BuildContext context) {
    final offBy = QiblaMath.shortestTurn(heading, bearing);
    // 3°, not 5°: the frame error this screen used to carry was about 4.6°, so
    // a 5° tolerance could call a mis-aimed phone aligned.
    final aligned = live && offBy.abs() <= 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Column(
        children: [
          if (calibrating)
            _Banner(
              icon: Icons.threesixty,
              text: 'البوصلة محتاجة ضبط: حرّك الموبايل في الهوا على شكل ٨ '
                  'لمدة ثانيتين، ولحد ما الرقم يثبت.',
              tone: _Tone.warn,
            )
          else if (calibrated)
            const _Banner(
              icon: Icons.check_circle_outline,
              text: 'تمام، البوصلة اتظبطت.',
              tone: _Tone.good,
            ),
          if (note != null) _Banner(icon: Icons.info_outline, text: note!),
          const SizedBox(height: 6),
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  painter: _DialPainter(
                    heading: live ? heading : 0,
                    bearing: bearing,
                    aligned: aligned,
                    dim: !live,
                  ),
                ),
                Center(
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '\u2066${arabicDigits(bearing.round())}°\u2069',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: aligned
                            ? AppColors.deepEmerald
                            : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'من الشمال',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            aligned
                ? 'أنت في اتجاه القبلة'
                : live
                    ? 'لفّ الموبايل لحد ما السهم يطلع فوق'
                    : 'وجّه الموبايل ناحية الشمال',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: aligned ? AppColors.deepEmerald : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${arabicDigits(distanceKm.round())} كم للكعبة · $place',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            'القبلة على ${arabicDigits(bearing.round())}° من الشمال',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (declination == null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'الميل المغناطيسي مش متاح على الجهاز ده، فالسهم على الشمال '
                'المغناطيسي مش الحقيقي.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.mutedGold),
              ),
            ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: onChangePlace,
            child: const Text('تغيير المدينة'),
          ),
        ],
      ),
    );
  }
}

enum _Tone { warn, good }

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, this.tone = _Tone.warn});

  final IconData icon;
  final String text;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final color = tone == _Tone.good ? AppColors.deepEmerald : AppColors.mutedGold;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(.35)),
      ),
      child: Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textPrimary),
          ),
        ),
      ]),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.heading,
    required this.bearing,
    required this.aligned,
    required this.dim,
  });

  final double heading;
  final double bearing;
  final bool aligned;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.textSecondary.withOpacity(.28);
    canvas.drawCircle(center, radius, ring);
    canvas.drawCircle(center, radius - 16, ring..strokeWidth = 0.8);

    // The dial turns with the phone: north is drawn where north actually is.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-heading * math.pi / 180);
    for (var i = 0; i < 72; i++) {
      final angle = i * 5 * math.pi / 180;
      final long = i % 9 == 0;
      final outer = radius - 1;
      final inner = radius - (long ? 12 : 6);
      final p = Paint()
        ..strokeWidth = long ? 1.6 : 0.8
        ..color = AppColors.textSecondary.withOpacity(long ? .55 : .28);
      canvas.drawLine(
        Offset(math.sin(angle) * inner, -math.cos(angle) * inner),
        Offset(math.sin(angle) * outer, -math.cos(angle) * outer),
        p,
      );
    }
    const labels = ['شمال', 'شرق', 'جنوب', 'غرب'];
    for (var i = 0; i < 4; i++) {
      final angle = i * 90 * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          // The compass's own words, in a face the app carries: a painter does
          // not inherit the theme's font, and a phone with no Arabic system
          // font would draw these as empty boxes.
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 11,
            fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
            color: AppColors.textSecondary.withOpacity(.75),
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      // Labels stay upright while the dial turns under them.
      final r = radius - 34;
      canvas.save();
      canvas.translate(math.sin(angle) * r, -math.cos(angle) * r);
      canvas.rotate(heading * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.restore();

    // The needle and the Kaaba mark both point at the qibla relative to the top
    // of the phone, which is the direction the user is facing.
    final rel = (bearing - heading) * math.pi / 180;
    final gold = aligned ? AppColors.deepEmerald : AppColors.mutedGold;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rel);

    // The needle sits in the outer band so it never crosses the degrees in the
    // middle of the dial.
    final tip = -radius + 46;
    final base = -radius + 132;
    final needle = Path()
      ..moveTo(0, tip)
      ..lineTo(-15, base)
      ..lineTo(0, base - 16)
      ..lineTo(15, base)
      ..close();
    canvas.drawPath(needle, Paint()..color = gold.withOpacity(dim ? .5 : 1));

    // The Kaaba, drawn as the little cube it is.
    final cube = Rect.fromCenter(
      center: Offset(0, -radius + 26),
      width: 20,
      height: 20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cube, const Radius.circular(4)),
      Paint()..color = gold.withOpacity(dim ? .5 : 1),
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, -radius + 21), width: 20, height: 4),
      Paint()..color = AppColors.cardDark,
    );
    canvas.restore();

    // A pale disc keeps the degrees legible over the ticks.
    canvas.drawCircle(
      center,
      radius * 0.42,
      Paint()..color = AppColors.cardDark.withOpacity(.88),
    );

    // The phone's own facing mark, fixed at the top of the screen.
    final marker = Path()
      ..moveTo(center.dx, center.dy - radius - 4)
      ..lineTo(center.dx - 6, center.dy - radius + 6)
      ..lineTo(center.dx + 6, center.dy - radius + 6)
      ..close();
    canvas.drawPath(
      marker,
      Paint()..color = AppColors.textSecondary.withOpacity(.6),
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading ||
      old.bearing != bearing ||
      old.aligned != aligned ||
      old.dim != dim;
}
