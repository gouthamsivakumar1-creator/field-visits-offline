import 'dart:math';

import '../../../../../core/network/network_status.dart';
import '../../../domain/entities/visit.dart';
import 'visit_remote_data_source.dart';

/// A local stand-in for the real endpoint. It behaves like a flaky field
/// connection: it fails when the simulated network is off, is slow, and
/// sometimes fails at random even when "online".
class VisitRemoteDataSourceFake implements VisitRemoteDataSource {
  VisitRemoteDataSourceFake({
    required this._network,
    this.failureRate = 0.2,
    this.latency = const Duration(milliseconds: 800),
    Random? random,
  }) : _random = random ?? Random();

  final NetworkStatus _network;
  final double failureRate;
  final Duration latency;
  final Random _random;

  /// What the "server" has stored, keyed by id (so re-uploads are no-ops).
  final Map<String, Visit> received = {};

  @override
  Future<void> upload(Visit visit) async {
    if (!_network.isOnline) throw const VisitConnectionException();
    await Future<void>.delayed(latency);
    if (!_network.isOnline) {
      throw const VisitConnectionException('Connection lost');
    }
    if (_random.nextDouble() < failureRate) {
      throw const VisitServerException('Server error (simulated)');
    }
    received[visit.id] = visit;
  }
}
