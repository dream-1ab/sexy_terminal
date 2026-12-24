import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:macos_ui/macos_ui.dart';

import '../../daemon/generated/monitoring.pbgrpc.dart';

class ResourceMonitorPane extends StatefulWidget {
  const ResourceMonitorPane({super.key, required this.client});

  final SystemMonitorClient client;

  @override
  State<ResourceMonitorPane> createState() => _ResourceMonitorPaneState();
}

class _ResourceMonitorPaneState extends State<ResourceMonitorPane> {
  static const _historyLength = 60;
  final _history = <SystemSnapshot>[];
  List<GpuDevice> _lastGpuDevices = const [];
  StreamSubscription<SystemSnapshot>? _stream;
  String? _error;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  void _watch() {
    _stream = widget.client
        .watch(MonitorRequest())
        .listen(
          (sample) {
            if (!mounted) return;
            setState(() {
              if (_history.length == _historyLength) _history.removeAt(0);
              _history.add(sample);
              if (sample.gpus.devices.isNotEmpty) {
                _lastGpuDevices = sample.gpus.devices;
              }
            });
          },
          onError: (Object error) {
            if (mounted) {
              setState(() => _error = 'Monitoring unavailable: $error');
            }
          },
          onDone: () {
            if (mounted) {
              setState(() => _error ??= 'Monitoring disconnected.');
            }
          },
          cancelOnError: true,
        );
  }

  @override
  void dispose() {
    unawaited(_stream?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sample = _history.lastOrNull;
    final theme = MacosTheme.of(context);
    final times = [
      if (sample != null)
        for (final item in _history)
          (item.sampledAtUnixMs - sample.sampledAtUnixMs).toDouble() / 1000,
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_error case final error?)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              SelectableText(error, style: theme.typography.body),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: () {
                  setState(() {
                    _error = null;
                    _history.clear();
                    _lastGpuDevices = const [];
                  });
                  _watch();
                },
                child: const Text('Reconnect'),
              ),
            ],
          ),
        if (sample == null && _error == null)
          Text(
            'Waiting for resource measurements…',
            style: theme.typography.body,
          ),
        if (sample != null) ...[
          _ChartPair(
            first: _UsageChart(
              title: 'CPU usage',
              times: times,
              samples: [
                for (final item in _history)
                  if (item.hasCpu()) item.cpu.usagePercent else null,
              ],
            ),
            second: _UsageChart(
              title: 'System RAM',
              times: times,
              samples: [
                for (final item in _history)
                  _memoryPercent(
                    item.memory.usedBytes.toDouble(),
                    item.memory.totalBytes.toDouble(),
                  ),
              ],
              memoryUsage: [
                for (final item in _history)
                  _memoryUsage(
                    item.memory.usedBytes.toDouble(),
                    item.memory.totalBytes.toDouble(),
                  ),
              ],
            ),
          ),
          if (sample.gpus.devices.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _GpuDiagnosticMessage(diagnostic: sample.gpuDiagnostic),
            ),
          for (final device in _lastGpuDevices)
            Column(
              key: ValueKey(device.id),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                Text(
                  device.name.isEmpty ? device.id : device.name,
                  style: theme.typography.headline,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    if (sample.gpus.devices.isEmpty)
                      Text('Last reading', style: theme.typography.caption1),
                    Text(
                      device.hasTemperatureCelsius()
                          ? 'Temperature ${device.temperatureCelsius.toStringAsFixed(1)} °C'
                          : 'Temperature not reported',
                      style: theme.typography.caption1,
                    ),
                    Text(
                      device.hasFanSpeedPercent()
                          ? 'Fan ${device.fanSpeedPercent.toStringAsFixed(0)}%'
                          : 'Fan speed not reported',
                      style: theme.typography.caption1,
                    ),
                    Text(
                      device.hasPowerWatts()
                          ? 'Power ${device.powerWatts.toStringAsFixed(1)} W'
                          : 'Power draw not reported',
                      style: theme.typography.caption1,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _gpuCharts(device, times),
                if (sample.gpus.devices.isNotEmpty &&
                    (!device.hasUtilizationPercent() ||
                        !device.hasMemoryUsedBytes() ||
                        device.memoryTotalBytes.toInt() <= 0))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'The GPU driver omitted the readings marked Unavailable.',
                      style: theme.typography.caption1,
                    ),
                  ),
              ],
            ),
        ],
      ],
    );
  }

  Widget _gpuCharts(GpuDevice current, List<double> times) {
    final devices = [
      for (final item in _history)
        item.gpus.devices
            .where((device) => device.id == current.id)
            .firstOrNull,
    ];
    return _ChartPair(
      first: _UsageChart(
        title: 'GPU usage',
        times: times,
        samples: [
          for (final device in devices)
            if (device != null && device.hasUtilizationPercent())
              device.utilizationPercent
            else
              null,
        ],
      ),
      second: _UsageChart(
        title: 'VRAM',
        times: times,
        samples: [
          for (final device in devices)
            if (device != null && device.hasMemoryUsedBytes())
              _memoryPercent(
                device.memoryUsedBytes.toDouble(),
                device.memoryTotalBytes.toDouble(),
              )
            else
              null,
        ],
        memoryUsage: [
          for (final device in devices)
            if (device != null && device.hasMemoryUsedBytes())
              _memoryUsage(
                device.memoryUsedBytes.toDouble(),
                device.memoryTotalBytes.toDouble(),
              )
            else
              null,
        ],
      ),
    );
  }
}

class _GpuDiagnosticMessage extends StatelessWidget {
  const _GpuDiagnosticMessage({required this.diagnostic});

  final GpuDiagnostic diagnostic;

  @override
  Widget build(BuildContext context) {
    final typography = MacosTheme.of(context).typography;
    final (title, action) = switch (diagnostic.reason) {
      GpuDiagnostic_Reason.UNSUPPORTED_PLATFORM => (
        'Live GPU monitoring is unsupported on this host',
        'Connection details can still show the GPU model when the OS reports it.',
      ),
      GpuDiagnostic_Reason.TOOL_NOT_FOUND => (
        'The daemon could not find nvidia-smi',
        'Make nvidia-smi available on the daemon’s PATH, then restart the daemon. '
            'On WSL, check /usr/lib/wsl/lib/nvidia-smi and the NVIDIA driver on the Windows host.',
      ),
      GpuDiagnostic_Reason.TOOL_FAILED => (
        'nvidia-smi failed on the daemon host',
        'Run nvidia-smi as the daemon user and check the NVIDIA driver and GPU access on that host.',
      ),
      GpuDiagnostic_Reason.TOOL_TIMED_OUT => (
        'nvidia-smi did not respond in time',
        'Run nvidia-smi on the daemon host and check whether the driver is responding. The daemon will retry.',
      ),
      GpuDiagnostic_Reason.NO_DEVICES => (
        'nvidia-smi reported no GPUs',
        'Check that the NVIDIA GPU is visible to the daemon. For WSL or a container, check GPU passthrough.',
      ),
      GpuDiagnostic_Reason.INVALID_OUTPUT => (
        'The daemon could not read the nvidia-smi output',
        'Check that the daemon runs the NVIDIA-provided nvidia-smi and that its GPU query returns CSV.',
      ),
      _ => (
        'The daemon reported no GPU readings',
        'Reconnect with a daemon that reports GPU diagnostics to see the cause.',
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: typography.headline),
        if (diagnostic.detail.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SelectableText(diagnostic.detail, style: typography.body),
          ),
        const SizedBox(height: 4),
        SelectableText(action, style: typography.caption1),
      ],
    );
  }
}

double? _memoryPercent(double used, double total) =>
    total > 0 ? used / total * 100 : null;

String? _memoryUsage(double used, double total) {
  if (total <= 0) return null;
  const gib = 1024 * 1024 * 1024;
  return '${(used / gib).toStringAsFixed(1)} / ${(total / gib).toStringAsFixed(1)} GiB';
}

class _ChartPair extends StatelessWidget {
  const _ChartPair({required this.first, required this.second});

  final Widget first, second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 370) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 12), second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      );
    },
  );
}

class _UsageChart extends StatelessWidget {
  const _UsageChart({
    required this.title,
    required this.times,
    required this.samples,
    this.memoryUsage,
  });

  final String title;
  final List<double> times;
  final List<double?> samples;
  final List<String?>? memoryUsage;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    final latest = samples.last;
    final summary = latest == null || !latest.isFinite
        ? 'Unavailable'
        : '${latest.round()}%';
    final caption = theme.typography.caption1;
    final labelColor = caption.color ?? theme.primaryColor;
    final gridColor = labelColor.withValues(alpha: 0.17);
    final spots = [
      for (final (index, sample) in samples.indexed)
        if (sample == null ||
            !sample.isFinite ||
            times[index] < -60 ||
            times[index] > 0)
          FlSpot.nullSpot
        else
          FlSpot(times[index], sample.clamp(0, 100).toDouble()),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.canvasColor,
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$title · $summary', style: theme.typography.headline),
            Text(memoryUsage?.last ?? ' ', style: theme.typography.caption1),
            const SizedBox(height: 6),
            SizedBox(
              height: 148,
              child: LineChart(
                LineChartData(
                  minX: -60,
                  maxX: 0,
                  minY: 0,
                  maxY: 100,
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 25,
                        reservedSize: 38,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text('${value.round()}%', style: caption),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 15,
                        reservedSize: 24,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          space: 6,
                          fitInside: SideTitleFitInsideData.fromTitleMeta(
                            meta,
                            distanceFromEdge: 0,
                          ),
                          child: Text(_timeLabel(value), style: caption),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    border: Border(
                      left: BorderSide(color: gridColor),
                      bottom: BorderSide(color: gridColor),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    mouseCursorResolver: (_, response) =>
                        response?.lineBarSpots?.isNotEmpty == true
                        ? SystemMouseCursors.precise
                        : MouseCursor.defer,
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      tooltipBorder: BorderSide(color: gridColor),
                      getTooltipColor: (_) => theme.canvasColor,
                      getTooltipItems: (points) => [
                        for (final point in points)
                          LineTooltipItem(
                            [
                              '${point.y.toStringAsFixed(1)}% · ${_timeLabel(point.x)}',
                              ?memoryUsage?[point.spotIndex],
                            ].join('\n'),
                            caption.copyWith(fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  ),
                  gridData: FlGridData(
                    horizontalInterval: 25,
                    verticalInterval: 15,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: gridColor, strokeWidth: 1),
                    getDrawingVerticalLine: (_) => FlLine(
                      color: gridColor,
                      strokeWidth: 1,
                      dashArray: [3, 4],
                    ),
                  ),
                  lineBarsData: [
                    if (spots.any((spot) => spot != FlSpot.nullSpot))
                      LineChartBarData(
                        spots: spots,
                        color: theme.primaryColor,
                        barWidth: 2,
                        belowBarData: BarAreaData(
                          show: true,
                          color: theme.primaryColor.withValues(alpha: 0.09),
                        ),
                        dotData: FlDotData(
                          checkToShowDot: (spot, _) => spot == spots.last,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 2,
                            color: theme.primaryColor,
                            strokeWidth: 0,
                          ),
                        ),
                      ),
                  ],
                ),
                duration: Duration.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(double seconds) =>
      seconds.round() == 0 ? 'Now' : '−${seconds.round().abs()}s';
}
