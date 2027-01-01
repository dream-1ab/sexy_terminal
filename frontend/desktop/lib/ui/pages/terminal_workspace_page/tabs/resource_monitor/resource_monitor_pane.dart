import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:macos_ui/macos_ui.dart';

import '../../../../../daemon/connection_monitor.dart';
import '../../../../../daemon/generated/monitoring.pb.dart';
import '../../../../widgets/launcher_controls.dart';

class ResourceMonitorPane extends StatefulWidget {
  const ResourceMonitorPane({super.key, required this.monitoring});

  final ConnectionMonitor monitoring;

  @override
  State<ResourceMonitorPane> createState() => _ResourceMonitorPaneState();
}

class _ResourceMonitorPaneState extends State<ResourceMonitorPane> {
  int _rangeMinutes = 1;
  bool _grid = true;
  bool _perCore = false;
  List<SystemSnapshot>? _pausedHistory;

  @override
  void didUpdateWidget(covariant ResourceMonitorPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.monitoring != widget.monitoring) _pausedHistory = null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.monitoring,
    builder: (context, _) => _buildMonitor(context),
  );

  Widget _buildMonitor(BuildContext context) {
    final monitoring = widget.monitoring;
    final history = _pausedHistory ?? monitoring.recent();
    final error = monitoring.error;
    final lastGpuDevices =
        history.reversed
            .where((item) => item.gpus.devices.isNotEmpty)
            .firstOrNull
            ?.gpus
            .devices ??
        const <GpuDevice>[];
    final sample = history.lastOrNull;
    final theme = MacosTheme.of(context);
    final range = _rangeMinutes * 60.0;
    final cutoff =
        (sample?.sampledAtUnixMs.toInt() ?? 0) - (range * 1000).toInt();
    final samples = history
        .where((item) => item.sampledAtUnixMs.toInt() >= cutoff)
        .toList();
    final times = [
      if (sample != null)
        for (final item in samples)
          (item.sampledAtUnixMs - sample.sampledAtUnixMs).toDouble() / 1000,
    ];
    return ColoredBox(
      color: launcherBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text('Overview', style: theme.typography.headline),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MonitorSegments<bool>(
                      value: _grid,
                      labels: const {true: 'Grid', false: 'List'},
                      onChanged: (value) => setState(() => _grid = value),
                    ),
                    _MonitorSegments<int>(
                      value: _rangeMinutes,
                      labels: const {1: '1m', 5: '5m', 15: '15m'},
                      onChanged: (value) =>
                          setState(() => _rangeMinutes = value),
                    ),
                    MacosIconButton(
                      semanticLabel: _pausedHistory == null
                          ? 'Pause charts'
                          : 'Resume charts',
                      icon: MacosIcon(
                        _pausedHistory == null ? Icons.pause : Icons.play_arrow,
                        size: 16,
                      ),
                      onPressed: () => setState(() {
                        _pausedHistory = _pausedHistory == null
                            ? history
                            : null;
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const ColoredBox(color: launcherBorder, child: SizedBox(height: 1)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (error != null)
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SelectableText(error, style: theme.typography.body),
                      PushButton(
                        controlSize: ControlSize.regular,
                        onPressed: monitoring.start,
                        child: const Text('Reconnect'),
                      ),
                    ],
                  ),
                if (sample == null && error == null)
                  Text(
                    'Waiting for resource measurements…',
                    style: theme.typography.body,
                  ),
                if (sample != null) ...[
                  Row(
                    children: [
                      const MacosIcon(Icons.memory, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('System', style: theme.typography.headline),
                      ),
                      _MonitorSegments<bool>(
                        value: _perCore,
                        labels: const {false: 'Summary', true: 'Per core'},
                        onChanged: (value) => setState(() => _perCore = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _ChartPair(
                    grid: _grid,
                    first: _UsageChart(
                      title: 'CPU usage',
                      color: const Color(0xff78adff),
                      times: times,
                      range: range,
                      samples: [
                        for (final item in samples)
                          item.hasCpu() ? item.cpu.usagePercent : null,
                      ],
                      coreSamples: _perCore
                          ? [
                              for (
                                var index = 0;
                                index <
                                    sample.cpu.logicalCpuUsagePercent.length;
                                index++
                              )
                                [
                                  for (final item in samples)
                                    item.cpu.logicalCpuUsagePercent.length >
                                            index
                                        ? item.cpu.logicalCpuUsagePercent[index]
                                        : null,
                                ],
                            ]
                          : const [],
                    ),
                    second: _UsageChart(
                      title: 'System RAM',
                      color: const Color(0xffb39af6),
                      times: times,
                      range: range,
                      samples: [
                        for (final item in samples)
                          _memoryPercent(
                            item.memory.usedBytes.toDouble(),
                            item.memory.totalBytes.toDouble(),
                          ),
                      ],
                      memoryUsage: [
                        for (final item in samples)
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
                      child: _GpuDiagnosticMessage(
                        diagnostic: sample.gpuDiagnostic,
                      ),
                    ),
                  for (final device in lastGpuDevices) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const MacosIcon(
                          Icons.developer_board_outlined,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            device.name.isEmpty ? device.id : device.name,
                            style: theme.typography.headline,
                          ),
                        ),
                        if (sample.gpus.devices.isEmpty)
                          Text('Last reading', style: theme.typography.caption1)
                        else if (device.hasFanSpeedPercent())
                          Text(
                            'Fan ${device.fanSpeedPercent.round()}%',
                            style: theme.typography.caption1,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ..._gpuCharts(device, samples, times, range),
                  ],
                ],
              ],
            ),
          ),
          ColoredBox(
            color: launcherPanel,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  LauncherStatusDot(
                    active:
                        _pausedHistory == null &&
                        error == null &&
                        sample != null,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    error != null
                        ? 'Disconnected'
                        : _pausedHistory != null
                        ? 'Paused'
                        : sample == null
                        ? 'Connecting…'
                        : 'Live',
                    style: theme.typography.caption2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _gpuCharts(
    GpuDevice current,
    List<SystemSnapshot> history,
    List<double> times,
    double range,
  ) {
    final devices = [
      for (final item in history)
        item.gpus.devices
            .where((device) => device.id == current.id)
            .firstOrNull,
    ];
    return [
      _ChartPair(
        grid: _grid,
        first: _UsageChart(
          title: 'GPU usage',
          color: const Color(0xff5ad5af),
          times: times,
          range: range,
          samples: [
            for (final device in devices)
              device != null && device.hasUtilizationPercent()
                  ? device.utilizationPercent
                  : null,
          ],
        ),
        second: _UsageChart(
          title: 'GPU VRAM usage',
          color: const Color(0xfff7b370),
          times: times,
          range: range,
          samples: [
            for (final device in devices)
              device != null && device.hasMemoryUsedBytes()
                  ? _memoryPercent(
                      device.memoryUsedBytes.toDouble(),
                      device.memoryTotalBytes.toDouble(),
                    )
                  : null,
          ],
          memoryUsage: [
            for (final device in devices)
              device != null && device.hasMemoryUsedBytes()
                  ? _memoryUsage(
                      device.memoryUsedBytes.toDouble(),
                      device.memoryTotalBytes.toDouble(),
                    )
                  : null,
          ],
        ),
      ),
      const SizedBox(height: 10),
      _ChartPair(
        grid: _grid,
        first: _UsageChart(
          title: 'GPU temperature',
          color: const Color(0xfff392a2),
          unit: ' °C',
          times: times,
          range: range,
          samples: [
            for (final device in devices)
              device != null && device.hasTemperatureCelsius()
                  ? device.temperatureCelsius
                  : null,
          ],
        ),
        second: _UsageChart(
          title: 'GPU power draw',
          color: const Color(0xff69c7de),
          unit: ' W',
          times: times,
          range: range,
          samples: [
            for (final device in devices)
              device != null && device.hasPowerWatts()
                  ? device.powerWatts
                  : null,
          ],
        ),
      ),
    ];
  }
}

class _MonitorSegments<T extends Object> extends StatelessWidget {
  const _MonitorSegments({
    required this.value,
    required this.labels,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> labels;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSlidingSegmentedControl<T>(
    groupValue: value,
    backgroundColor: launcherPanel,
    thumbColor: const Color(0xff444444),
    children: {
      for (final entry in labels.entries)
        entry.key: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          child: Text(
            entry.value,
            style: MacosTheme.of(context).typography.caption1,
          ),
        ),
    },
    onValueChanged: (value) {
      if (value != null) onChanged(value);
    },
  );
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
  const _ChartPair({
    required this.first,
    required this.second,
    required this.grid,
  });

  final bool grid;

  final Widget first, second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (!grid || constraints.maxWidth < 420) {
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
    required this.range,
    required this.color,
    this.unit = '%',
    this.memoryUsage,
    this.coreSamples = const [],
  });

  final String title;
  final List<double> times;
  final List<double?> samples;
  final List<String?>? memoryUsage;
  final List<List<double?>> coreSamples;
  final String unit;
  final Color color;
  final double range;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    final latest = samples.lastOrNull;
    final peak = samples
        .whereType<double>()
        .where((value) => value.isFinite)
        .fold(0.0, math.max);
    final summary = latest == null || !latest.isFinite
        ? 'Unavailable'
        : _formatValue(latest);
    final ceiling = unit == '%'
        ? 100.0
        : math.max(100.0, (peak / 100).ceil() * 100.0);
    final caption = theme.typography.caption1;
    final gridColor = const Color(0x20ffffff);
    final series = coreSamples.isEmpty ? [samples] : coreSamples;
    final plotted = [
      for (final (index, values) in series.indexed)
        if (values.any((value) => value != null && value.isFinite)) index,
    ];
    final charts = [
      for (final index in plotted) _series(series[index], index, ceiling),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: launcherPanel,
        border: Border.all(color: launcherBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 7,
              runSpacing: 3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.square_rounded, color: color, size: 9),
                Text(title, style: theme.typography.caption1),
                Text(summary, style: theme.typography.headline),
                if (memoryUsage?.lastOrNull ??
                        (coreSamples.isNotEmpty
                            ? 'Avg · ${coreSamples.length} logical cores'
                            : latest == null
                            ? null
                            : 'Peak ${_formatValue(peak)}')
                    case final details?)
                  Text(details, style: caption),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 148,
              child: LineChart(
                LineChartData(
                  minX: -range,
                  maxX: 0,
                  minY: 0,
                  maxY: ceiling,
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: ceiling / 2,
                        reservedSize: 38,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text('${value.round()}', style: caption),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: range / 2,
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
                    distanceCalculator: (pointer, point) => coreSamples.isEmpty
                        ? (pointer.dx - point.dx).abs()
                        : (pointer - point).distance,
                    mouseCursorResolver: (_, response) =>
                        response?.lineBarSpots?.isNotEmpty == true
                        ? SystemMouseCursors.precise
                        : MouseCursor.defer,
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      tooltipBorder: BorderSide(color: gridColor),
                      getTooltipColor: (_) => theme.canvasColor,
                      getTooltipItems: (points) {
                        int? nearest;
                        if (coreSamples.isNotEmpty && points.isNotEmpty) {
                          nearest = 0;
                          double distance(LineBarSpot point) =>
                              point is TouchLineBarSpot
                              ? point.distance
                              : double.infinity;
                          for (var index = 1; index < points.length; index++) {
                            if (distance(points[index]) <
                                distance(points[nearest!]))
                              nearest = index;
                          }
                        }
                        return [
                          for (final (index, point) in points.indexed)
                            if (nearest != null && index != nearest)
                              null
                            else
                              LineTooltipItem(
                                [
                                  if (coreSamples.isNotEmpty)
                                    'Core ${plotted[point.barIndex] + 1} · ${point.y.toStringAsFixed(1)}%'
                                  else
                                    '${point.y.toStringAsFixed(1)}$unit',
                                  _timeLabel(point.x),
                                  ?memoryUsage?[point.spotIndex],
                                ].join('\n'),
                                caption.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: coreSamples.isEmpty
                                      ? caption.color
                                      : _coreColor(plotted[point.barIndex]),
                                ),
                              ),
                        ];
                      },
                    ),
                  ),
                  gridData: FlGridData(
                    horizontalInterval: ceiling / 4,
                    verticalInterval: range / 4,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: gridColor, strokeWidth: 1),
                    getDrawingVerticalLine: (_) => FlLine(
                      color: gridColor,
                      strokeWidth: 1,
                      dashArray: [3, 4],
                    ),
                  ),
                  lineBarsData: charts,
                ),
                duration: Duration.zero,
              ),
            ),
            if (coreSamples.isNotEmpty) ...[
              const SizedBox(height: 6),
              const ColoredBox(
                color: launcherBorder,
                child: SizedBox(height: 1),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  for (final (index, readings) in coreSamples.indexed)
                    SizedBox(
                      width: 94,
                      child: Row(
                        children: [
                          Icon(
                            Icons.square_rounded,
                            color: _coreColor(index),
                            size: 9,
                          ),
                          const SizedBox(width: 5),
                          Text('Core ${index + 1}', style: caption),
                          const Spacer(),
                          Text(
                            switch (readings.lastOrNull) {
                              final value? when value.isFinite =>
                                '${value.round()}%',
                              _ => '—',
                            },
                            style: caption.copyWith(
                              color: _coreColor(index),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  LineChartBarData _series(List<double?> values, int index, double ceiling) {
    final accent = coreSamples.isEmpty ? color : _coreColor(index);
    return LineChartBarData(
      spots: [
        for (final (index, sample) in values.indexed)
          if (sample == null || !sample.isFinite)
            FlSpot.nullSpot
          else
            FlSpot(times[index], sample.clamp(0, ceiling).toDouble()),
      ],
      color: accent,
      barWidth: coreSamples.isEmpty ? 1.8 : 1.2,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: coreSamples.isEmpty,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.35),
            accent.withValues(alpha: 0.02),
          ],
        ),
      ),
    );
  }

  Color _coreColor(int index) =>
      HSVColor.fromAHSV(1, (210 + index * 137.5) % 360, 0.55, 0.95).toColor();

  String _formatValue(double value) =>
      '${value.toStringAsFixed(unit == ' °C' ? 1 : 0)}$unit';

  String _timeLabel(double seconds) {
    final elapsed = seconds.round().abs();
    if (elapsed == 0) return 'Now';
    return elapsed >= 60 ? '${elapsed ~/ 60}m ago' : '${elapsed}s ago';
  }
}
