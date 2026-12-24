import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:grpc/grpc.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:path/path.dart' as p;

import 'generated/filesystem.pbgrpc.dart';

class FileTransfer {
  FileTransfer(this.client, this.onProgress);

  final FileSystemClient client;
  final void Function(int bytes, int total) onProgress;
  Future<void> Function()? _cancelRpc;
  bool _cancelled = false;

  Future<void> cancel() async {
    _cancelled = true;
    await _cancelRpc?.call();
  }

  void _checkCancelled() {
    if (_cancelled) throw const FileSystemException('Transfer cancelled.');
  }

  Future<void> uploadTree(
    String source,
    String destination,
    p.Context remote, {
    required bool overwrite,
  }) async {
    _checkCancelled();
    switch (await FileSystemEntity.type(source, followLinks: false)) {
      case FileSystemEntityType.file:
        await upload(File(source), destination, overwrite: overwrite);
      case FileSystemEntityType.directory:
        await client.createDirectory(CreateDirectoryRequest(path: destination));
        await for (final entry in Directory(source).list(followLinks: false)) {
          await uploadTree(
            entry.path,
            joinChild(remote, destination, p.basename(entry.path)),
            remote,
            overwrite: false,
          );
        }
      default:
        throw FileSystemException(
          'Only regular files and folders can be uploaded',
          source,
        );
    }
  }

  Future<void> downloadTree(
    String source,
    Directory destination,
    p.Context remote,
  ) async {
    _checkCancelled();
    if (await FileSystemEntity.type(destination.path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw FileSystemException('Destination already exists', destination.path);
    }
    final staging = await Directory(p.dirname(destination.path))
        .createTemp('.reminal-folder-');
    try {
      final contents = await Directory(p.join(staging.path, 'folder.part'))
          .create();
      await _downloadContents(source, contents, remote);
      _checkCancelled();
      if (await FileSystemEntity.type(destination.path, followLinks: false) !=
          FileSystemEntityType.notFound) {
        throw FileSystemException(
          'Destination already exists',
          destination.path,
        );
      }
      await contents.rename(destination.path);
    } finally {
      await staging.delete(recursive: true);
    }
  }

  Future<void> _downloadContents(
    String source,
    Directory destination,
    p.Context remote,
  ) async {
    final listing = client.listDirectory(
      PathRequest(path: source),
      options: CallOptions(timeout: const Duration(seconds: 30)),
    );
    _cancelRpc = listing.cancel;
    late List<DirectoryEntry> entries;
    try {
      entries = await listing.toList();
    } finally {
      _cancelRpc = null;
    }
    for (final entry in entries) {
      _checkCancelled();
      final from = joinChild(remote, source, entry.name);
      final to = joinChild(p.context, destination.path, entry.name);
      if (entry.metadata.kind == FileKind.FILE_KIND_DIRECTORY) {
        await _downloadContents(from, await Directory(to).create(), remote);
      } else if (entry.metadata.kind == FileKind.FILE_KIND_FILE) {
        await download(from, File(to), entry.metadata.size.toInt());
      } else {
        throw FileSystemException('Folder contains an unsupported entry', from);
      }
    }
  }

  static String joinChild(p.Context paths, String directory, String name) {
    if (name.isEmpty ||
        name == '.' ||
        name == '..' ||
        paths.basename(name) != name ||
        paths.isAbsolute(name) ||
        (paths.style == p.Style.windows &&
            RegExp(r'[<>:"/\\|?*]|[. ]$').hasMatch(name))) {
      throw FileSystemException('Invalid filename for this filesystem', name);
    }
    return paths.join(directory, name);
  }

  Future<void> upload(
    File source,
    String destination, {
    bool overwrite = false,
  }) async {
    final size = await source.length();
    final digest = await sha256
        .bind(
          source.openRead().takeWhile((_) {
            _checkCancelled();
            return true;
          }),
        )
        .first;
    _checkCancelled();
    final response = client.upload(
      _uploadRequests(source, destination, size, digest, overwrite),
    );
    _cancelRpc = response.cancel;
    try {
      final result = await response;
      if (result.bytesWritten != Int64(size)) {
        throw const FileSystemException(
          'The daemon reported an incomplete upload.',
        );
      }
    } finally {
      _cancelRpc = null;
    }
  }

  Stream<UploadRequest> _uploadRequests(
    File source,
    String destination,
    int size,
    Digest digest,
    bool overwrite,
  ) async* {
    yield UploadRequest(
      header: UploadHeader(
        path: destination,
        size: Int64(size),
        sha256: digest.bytes,
        overwrite: overwrite,
      ),
    );
    var sent = 0;
    await for (final bytes in source.openRead()) {
      _checkCancelled();
      for (var offset = 0; offset < bytes.length; offset += 65536) {
        _checkCancelled();
        final chunk = bytes.sublist(
          offset,
          (offset + 65536).clamp(0, bytes.length),
        );
        yield UploadRequest(data: chunk);
        sent += chunk.length;
        onProgress(sent, size);
      }
    }
  }

  Future<void> download(String source, File destination, int size) async {
    final staging = await Directory(p.dirname(destination.path))
        .createTemp('.reminal-download-');
    try {
      final partial = File(p.join(staging.path, 'download.part'));
      final file = await partial.open(mode: FileMode.write);
      try {
        _checkCancelled();
        final response = client.download(DownloadRequest(path: source));
        _cancelRpc = response.cancel;
        List<int>? expected;
        var received = 0;
        final digest = await sha256.bind(() async* {
          await for (final chunk in response) {
            _checkCancelled();
            if (expected != null) {
              throw const FileSystemException(
                'Unexpected data after download checksum.',
              );
            }
            if (chunk.data.isNotEmpty) {
              await file.writeFrom(chunk.data);
              received += chunk.data.length;
              onProgress(received, size);
              yield chunk.data;
            }
            if (chunk.hasSha256()) expected = chunk.sha256;
          }
        }()).first;
        if (!listEquals(digest.bytes, expected)) {
          throw const FileSystemException(
            'Download checksum verification failed.',
          );
        }
        await file.flush();
      } finally {
        await _cancelRpc?.call();
        _cancelRpc = null;
        await file.close();
      }
      _checkCancelled();
      await partial.rename(destination.path);
    } finally {
      await staging.delete(recursive: true);
    }
  }
}
