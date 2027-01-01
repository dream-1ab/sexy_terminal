import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page/tabs/file_browser/file_browser_pane.dart';

import '../workspace_tab.dart';

class FileBrowserTab extends WorkspaceTab {
  const FileBrowserTab(this.connection);

  static const tabId = 'tool:files';
  final DaemonConnection connection;

  @override
  String get id => tabId;

  @override
  String get title => 'Files';

  @override
  IconData get icon => CupertinoIcons.folder;

  @override
  Widget buildPane(BuildContext context) =>
      FileBrowserPane(client: connection.files);
}
