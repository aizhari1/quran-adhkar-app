import 'dart:async';

import 'package:flutter/services.dart';

/// How much the magnetometer trusts itself right now.
enum CompassAccuracy { low, medium, high }

/// One reading from the device compass.
class CompassReading {
  const CompassReading({
    required this.heading,
    required this.accuracy,
    this.available = true,
  });

  /// Degrees clockwise from magnetic north, 0-360.
  final double heading;
  final CompassAccuracy accuracy;

  /// False when the phone has no usable magnetic sensor.
  final bool available;

  CompassReading copyWith({double? heading, CompassAccuracy? accuracy}) =>
      CompassReading(
        heading: heading ?? this.heading,
        accuracy: accuracy ?? this.accuracy,
        available: available,
      );
}

/// The platform compass.
///
/// Android streams the fused rotation vector; a phone without a magnetometer
/// reports `available: false` once and the stream closes, which is the screen's
/// cue to explain that this device cannot show a live needle.
class CompassService {
  const CompassService();

  static const EventChannel _channel = EventChannel('athkar/compass');

  static const MethodChannel _geomag = MethodChannel('athkar/geomag');

  /// Magnetic declination in degrees east of true north at [lat]/[lng], taken
  /// from the platform's World Magnetic Model, so it follows the coordinate
  /// rather than assuming one country's value.
  ///
  /// Returns null when the platform cannot answer. Callers must treat null as
  /// "no correction available" and say so, never as zero.
  Future<double?> declination(double lat, double lng) async {
    try {
      final value = await _geomag.invokeMethod<double>(
          'declination', <String, double>{'lat': lat, 'lng': lng});
      if (value == null || value.isNaN || value.isInfinite) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  Stream<CompassReading> watch() {
    late StreamController<CompassReading> controller;
    StreamSubscription<dynamic>? sub;
    var closed = false;

    void emit(CompassReading reading) {
      if (!closed) controller.add(reading);
    }

    controller = StreamController<CompassReading>(
      onListen: () {
        sub = _channel.receiveBroadcastStream().listen(
          (dynamic event) {
            final map = (event as Map).cast<Object?, Object?>();
            final available = map['available'] == true;
            if (!available) {
              emit(const CompassReading(
                heading: 0,
                accuracy: CompassAccuracy.low,
                available: false,
              ));
              return;
            }
            final heading = (map['heading'] as num?)?.toDouble();
            if (heading == null) return;
            final status = (map['accuracy'] as num?)?.toInt() ?? 0;
            emit(CompassReading(
              heading: heading % 360,
              accuracy: status >= 3
                  ? CompassAccuracy.high
                  : status == 2
                      ? CompassAccuracy.medium
                      : CompassAccuracy.low,
            ));
          },
          onError: (Object _) => emit(const CompassReading(
            heading: 0,
            accuracy: CompassAccuracy.low,
            available: false,
          )),
          onDone: () {},
          cancelOnError: false,
        );
      },
      onCancel: () {
        closed = true;
        sub?.cancel();
      },
    );
    return controller.stream;
  }
}
