import 'dart:io';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../daemon/connection.dart';
import '../widgets/launcher_controls.dart';
import '../window_navigator.dart';
import 'launcher_page/connection_content.dart';
import 'launcher_page/connection_editor.dart';
import 'launcher_page/connection_sidebar.dart';
import 'launcher_page/launcher_settings.dart';

class LauncherPage extends StatefulWidget {
  const LauncherPage({super.key, required this.onOpenWorkspace});

  final ValueChanged<DaemonWorkspace> onOpenWorkspace;

  @override
  State<LauncherPage> createState() => _LauncherPageState();
}

class _LauncherPageState extends State<LauncherPage> {
  bool _showOverview = true;
  bool _compactRows = false;
  bool _collapsed = false;
  String? _connectionLabel;

  void _selectConnection(String label) {
    if (mounted) setState(() => _connectionLabel = label);
  }

  Future<void> _settings() => showLauncherSettings(
    context,
    context.read<AppState>(),
    initialShowOverview: _showOverview,
    initialCompactRows: _compactRows,
    onSaved: (overview, compactRows) {
      if (!mounted) return;
      setState(() {
        _showOverview = overview;
        _compactRows = compactRows;
      });
    },
  );

  @override
  Widget build(BuildContext context) => MacosWindow(
    disableWallpaperTinting: true,
    child: MacosScaffold(
      backgroundColor: launcherBackground,
      children: [ContentArea(builder: (context, _) => _buildLayout(context))],
    ),
  );

  Widget _buildLayout(BuildContext context) {
    final state = context.watch<AppState>();
    final group =
        state.connections
            .where((item) => item.profile.label == _connectionLabel)
            .firstOrNull ??
        state.connections.firstOrNull;
    final headerHeight = WindowHeaderInset.of(context);
    final sidebarWidth = _collapsed ? 48.0 : 196.0;
    final sidebarToggle = MacosIconButton(
      semanticLabel: _collapsed ? 'Expand sidebar' : 'Collapse sidebar',
      backgroundColor: const Color(0x00000000),
      icon: const MacosIcon(
        CupertinoIcons.sidebar_left,
        size: 14,
        color: Color(0xffbdbdbd),
      ),
      onPressed: () => setState(() => _collapsed = !_collapsed),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Row(
          children: [
            SizedBox(
              width: sidebarWidth,
              child: ConnectionSidebar(
                connections: state.connections,
                selected: group,
                collapsed: _collapsed,
                headerHeight: headerHeight,
                inlineToggle: headerHeight > 0 ? null : sidebarToggle,
                onSelect: (item) => _selectConnection(item.profile.label),
                onAdd: () => showConnectionEditor(
                  context,
                  state,
                  onSaved: _selectConnection,
                ),
                onSettings: _settings,
              ),
            ),
            Expanded(
              child: group == null
                  ? const Center(
                      child: Text('Add a connection to view workspaces.'),
                    )
                  : Padding(
                      padding: EdgeInsets.only(top: headerHeight),
                      child: ConnectionContent(
                        key: ValueKey(group.profile.label),
                        group: group,
                        onConnectionSaved: _selectConnection,
                        onOpen: widget.onOpenWorkspace,
                        showOverview: _showOverview,
                        compactRows: _compactRows,
                      ),
                    ),
            ),
          ],
        ),
        if (headerHeight > 0)
          Positioned(
            left: _collapsed ? (Platform.isMacOS ? 80 : 9) : sidebarWidth - 40,
            top: 0,
            height: headerHeight,
            child: Center(child: sidebarToggle),
          ),
      ],
    );
  }
}
