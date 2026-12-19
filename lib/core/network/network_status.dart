import 'dart:async';

/// Whether the phone currently has a usable connection.
abstract interface class NetworkStatus {
  bool get isOnline;
  Stream<bool> get onChange;
}

/// A switch you can flip from the app bar to play "lost signal" on an
/// emulator. In production this would wrap `connectivity_plus` plus a real
/// reachability check.
class SimulatedNetworkStatus implements NetworkStatus {
  SimulatedNetworkStatus({this._online = true});

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> get onChange => _controller.stream;

  void setOnline(bool value) {
    if (value == _online) return;
    _online = value;
    _controller.add(value);
  }

  Future<void> dispose() => _controller.close();
}
