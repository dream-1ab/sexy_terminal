import 'package:flutter/material.dart';

import '../../../../../daemon/connection.dart';
import 'resource_monitor_pane.dart';
import '../../workspace_tab.dart';

class ResourceMonitorTab extends WorkspaceTab {
  ResourceMonitorTab(this.connection);

  final DaemonConnection connection;

  @override
  String get id => 'resource-monitor';
  @override
  String get title => 'Resource monitor';
  @override
  IconData get icon => Icons.monitor_heart_outlined;
  @override
  Widget buildContent(BuildContext context) =>
      ResourceMonitorPane(monitoring: connection.monitoring);
}
