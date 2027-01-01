import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/state/app_state.dart';

import '../../transport/ssh_credentials.dart';
import 'launcher_page/connection_content.dart';
import 'launcher_page/connection_details.dart';
import 'launcher_page/connection_editor.dart';
import 'launcher_page/connection_list.dart';
import 'launcher_page/daemon_manager.dart';
import 'launcher_page/launcher_settings.dart';
import 'launcher_page/launcher_widgets.dart';
import 'terminal_workspace_page.dart';

class LauncherPage extends StatefulWidget {
  const LauncherPage({super.key});

  @override
  State<LauncherPage> createState() => _LauncherPageState();
}

class _LauncherPageState extends State<LauncherPage> {
  static const _workspacesPage = 1;
  final _pages = PageController(initialPage: _workspacesPage);
  int _page = _workspacesPage;

  void _goToPage(int index) {
    if (!_pages.hasClients) return;
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  String? _selected;
  final _manualChecks = Expando<DateTime>();

  Future<void> _edit(ConnectionGroup? group) async {
    final selected = await editConnection(context, group);
    if (mounted && selected != null) setState(() => _selected = selected);
  }

  void _openConnection(AppState state, ConnectionGroup group) {
    if (group.daemonStopped && group.enabled && !group.loading) {
      unawaited(_connectionAction(state, group, ConnectionAction.daemon));
      return;
    }
    if (group.enabled && !group.loading && !group.connected) {
      unawaited(_showDisconnected(state, group));
      return;
    }
    setState(() => _selected = group.profile.label);
    _goToPage(_workspacesPage);
  }

  Future<void> _connectionAction(
    AppState state,
    ConnectionGroup group,
    ConnectionAction action,
  ) async {
    try {
      switch (action) {
        case ConnectionAction.details:
          await showConnectionDetails(
            context,
            group,
            checked: _manualChecks[group],
          );
        case ConnectionAction.toggle:
          await state.setConnectionEnabled(group, !group.enabled);
        case ConnectionAction.reconnect:
          _manualChecks[group] = DateTime.now();
          await state.refresh(group);
        case ConnectionAction.edit:
          await _edit(group);
        case ConnectionAction.daemon:
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => DaemonManager(state: state, group: group),
          );
        case ConnectionAction.delete:
          if (!await confirmLauncherAction(
                context,
                'Delete connection?',
                'Remove ${group.profile.label} from this phone?',
                'Delete connection',
                destructive: true,
              ) ||
              !mounted)
            return;
          final key = credentialKey(group.profile);
          await state.removeConnection(group);
          if (mounted && _selected == group.profile.label) {
            setState(() => _selected = null);
          }
          if (!state.connections.any(
            (item) => credentialKey(item.profile) == key,
          )) {
            await credentials.delete(key: key);
          }
      }
    } catch (error) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Connection action failed'),
          content: SingleChildScrollView(child: SelectableText('$error')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _showDisconnected(AppState state, ConnectionGroup group) async {
    final error = group.error?.trim();
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${group.profile.label} is disconnected'),
        content: SingleChildScrollView(
          child: SelectableText(
            error == null || error.isEmpty ? 'Connection unavailable.' : error,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (!group.daemonStopped)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reconnect now'),
            ),
        ],
      ),
    );
    if (mounted && retry == true) {
      await _connectionAction(state, group, ConnectionAction.reconnect);
    }
  }

  void _openWorkspace(DaemonWorkspace workspace, {String? sessionId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TerminalWorkspacePage(
          workspace: workspace,
          initialSessionId: sessionId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group =
        state.connections
            .where((item) => item.profile.label == _selected)
            .firstOrNull ??
        state.connections.firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.asset(
                'assets/app_icon_reference.png',
                package: 'sexy_terminal',
                width: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Sexy terminal',
              style: TextStyle(
                color: Color(0xffff4fa7),
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _page,
        onDestinationSelected: _goToPage,
        destinations: const [
          NavigationDestination(
            icon: Icon(CupertinoIcons.link),
            label: 'Connections',
          ),
          NavigationDestination(
            icon: Icon(CupertinoIcons.square_grid_2x2),
            label: 'Workspaces',
          ),
          NavigationDestination(
            icon: Icon(CupertinoIcons.gear),
            label: 'Settings',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageView(
          controller: _pages,
          onPageChanged: (index) => setState(() => _page = index),
          children: [
            ConnectionList(
              key: const PageStorageKey(0),
              connections: state.connections,
              onOpen: (group) => _openConnection(state, group),
              onAction: (group, action) =>
                  _connectionAction(state, group, action),
              onAdd: () => _edit(null),
            ),
            ConnectionContent(
              key: const PageStorageKey(1),
              connections: state.connections,
              selected: group,
              onSelect: (group) =>
                  setState(() => _selected = group.profile.label),
              onEdit: _edit,
              onOpenWorkspace: _openWorkspace,
            ),
            ListView(
              key: const PageStorageKey(2),
              padding: const EdgeInsets.all(16),
              children: const [LauncherHeading('Settings'), LauncherSettings()],
            ),
          ],
        ),
      ),
    );
  }
}
