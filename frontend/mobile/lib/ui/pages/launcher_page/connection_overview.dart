import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/connection_monitor.dart';
import 'package:sexy_terminal/ui/pages/launcher_page/launcher_system_overview.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page/tabs/file_browser/file_browser_pane.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page/tabs/resource_monitor/resource_monitor_pane.dart';

class MobileOverview extends StatelessWidget {
  const MobileOverview({
    super.key,
    required this.monitoring,
    required this.onMonitor,
    required this.onFiles,
  });

  final ConnectionMonitor monitoring;
  final VoidCallback onMonitor, onFiles;

  static const _divider = Color(0x14ffffff);
  static const _blue = Color(0xff85b9ff);
  static const _purple = Color(0xffb79aff);

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        ListenableBuilder(
          listenable: monitoring,
          builder: (context, _) {
            final usage = overviewUsage(monitoring);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  _metric(context, 'CPU', Icons.memory, _blue, usage.cpu),
                  const SizedBox(
                    width: 1,
                    height: 88,
                    child: ColoredBox(color: _divider),
                  ),
                  _metric(
                    context,
                    'Memory',
                    Icons.view_week_outlined,
                    _purple,
                    usage.memory,
                  ),
                  const SizedBox(
                    width: 1,
                    height: 88,
                    child: ColoredBox(color: _divider),
                  ),
                  _metric(
                    context,
                    'GPU',
                    Icons.developer_board_outlined,
                    const Color(0xff50d6b3),
                    usage.gpu,
                  ),
                ],
              ),
            );
          },
        ),
        const Divider(height: 1, color: _divider),
        Row(
          children: [
            _tool(
              context,
              'Monitor',
              CupertinoIcons.waveform_path,
              _blue,
              onMonitor,
            ),
            _tool(
              context,
              'File Manager',
              CupertinoIcons.folder,
              _purple,
              onFiles,
            ),
          ],
        ),
      ],
    ),
  );

  Widget _metric(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    List<double?> values,
  ) {
    final value = values.lastOrNull;
    final theme = Theme.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value == null ? '—' : '${value.round()}%',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 36,
              child: UsageSparkline(color: color, values: values),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tool(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    ),
  );
}

class MobileConnectionTool extends StatelessWidget {
  const MobileConnectionTool({
    super.key,
    required this.connection,
    required this.monitor,
  });

  final DaemonConnection connection;
  final bool monitor;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(monitor ? 'Resource Monitor' : 'File Manager')),
    body: SafeArea(
      top: false,
      child: MacosTheme(
        data: MacosThemeData.dark(),
        child: monitor
            ? ResourceMonitorPane(monitoring: connection.monitoring)
            : FileBrowserPane(client: connection.files),
      ),
    ),
  );
}
