import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'generated/monitoring.pb.dart';

/// Owns the monitoring stream and recent samples for one daemon connection.
class ConnectionMonitor extends ChangeNotifier {
  ConnectionMonitor(this._watch);

  static const _retention = Duration(minutes: 15);
  static const _maxSamples = 901;
  static const _retryDelay = Duration(seconds: 5);

  final Stream<SystemSnapshot> Function() _watch;
  final _samples = Queue<SystemSnapshot>();
  StreamSubscription<SystemSnapshot>? _subscription;
  Timer? _retry;
  bool _closed = false;
  String? _error;

  String? get error => _error;

  List<SystemSnapshot> recent({int limit = _maxSamples}) => List.unmodifiable(
    _samples.skip((_samples.length - limit).clamp(0, _samples.length)),
  );

  void start() {
    if (_closed || _subscription != null) return;
    _retry?.cancel();
    _retry = null;
    try {
      _subscription = _watch().listen(
        _record,
        onError: (Object error) =>
            _disconnected('Monitoring unavailable: $error'),
        onDone: () => _disconnected('Monitoring disconnected.'),
        cancelOnError: true,
      );
    } catch (error) {
      _disconnected('Monitoring unavailable: $error');
    }
  }

  void _record(SystemSnapshot sample) {
    if (_closed) return;
    final timestamp = sample.sampledAtUnixMs.toInt();
    final cutoff = timestamp - _retention.inMilliseconds;
    if (_samples.isNotEmpty &&
        _samples.last.sampledAtUnixMs >= sample.sampledAtUnixMs) {
      // The daemon can replay its latest reading when the stream reconnects.
      if (_error != null) {
        _error = null;
        notifyListeners();
      }
      return;
    }
    while (_samples.isNotEmpty &&
        (_samples.length >= _maxSamples ||
            _samples.first.sampledAtUnixMs.toInt() < cutoff)) {
      _samples.removeFirst();
    }
    _samples.addLast(sample);
    _error = null;
    notifyListeners();
  }

  void _disconnected(String message) {
    if (_closed) return;
    _subscription = null;
    _error = message;
    _retry ??= Timer(_retryDelay, start);
    notifyListeners();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _retry?.cancel();
    _retry = null;
    final subscription = _subscription;
    _subscription = null;
    _samples.clear();
    _error = null;
    notifyListeners();
    await subscription?.cancel();
  }
}
