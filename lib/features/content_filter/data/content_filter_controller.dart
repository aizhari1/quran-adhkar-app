import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the device-wide filter is actually doing right now.
///
/// The switch on the screen reads this, never a saved preference: a saved "on"
/// that the system has since revoked is the exact lie this screen exists to
/// avoid.
enum ContentFilterState {
  /// Switched off.
  off,

  /// Switched on, but the tunnel is not up — the permission was revoked, or
  /// another VPN took over.
  waiting,

  /// The tunnel is up and answering DNS.
  on,
}

class ContentFilterController extends ChangeNotifier {
  static const _channel = MethodChannel('athkar/content_filter');

  ContentFilterState _state = ContentFilterState.off;
  ContentFilterState get state => _state;

  bool get isOn => _state == ContentFilterState.on;

  /// Reads the service, not the preference.
  Future<void> refresh() async {
    try {
      _apply(await _channel.invokeMethod<String>('status'));
    } on PlatformException {
      _state = ContentFilterState.off;
      notifyListeners();
    } on MissingPluginException {
      _state = ContentFilterState.off;
      notifyListeners();
    }
  }

  void _apply(String? raw) {
    final next = switch (raw) {
      'on' => ContentFilterState.on,
      'waiting' => ContentFilterState.waiting,
      _ => ContentFilterState.off,
    };
    if (next == _state) return;
    _state = next;
    notifyListeners();
  }

  /// Switches it on, asking for the system's VPN consent first when the phone
  /// has not been asked yet. Returns false when the user declined.
  Future<bool> turnOn() async {
    final granted =
        await _channel.invokeMethod<bool>('requestPermission') ?? false;
    if (!granted) {
      await refresh();
      return false;
    }
    _apply(await _channel.invokeMethod<String>('start'));
    return _state == ContentFilterState.on;
  }

  Future<void> turnOff() async {
    _apply(await _channel.invokeMethod<String>('stop'));
  }
}
