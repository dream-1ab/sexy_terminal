import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sexy_terminal/daemon/connection_monitor.dart';
import 'package:sexy_terminal/daemon/generated/monitoring.pb.dart';

void main() {
  test('shares one stream and keeps recent readings across retry', () async {
    final first = StreamController<SystemSnapshot>(sync: true);
    final second = StreamController<SystemSnapshot>(sync: true);
    var watches = 0;
    final monitor = ConnectionMonitor(
      () => (watches++ == 0 ? first : second).stream,
    );
    addTearDown(monitor.dispose);

    monitor.start();
    monitor.start();
    expect(watches, 1);

    first.add(SystemSnapshot(sampledAtUnixMs: Int64(1000)));
    first.add(SystemSnapshot(sampledAtUnixMs: Int64(2000)));
    final pausedView = monitor.recent();
    await first.close();
    expect(monitor.error, isNotNull);

    monitor.start();
    second.add(SystemSnapshot(sampledAtUnixMs: Int64(2000)));
    second.add(SystemSnapshot(sampledAtUnixMs: Int64(3000)));
    expect(watches, 2);
    expect(monitor.error, isNull);
    expect(monitor.recent(), hasLength(3));
    expect(pausedView, hasLength(2));

    second.add(SystemSnapshot(sampledAtUnixMs: Int64(902000)));
    expect(monitor.recent().map((sample) => sample.sampledAtUnixMs.toInt()), [
      2000,
      3000,
      902000,
    ]);
    expect(monitor.recent(limit: 1).single.sampledAtUnixMs.toInt(), 902000);

    await monitor.close();
    monitor.start();
    expect(monitor.recent(), isEmpty);
    expect(watches, 2);
    await second.close();
  });
}
