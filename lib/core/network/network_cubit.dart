import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'network_status.dart';

/// App-level cubit: exposes the (simulated) connection to the UI and lets the
/// demo toggle it. State is `true` when online.
class NetworkCubit extends Cubit<bool> {
  NetworkCubit({required this._network}) : super(_network.isOnline) {
    _subscription = _network.onChange.listen((online) {
      if (!isClosed) emit(online);
    });
  }

  final SimulatedNetworkStatus _network;
  late final StreamSubscription<bool> _subscription;

  void toggle() => _network.setOnline(!state);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
