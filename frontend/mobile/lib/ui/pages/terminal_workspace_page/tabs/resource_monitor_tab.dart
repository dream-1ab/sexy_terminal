import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page/tabs/resource_monitor/resource_monitor_pane.dart';

import '../workspace_tab.dart';

class ResourceMonitorTab extends WorkspaceTab {
  const ResourceMonitorTab(this.connection);

  static const tabId = 'tool:monitor';
  final DaemonConnection connection;

  @override
  String get id => tabId;

  @override
  String get title => 'Monitor';

  @override
  IconData get icon => CupertinoIcons.waveform_path;

  @override
  Widget buildPane(BuildContext context) =>
      ResourceMonitorPane(monitoring: connection.monitoring);
}
