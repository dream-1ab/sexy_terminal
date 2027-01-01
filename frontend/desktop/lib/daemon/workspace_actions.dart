import 'package:grpc/grpc.dart';

import '../state/app_state.dart';
import 'connection.dart';
import 'generated/terminal.pbgrpc.dart' as rpc;

Future<void> duplicateWorkspace(
  ConnectionGroup group,
  DaemonWorkspace source,
  String name,
  CallOptions options,
) async {
  final client = source.connection.client;
  final profiles = await Future.wait([
    for (final session in source.sessions)
      client.getSessionProfile(session.session, options: options),
  ]);
  final target = rpc.WorkspaceRef(name: name);
  await client.createWorkspace(target, options: options);
  try {
    final metadata = group.listing?.workspaceMetadata[source.name];
    if (metadata != null) {
      await client.updateWorkspaceMetadata(
        rpc.UpdateWorkspaceMetadataRequest(
          workspace: target,
          metadata: metadata,
        ),
        options: options,
      );
    }
    for (final (index, profile) in profiles.indexed) {
      final original = source.sessions[index];
      final session = rpc.SessionRef(
        workspace: name,
        name: original.session.name,
      );
      await client.create(
        rpc.CreateSession(session: session),
        options: options,
      );
      await client.stopSession(session, options: options);
      profile.session = session;
      await client.updateSessionProfile(profile, options: options);
      if (original.hasMetadata()) {
        await client.updateSessionMetadata(
          rpc.UpdateSessionMetadataRequest(
            session: session,
            metadata: original.metadata,
          ),
          options: options,
        );
      }
    }
  } catch (error) {
    try {
      await client.deleteWorkspace(target, options: options);
    } catch (cleanup) {
      throw StateError(
        'Copy failed: $error\nCould not remove the incomplete copy: $cleanup',
      );
    }
    rethrow;
  }
}

Future<rpc.SessionInfo> createUnnamedTerminal(
  DaemonWorkspace workspace,
  Iterable<rpc.SessionInfo> sessions,
  CallOptions options,
) {
  final reserved = {
    for (final session in sessions) ...[session.session.name, session.id],
  };
  var number = 1;
  while (reserved.contains('Terminal $number')) {
    number++;
  }
  return workspace.connection.client.create(
    rpc.CreateSession(
      session: rpc.SessionRef(
        workspace: workspace.name,
        name: 'Terminal $number',
      ),
    ),
    options: options,
  );
}
