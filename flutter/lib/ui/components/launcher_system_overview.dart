import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../daemon/connection_monitor.dart';
import '../../daemon/generated/monitoring.pb.dart';
import 'launcher_controls.dart';

class LauncherSystemOverview extends StatelessWidget {
  const LauncherSystemOverview({super.key, required this.monitoring});

  final ConnectionMonitor monitoring;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: monitoring,
    builder: (context, _) {
      final samples = monitoring.recent(limit: 30);
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: launcherPanel,
            border: Border.all(color: launcherBorder),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            children: [
              _UsageTile(
                label: 'CPU',
                icon: Icons.memory,
                color: const Color(0xff76abef),
                values: [
                  for (final sample in samples)
                    sample.hasCpu() ? sample.cpu.usagePercent : null,
                ],
              ),
              const ColoredBox(
                color: launcherBorder,
                child: SizedBox(width: 1, height: 48),
              ),
              _UsageTile(
                label: 'Memory',
                icon: Icons.view_week_outlined,
                color: const Color(0xffb5a0ec),
                values: [
                  for (final sample in samples)
                    sample.memory.totalBytes.toDouble() > 0
                        ? 100 *
                              sample.memory.usedBytes.toDouble() /
                              sample.memory.totalBytes.toDouble()
                        : null,
                ],
              ),
              const ColoredBox(
                color: launcherBorder,
                child: SizedBox(width: 1, height: 48),
              ),
              _UsageTile(
                label: 'GPU',
                icon: Icons.developer_board_outlined,
                color: const Color(0xff83c7a6),
                values: [for (final sample in samples) _peakGpuUsage(sample)],
              ),
            ],
          ),
        ),
      );
    },
  );

  double? _peakGpuUsage(SystemSnapshot sample) {
    double? value;
    for (final device in sample.gpus.devices) {
      if (device.hasUtilizationPercent() &&
          (value == null || device.utilizationPercent > value)) {
        value = device.utilizationPercent;
      }
    }
    return value;
  }
}

class _UsageTile extends StatelessWidget {
  const _UsageTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.values,
  });

  final String label;
  final IconData icon;
  final Color color;
  final List<double?> values;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    final value = values.lastOrNull;
    const labelColor = Color(0xffb5b5b5);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 14, color: labelColor),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption1.copyWith(
                            color: labelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value == null ? '—' : '${value.round()}%',
                    style: theme.typography.title2.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: SizedBox(
                height: 48,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: 100,
                    minX: 0,
                    maxX: 29,
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (final (index, value) in values.indexed)
                            if (value != null)
                              FlSpot(
                                (30 - values.length + index).toDouble(),
                                value,
                              )
                            else
                              FlSpot.nullSpot,
                        ],
                        color: color,
                        barWidth: 1.5,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              color.withValues(alpha: 0.25),
                              color.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  duration: Duration.zero,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
