import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kPrimaryMouseButton;

import 'package:flutter/cupertino.dart' show CupertinoButton, CupertinoIcons;
import 'package:material_ui/material_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:path/path.dart' as p;

import '../../daemon/file_transfer.dart';
import '../components/app_context_menu.dart';
import '../components/window_file_drop.dart';
import '../../daemon/generated/filesystem.pbgrpc.dart';
import '../components/form_text_field.dart';

class FileBrowserPane extends StatefulWidget {
  const FileBrowserPane({super.key, required this.client});

  final FileSystemClient client;

  @override
  State<FileBrowserPane> createState() => _FileBrowserPaneState();
}

class _FileBrowserPaneState extends State<FileBrowserPane> {
  static final _options = CallOptions(timeout: const Duration(seconds: 15));
  static const _gridTileWidth = 140.0;
  static const _gridTileHeight = 120.0;
  static const _listItemHeight = 30.0;
  final _listingFocus = FocusNode();
  final _listingScroll = ScrollController();
  final _listingViewport = GlobalKey();
  final _typingClock = Stopwatch();
  String _typedPrefix = '';
  final _address = TextEditingController();
  final _history = <String>[];
  int _historyIndex = -1;
  bool _editingPath = false;
  p.Context _paths = p.posix;
  LocationsResponse? _locations;
  ResponseStream<DirectoryEntry>? _listing;
  String? _directory, _error;
  bool _loading = false;
  bool _grid = true;
  int? _selectionPointer;
  Offset? _selectionOrigin;
  Rect? _selectionBox;
  Set<String> _selectionBeforeDrag = const {};
  bool _choosing = false;
  bool _mutating = false;
  FileTransfer? _transfer;
  String? _progress;
  bool get _busy => _loading || _choosing || _transfer != null;
  List<DirectoryEntry> _entries = [];
  final _selected = <String>{};
  List<String> _clipboard = [];
  bool _cut = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open([String? destination, int? historyIndex]) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_locations == null) {
        final locations = await widget.client.locations(
          LocationsRequest(),
          options: _options,
        );
        if (!mounted) return;
        final workingDirectory = locations.workingDirectory;
        final windowsHost =
            workingDirectory.startsWith(r'\\') ||
            RegExp(r'^[A-Za-z]:').hasMatch(workingDirectory);
        _paths = windowsHost ? p.windows : p.posix;
        _locations = locations;
      }
      final locations = _locations!;
      final path =
          destination ??
          (locations.home.isEmpty
              ? locations.workingDirectory
              : locations.home);
      if (!_paths.isAbsolute(path)) {
        throw const FormatException('Enter an absolute directory path.');
      }
      final listing = _listing = widget.client.listDirectory(
        PathRequest(path: path),
        options: _options,
      );
      final entries = await listing.toList();
      if (!mounted) return;
      entries.sort((left, right) {
        final leftDirectory = _isDirectory(left);
        final rightDirectory = _isDirectory(right);
        if (leftDirectory != rightDirectory) return leftDirectory ? -1 : 1;
        final order = left.name.toLowerCase().compareTo(
          right.name.toLowerCase(),
        );
        return order == 0 ? left.name.compareTo(right.name) : order;
      });
      setState(() {
        if (_directory != path) {
          _selected.clear();
          _typedPrefix = '';
        }
        if (historyIndex != null) {
          _historyIndex = historyIndex;
        } else if (_directory != path) {
          _history.removeRange(_historyIndex + 1, _history.length);
          _history.add(path);
          _historyIndex = _history.length - 1;
        }
        _directory = path;
        _editingPath = false;
        _address.text = path;
        _selected.retainAll(entries.map((entry) => entry.name));
        _entries = entries;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is GrpcError
              ? error.message ?? '$error'
              : '$error',
        );
      }
    } finally {
      _listing = null;
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isDirectory(DirectoryEntry entry) =>
      entry.metadata.kind == FileKind.FILE_KIND_DIRECTORY;

  Future<void> _chooseUpload({bool folder = false}) async {
    setState(() => _choosing = true);
    List<XFile> files;
    try {
      if (folder) {
        final path = await getDirectoryPath();
        files = [if (path != null) XFile(path)];
      } else {
        files = await openFiles();
      }
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
      return;
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
    if (mounted) await _upload(files.map((file) => file.path).toList());
  }

  Future<void> _upload(List<String> paths) async {
    final directory = _directory;
    if (_busy || directory == null || paths.isEmpty) return;
    setState(() => _choosing = true);
    try {
      if (!await _confirm(
            'Upload ${paths.length == 1 ? p.basename(paths.single) : '${paths.length} items'}?',
            'Destination: $directory',
            'Upload',
          ) ||
          !mounted)
        return;
      await _performTransfer('Uploading', (transfer) async {
        for (final path in paths) {
          final name = p.basename(path);
          final target = FileTransfer.joinChild(_paths, directory, name);
          final existing = await _statIfExists(target);
          var overwrite = false;
          if (existing != null) {
            final regularFile =
                existing.kind == FileKind.FILE_KIND_FILE &&
                await FileSystemEntity.type(path, followLinks: false) ==
                    FileSystemEntityType.file;
            if (!mounted) return;
            if (!regularFile) {
              await _confirm(
                'Name already in use',
                '$target already exists. Rename the source or destination before uploading.',
                'Skip',
              );
              continue;
            }
            overwrite = await _confirm(
              'Replace $name?',
              'A file already exists at $target.',
              'Replace',
              cancel: 'Skip',
            );
            if (!overwrite) continue;
          }
          await transfer.uploadTree(path, target, _paths, overwrite: overwrite);
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _download(String source, DirectoryEntry entry) async {
    if (_busy) return;
    setState(() => _choosing = true);
    try {
      if (_isDirectory(entry)) {
        final parent = await getDirectoryPath();
        if (!mounted || parent == null) return;
        final target = FileTransfer.joinChild(p.context, parent, entry.name);
        await _performTransfer(
          'Downloading',
          (transfer) =>
              transfer.downloadTree(source, Directory(target), _paths),
        );
      } else {
        final location = await getSaveLocation(suggestedName: entry.name);
        if (!mounted || location == null) return;
        await _performTransfer(
          'Downloading',
          (transfer) => transfer.download(
            source,
            File(location.path),
            entry.metadata.size.toInt(),
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _downloadSelected(String directory) async {
    if (_busy) return;
    final entries = _entries
        .where((entry) => _selected.contains(entry.name))
        .toList();
    setState(() => _choosing = true);
    try {
      final parent = await getDirectoryPath();
      if (!mounted || parent == null) return;
      await _performTransfer('Downloading', (transfer) async {
        for (final entry in entries) {
          final source = _paths.join(directory, entry.name);
          final target = FileTransfer.joinChild(p.context, parent, entry.name);
          if (_isDirectory(entry)) {
            await transfer.downloadTree(source, Directory(target), _paths);
          } else if (entry.metadata.kind == FileKind.FILE_KIND_FILE) {
            if (await FileSystemEntity.type(target, followLinks: false) !=
                FileSystemEntityType.notFound) {
              throw FileSystemException('Destination already exists', target);
            }
            await transfer.download(
              source,
              File(target),
              entry.metadata.size.toInt(),
            );
          } else {
            throw FileSystemException(
              'Only regular files and folders can be downloaded',
              source,
            );
          }
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _performTransfer(
    String action,
    Future<void> Function(FileTransfer) run,
  ) async {
    final transfer = FileTransfer(widget.client, (bytes, total) {
      if (!mounted) return;
      final progress = total > 0
          ? '$action… ${(bytes / total * 100).clamp(0, 100).round()}%'
          : '$action… $bytes bytes';
      if (_progress != progress) setState(() => _progress = progress);
    });
    setState(() {
      _transfer = transfer;
      _error = null;
      _progress = '$action…';
    });
    String? failure;
    try {
      await run(transfer);
    } catch (error) {
      failure = error is GrpcError ? error.message ?? '$error' : '$error';
    } finally {
      if (mounted) {
        setState(() {
          _transfer = null;
          _progress = null;
        });
        if (action == 'Uploading') await _open(_directory);
        if (mounted && failure != null) setState(() => _error = failure);
      }
    }
  }

  Future<bool> _confirm(
    String title,
    String message,
    String action, {
    String cancel = 'Cancel',
  }) async {
    if (!mounted) return false;
    return await showMacosAlertDialog<bool>(
          context: context,
          builder: (context) => MacosAlertDialog(
            appIcon: const MacosIcon(CupertinoIcons.folder, size: 36),
            title: Text(title),
            message: Text(message),
            primaryButton: PushButton(
              controlSize: ControlSize.large,
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
            secondaryButton: PushButton(
              controlSize: ControlSize.large,
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancel),
            ),
          ),
        ) ??
        false;
  }

  Future<FileMetadata?> _statIfExists(String path) async {
    try {
      return await widget.client.stat(
        PathRequest(path: path),
        options: _options,
      );
    } on GrpcError catch (error) {
      if (error.code == StatusCode.notFound) return null;
      rethrow;
    }
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _choosing = true;
      _mutating = true;
      _error = null;
    });
    String? failure;
    try {
      await action();
    } catch (error) {
      failure = error is GrpcError ? error.message ?? '$error' : '$error';
    } finally {
      if (mounted) {
        await _open(_directory);
        if (mounted)
          setState(() {
            _choosing = false;
            _mutating = false;
            if (failure != null) _error = failure;
          });
      }
    }
  }

  Future<void> _nameEntry(String directory, [String? previous]) =>
      _mutate(() async {
        final name = await showMacosSheet<String>(
          context: context,
          builder: (_) => _EntryNameSheet(previous: previous),
        );
        if (name == null || name == previous || !mounted) return;
        final target = FileTransfer.joinChild(_paths, directory, name);
        if (previous == null) {
          await widget.client.createDirectory(
            CreateDirectoryRequest(path: target),
            options: _options,
          );
        } else {
          await _move(_paths.join(directory, previous), target);
        }
      });

  Future<void> _move(String source, String target) async {
    if (await _statIfExists(target) != null) {
      throw FileSystemException(
        'Destination already exists. Choose a different name.',
        target,
      );
    }
    await widget.client.move(
      MoveRequest(source: source, destination: target, noReplace: true),
      options: _options,
    );
  }

  Future<void> _delete(String directory, List<String> names) => _mutate(
    () async {
      if (!await _confirm(
        'Delete ${names.length == 1 ? names.single : '${names.length} items'}?',
        'Files and folder contents will be permanently deleted from the connected host.',
        'Delete',
      ))
        return;
      final failures = <String>[];
      for (final name in names) {
        try {
          await widget.client.remove(
            RemoveRequest(path: _paths.join(directory, name), recursive: true),
            options: _options,
          );
        } catch (error) {
          failures.add('$name: $error');
        }
      }
      if (failures.isNotEmpty) throw StateError(failures.join('\n'));
    },
  );

  void _setClipboard(
    String directory,
    List<String> names, {
    required bool cut,
  }) {
    setState(() {
      _clipboard = names.map((name) => _paths.join(directory, name)).toList();
      _cut = cut;
    });
  }

  Future<void> _paste(String directory) => _mutate(() async {
    final failures = <String>[];
    for (final source in _clipboard.toList()) {
      try {
        final target = _paths.join(directory, _paths.basename(source));
        if (_cut) {
          await _move(source, target);
          _clipboard.remove(source);
        } else {
          await widget.client.copy(
            CopyRequest(source: source, destination: target),
          );
        }
      } catch (error) {
        failures.add('${_paths.basename(source)}: $error');
      }
    }
    if (failures.isNotEmpty) throw StateError(failures.join('\n'));
  });

  Future<void> _details(String path) async {
    try {
      final info = await widget.client.stat(
        PathRequest(path: path),
        options: _options,
      );
      if (!mounted) return;
      await _confirm(
        _paths.basename(path),
        [
          path,
          if (info.kind == FileKind.FILE_KIND_FILE) '${info.size} bytes',
          if (info.hasModifiedUnixMs())
            'Modified ${DateTime.fromMillisecondsSinceEpoch(info.modifiedUnixMs.toInt()).toLocal()}',
          if (info.hasUnixMode())
            'Permissions ${info.unixMode.toRadixString(8)}',
        ].join('\n'),
        'Done',
      );
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Iterable<(String, Rect)> _itemBounds() sync* {
    for (final entry in _entries) {
      final render = GlobalObjectKey(entry).currentContext?.findRenderObject();
      if (render is RenderBox && render.hasSize) {
        yield (entry.name, render.localToGlobal(Offset.zero) & render.size);
      }
    }
  }

  KeyEventResult _typeToSelect(FocusNode node, KeyEvent event) {
    if (_busy || event is! KeyDownEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final character = event.character;
    if (character == null ||
        character.isEmpty ||
        character.runes.any((rune) => rune < 32 || rune == 127)) {
      return KeyEventResult.ignored;
    }
    if (_typingClock.elapsedMilliseconds > 700) _typedPrefix = '';
    _typingClock
      ..reset()
      ..start();
    _typedPrefix += character.toLowerCase();
    final index = _entries.indexWhere(
      (entry) => entry.name.toLowerCase().startsWith(_typedPrefix),
    );
    if (index >= 0) {
      setState(
        () => _selected
          ..clear()
          ..add(_entries[index].name),
      );
      _revealItem(index);
    }
    return KeyEventResult.handled;
  }

  void _revealItem(int index) {
    if (!_listingScroll.hasClients) return;
    final viewport = _listingViewport.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final columns = _grid
        ? (viewport.size.width / _gridTileWidth).ceil().clamp(
            1,
            _entries.length,
          )
        : 1;
    final rowHeight = _grid ? _gridTileHeight : _listItemHeight;
    final top = index ~/ columns * rowHeight;
    final position = _listingScroll.position;
    final offset = position.pixels;
    final bottom = top + rowHeight;
    final visibleBottom = offset + position.viewportDimension;
    if (top < offset || bottom > visibleBottom) {
      final target = top < offset ? top : bottom - position.viewportDimension;
      _listingScroll.jumpTo(target.clamp(0.0, position.maxScrollExtent));
    }
  }

  Widget _dragSelectable(Widget listing) => Listener(
    key: _listingViewport,
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      if (_busy ||
          event.kind != PointerDeviceKind.mouse ||
          event.buttons != kPrimaryMouseButton ||
          _selectionPointer != null) {
        return;
      }
      _listingFocus.requestFocus();
      _selectionPointer = event.pointer;
      _selectionOrigin = event.localPosition;
      final keyboard = HardwareKeyboard.instance;
      _selectionBeforeDrag = keyboard.isMetaPressed || keyboard.isControlPressed
          ? Set.of(_selected)
          : const {};
      if (_selectionBeforeDrag.isEmpty &&
          _selected.isNotEmpty &&
          !_itemBounds().any((item) => item.$2.contains(event.position))) {
        setState(_selected.clear);
      }
    },
    onPointerMove: (event) {
      if (_busy || event.pointer != _selectionPointer) return;
      final origin = _selectionOrigin!;
      if (_selectionBox == null &&
          (event.localPosition - origin).distance < 5) {
        return;
      }
      final box = Rect.fromPoints(origin, event.localPosition);
      final globalBox = box.shift(event.position - event.localPosition);
      final names = <String>{
        ..._selectionBeforeDrag,
        for (final (name, bounds) in _itemBounds())
          if (globalBox.overlaps(bounds)) name,
      };
      setState(() {
        _selectionBox = box;
        _selected
          ..clear()
          ..addAll(names);
      });
    },
    onPointerUp: (event) => _finishSelectionDrag(event.pointer),
    onPointerCancel: (event) => _finishSelectionDrag(event.pointer),
    child: ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          listing,
          if (_selectionBox case final box?)
            Positioned.fromRect(
              rect: box,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: MacosTheme.of(context).primaryColor
                        .withValues(alpha: 0.13),
                    border: Border.all(
                      color: MacosTheme.of(context).primaryColor,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  void _finishSelectionDrag(int pointer) {
    if (_selectionPointer != pointer) return;
    _selectionPointer = null;
    _selectionOrigin = null;
    _selectionBeforeDrag = const {};
    if (_selectionBox != null) setState(() => _selectionBox = null);
  }

  Widget _entry(String directory, DirectoryEntry entry) {
    final path = _paths.join(directory, entry.name);
    final isDirectory = _isDirectory(entry);
    final isLink = entry.metadata.kind == FileKind.FILE_KIND_SYMLINK;
    final canOpen = !_busy && (isDirectory || isLink);
    final icon = MacosIcon(
      isDirectory
          ? CupertinoIcons.folder
          : isLink
          ? CupertinoIcons.link
          : CupertinoIcons.doc,
      size: _grid ? 32 : 18,
    );
    final name = Text(
      entry.name,
      style: MacosTheme.of(context).typography.body,
      maxLines: _grid ? 2 : 1,
      textAlign: _grid ? TextAlign.center : TextAlign.start,
      overflow: TextOverflow.ellipsis,
    );
    void toggleSelection() => setState(() {
      if (!_selected.add(entry.name)) _selected.remove(entry.name);
    });
    void menu(Offset position) {
      final names = _selected.contains(entry.name)
          ? _selected.toList()
          : [entry.name];
      showAppContextMenu(
        context,
        globalPosition: position,
        actions: [
          AppContextMenuAction(
            label: 'Copy path',
            onSelected: () {
              unawaited(Clipboard.setData(ClipboardData(text: path)));
            },
          ),
          AppContextMenuAction(
            label: 'Details…',
            onSelected: () => _details(path),
          ),
          if (!_busy) ...[
            AppContextMenuAction(
              label: 'Rename…',
              onSelected: () => _nameEntry(directory, entry.name),
            ),
            AppContextMenuAction(
              label: 'Cut',
              onSelected: () => _setClipboard(directory, names, cut: true),
            ),
            AppContextMenuAction(
              label: 'Copy',
              onSelected: () => _setClipboard(directory, names, cut: false),
            ),
            AppContextMenuAction(
              label: 'Delete…',
              onSelected: () => _delete(directory, names),
            ),
          ],
          if (!_busy &&
              (isDirectory || entry.metadata.kind == FileKind.FILE_KIND_FILE))
            AppContextMenuAction(
              label: 'Download…',
              onSelected: () => _download(path, entry),
            ),
        ],
      );
    }

    final theme = MacosTheme.of(context);
    final item = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_busy ||
            event.kind != PointerDeviceKind.mouse ||
            event.buttons != kPrimaryMouseButton)
          return;
        final keyboard = HardwareKeyboard.instance;
        if (keyboard.isMetaPressed || keyboard.isControlPressed) {
          toggleSelection();
        } else if (_selected.length != 1 || !_selected.contains(entry.name)) {
          setState(
            () => _selected
              ..clear()
              ..add(entry.name),
          );
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: canOpen ? () => _open(path) : null,
        onSecondaryTapDown: (details) => menu(details.globalPosition),
        child: MouseRegion(
          cursor: _busy ? MouseCursor.defer : SystemMouseCursors.click,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: _grid
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [icon, const SizedBox(height: 6), name],
                  )
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: 8),
                      Expanded(child: name),
                    ],
                  ),
          ),
        ),
      ),
    );
    return Padding(
      padding: _grid
          ? const EdgeInsets.all(10)
          : const EdgeInsets.symmetric(horizontal: 4),
      child: DecoratedBox(
        key: GlobalObjectKey(entry),
        decoration: BoxDecoration(
          color: _selected.contains(entry.name)
              ? theme.primaryColor.withValues(alpha: 0.22)
              : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: _grid
            ? item
            : Row(
                children: [
                  Expanded(child: item),
                  ContextMenuButton(onPressedAt: menu),
                ],
              ),
      ),
    );
  }

  Widget _selectionDetails() {
    final entries = _entries
        .where((entry) => _selected.contains(entry.name))
        .toList();
    final files = entries.where(
      (entry) => entry.metadata.kind == FileKind.FILE_KIND_FILE,
    );
    final folders = entries.where(_isDirectory).length;
    final bytes = files.fold(
      0,
      (sum, entry) => sum + entry.metadata.size.toInt(),
    );
    final single = entries.length == 1 ? entries.single : null;
    final typography = MacosTheme.of(context).typography;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Text('Selection', style: typography.headline),
        const SizedBox(height: 8),
        Text(
          entries.isEmpty ? 'No items selected' : '${entries.length} selected',
          style: typography.body,
        ),
        if (entries.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '${files.length} files · $folders folders',
            style: typography.caption1,
          ),
          Text(
            '${_formatSize(bytes)} total file size',
            style: typography.caption1,
          ),
          if (folders > 0)
            Text('Excludes folder contents', style: typography.caption1),
        ],
        if (single != null) ...[
          const SizedBox(height: 12),
          Text(single.name, style: typography.headline),
          if (single.metadata.hasModifiedUnixMs())
            Text(
              'Modified ${DateTime.fromMillisecondsSinceEpoch(single.metadata.modifiedUnixMs.toInt()).toLocal()}',
              style: typography.caption1,
            ),
          if (single.metadata.hasUnixMode())
            Text(
              'Permissions ${single.metadata.unixMode.toRadixString(8)}',
              style: typography.caption1,
            ),
        ],
      ],
    );
  }

  String _formatSize(int bytes) {
    var size = bytes.toDouble();
    const units = ['B', 'KiB', 'MiB', 'GiB', 'TiB'];
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }

  @override
  void dispose() {
    unawaited(_listing?.cancel());
    unawaited(_transfer?.cancel());
    _listingFocus.dispose();
    _listingScroll.dispose();
    _address.dispose();
    super.dispose();
  }

  Widget _navigation(String? directory) {
    final segments = <String>[];
    var segment = directory;
    while (segment != null) {
      segments.add(segment);
      final parent = _paths.dirname(segment);
      segment = parent == segment ? null : parent;
    }
    final theme = MacosTheme.of(context);
    return Row(
      children: [
        PushButton(
          controlSize: ControlSize.small,
          onPressed: !_busy && _historyIndex > 0
              ? () => _open(_history[_historyIndex - 1], _historyIndex - 1)
              : null,
          child: Semantics(
            label: 'Back',
            child: const MacosIcon(CupertinoIcons.chevron_left, size: 13),
          ),
        ),
        const SizedBox(width: 4),
        PushButton(
          controlSize: ControlSize.small,
          onPressed: !_busy && _historyIndex + 1 < _history.length
              ? () => _open(_history[_historyIndex + 1], _historyIndex + 1)
              : null,
          child: Semantics(
            label: 'Forward',
            child: const MacosIcon(CupertinoIcons.chevron_right, size: 13),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _editingPath || directory == null
              ? FormTextField(
                  controller: _address,
                  enabled: !_busy,
                  placeholder: 'Absolute directory path',
                  onSubmitted: (text) => _open(text),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.canvasColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SingleChildScrollView(
                    key: ValueKey(directory),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    child: Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        for (final path in segments.reversed) ...[
                          if (path != segments.last)
                            const MacosIcon(
                              CupertinoIcons.chevron_right,
                              size: 10,
                            ),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            minimumSize: const Size(0, 24),
                            onPressed: !_busy && path != directory
                                ? () => _open(path)
                                : null,
                            child: Text(
                              path == segments.last
                                  ? path
                                  : _paths.basename(path),
                              style: theme.typography.caption1.copyWith(
                                color: path == directory
                                    ? theme.typography.body.color
                                    : theme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(width: 6),
        PushButton(
          controlSize: ControlSize.small,
          onPressed: _busy || directory == null
              ? null
              : () {
                  setState(() {
                    _address.text = directory;
                    _editingPath = !_editingPath;
                  });
                },
          child: Text(_editingPath ? 'Breadcrumbs' : 'Edit path'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final directory = _directory;
    final home = _locations?.home;
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _navigation(directory),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PushButton(
                controlSize: ControlSize.small,
                onPressed: _busy || home == null || home.isEmpty
                    ? null
                    : () => _open(home),
                child: const Text('Home'),
              ),
              PushButton(
                controlSize: ControlSize.small,
                onPressed: _busy ? null : () => _open(directory),
                child: const Text('Refresh'),
              ),
              PushButton(
                controlSize: ControlSize.small,
                onPressed: _busy || directory == null ? null : _chooseUpload,
                child: const Text('Upload…'),
              ),
              PushButton(
                controlSize: ControlSize.small,
                onPressed: _busy || directory == null
                    ? null
                    : () => _chooseUpload(folder: true),
                child: const Text('Upload folder…'),
              ),
              PushButton(
                controlSize: ControlSize.small,
                onPressed: _busy || directory == null
                    ? null
                    : () => _nameEntry(directory),
                child: const Text('New folder…'),
              ),
              if (_clipboard.isNotEmpty)
                PushButton(
                  controlSize: ControlSize.small,
                  onPressed: _busy || directory == null
                      ? null
                      : () => _paste(directory),
                  child: Text('Paste (${_clipboard.length})'),
                ),
              if (_selected.isNotEmpty && directory != null)
                PushButton(
                  controlSize: ControlSize.small,
                  onPressed: _busy ? null : () => _downloadSelected(directory),
                  child: Text('Download (${_selected.length})…'),
                ),
              if (_selected.isNotEmpty && directory != null)
                PushButton(
                  controlSize: ControlSize.small,
                  onPressed: _busy
                      ? null
                      : () => _delete(directory, _selected.toList()),
                  child: Text('Delete (${_selected.length})…'),
                ),
              MacosPopupButton<bool>(
                value: _grid,
                items: const [
                  MacosPopupMenuItem(value: false, child: Text('List')),
                  MacosPopupMenuItem(value: true, child: Text('Grid')),
                ],
                onChanged: (value) => setState(() => _grid = value ?? false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_error case final error?) SelectableText(error),
          if (_loading || _mutating || _progress != null)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const ProgressCircle(radius: 7),
                Text(
                  _progress ??
                      (_loading ? 'Loading directory…' : 'Updating files…'),
                  style: MacosTheme.of(context).typography.caption1,
                ),
                if (_transfer != null)
                  PushButton(
                    controlSize: ControlSize.small,
                    onPressed: () => unawaited(_transfer?.cancel()),
                    child: const Text('Cancel transfer'),
                  ),
              ],
            ),
          if (directory != null && _entries.isEmpty && !_loading)
            const Text('This directory is empty.'),
          if (directory != null)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final listing = _grid
                      ? GridView.builder(
                          controller: _listingScroll,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: _gridTileWidth,
                                mainAxisExtent: _gridTileHeight,
                              ),
                          itemCount: _entries.length,
                          itemBuilder: (_, index) =>
                              _entry(directory, _entries[index]),
                        )
                      : ListView.builder(
                          controller: _listingScroll,
                          itemExtent: _listItemHeight,
                          itemCount: _entries.length,
                          itemBuilder: (_, index) =>
                              _entry(directory, _entries[index]),
                        );
                  return Row(
                    children: [
                      Expanded(
                        child: Focus(
                          focusNode: _listingFocus,
                          autofocus: true,
                          onKeyEvent: _typeToSelect,
                          child: _dragSelectable(listing),
                        ),
                      ),
                      SizedBox(
                        width: 1,
                        height: double.infinity,
                        child: ColoredBox(
                          color: MacosTheme.of(context).dividerColor,
                        ),
                      ),
                      SizedBox(
                        width: (constraints.maxWidth * 0.32)
                            .clamp(0, 176)
                            .toDouble(),
                        child: _selectionDetails(),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
    return Platform.isMacOS || Platform.isWindows
        ? WindowFileDrop(
            onDrop: (paths) => unawaited(_upload(paths)),
            child: content,
          )
        : content;
  }
}

class _EntryNameSheet extends StatefulWidget {
  const _EntryNameSheet({this.previous});
  final String? previous;

  @override
  State<_EntryNameSheet> createState() => _EntryNameSheetState();
}

class _EntryNameSheetState extends State<_EntryNameSheet> {
  late final _name = TextEditingController(text: widget.previous);

  void _save() {
    if (_name.text.isNotEmpty) Navigator.pop(context, _name.text);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MacosSheet(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.previous == null ? 'New folder' : 'Rename'),
          const SizedBox(height: 8),
          MacosTextField(
            controller: _name,
            autofocus: true,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: _save,
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
