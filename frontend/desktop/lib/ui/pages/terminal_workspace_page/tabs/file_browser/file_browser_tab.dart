import 'package:flutter/material.dart';

import '../../../../../daemon/connection.dart';
import 'file_browser_pane.dart';
import '../../workspace_tab.dart';

class FileBrowserTab extends WorkspaceTab {
  FileBrowserTab(this.connection);

  final DaemonConnection connection;

  @override
  String get id => 'file-browser';
  @override
  String get title => 'File browser';
  @override
  IconData get icon => Icons.folder_outlined;
  @override
  Widget buildContent(BuildContext context) =>
      FileBrowserPane(client: connection.files);
}
