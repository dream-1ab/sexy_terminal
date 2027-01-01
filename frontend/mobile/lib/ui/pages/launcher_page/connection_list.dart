import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/ui/pages/launcher_page/connection_status_dot.dart';

import 'launcher_widgets.dart';

enum ConnectionAction { details, toggle, reconnect, edit, daemon, delete }

class ConnectionList extends StatelessWidget {
  const ConnectionList({
    super.key,
    required this.connections,
    required this.onOpen,
    required this.onAction,
    required this.onAdd,
  });

  final List<ConnectionGroup> connections;
  final ValueChanged<ConnectionGroup> onOpen;
  final Future<void> Function(ConnectionGroup, ConnectionAction) onAction;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const LauncherHeading('Connections'),
      for (final item in connections)
        Card(
          child: ListTile(
            leading: mobileHostIcon(item, size: 28),
            title: Text(item.profile.label),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: ConnectionStatusDot(status: item.status, size: 8),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: ConnectionStatusColor(
                        status: item.status,
                        builder: (color) => Text.rich(
                          TextSpan(
                            text: '${item.profile.sshTarget} · ',
                            children: [
                              TextSpan(
                                text: item.statusLabel,
                                style: TextStyle(color: color),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.enabled &&
                    !item.loading &&
                    !item.connected &&
                    !item.daemonStopped)
                  Text(
                    item.error?.trim().isNotEmpty == true
                        ? item.error!
                        : 'Connection unavailable.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            onTap: () => onOpen(item),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: item.enabled ? 'Disconnect' : 'Connect',
                  icon: Icon(
                    item.enabled ? Icons.link_off : CupertinoIcons.link,
                  ),
                  onPressed: item.loading
                      ? null
                      : () =>
                            unawaited(onAction(item, ConnectionAction.toggle)),
                ),
                PopupMenuButton<ConnectionAction>(
                  onSelected: (action) => unawaited(onAction(item, action)),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: ConnectionAction.details,
                      child: Text('Connection details'),
                    ),
                    PopupMenuItem(
                      value: ConnectionAction.reconnect,
                      enabled:
                          item.enabled && !item.loading && !item.daemonStopped,
                      child: const Text('Reconnect now'),
                    ),
                    const PopupMenuItem(
                      value: ConnectionAction.edit,
                      child: Text('Edit SSH connection'),
                    ),
                    PopupMenuItem(
                      value: ConnectionAction.daemon,
                      enabled: item.enabled && !item.loading,
                      child: const Text('Manage daemon'),
                    ),
                    PopupMenuItem(
                      value: ConnectionAction.delete,
                      enabled: !item.loading,
                      child: Text(
                        'Delete connection',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: onAdd,
        icon: const Icon(CupertinoIcons.plus),
        label: const Text('Add SSH connection'),
      ),
    ],
  );
}
