import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kPrimaryMouseButton;

import 'package:flutter/cupertino.dart' show CupertinoButton, CupertinoIcons;
import 'package:material_ui/material_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:path/path.dart' as p;

import '../../../../../daemon/file_transfer.dart';
import '../../../../widgets/app_context_menu.dart';
import '../../../../widgets/window_file_drop.dart';
import '../../../../../daemon/generated/filesystem.pbgrpc.dart';
import '../../../../widgets/form_text_field.dart';
import '../../../../widgets/launcher_controls.dart';
import '../../../../widgets/name_dialog.dart';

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
  bool _showInspector = false;
  String _query = '';
  final _search = TextEditingController();
  _FileSort _sort = _FileSort.name;

  (List<DirectoryEntry>, String, _FileSort)? _visibleKey;
  List<DirectoryEntry> _visibleCache = [];

  List<DirectoryEntry> get _visibleEntries {
    final key = (_entries, _query, _sort);
    if (_visibleKey == key) return _visibleCache;
    final entries = _entries
        .where((entry) => entry.name.toLowerCase().contains(_query))
        .toList();
    if (_sort != _FileSort.name) {
      entries.sort((left, right) {
        final folderOrder =
            (_isDirectory(right) ? 1 : 0) - (_isDirectory(left) ? 1 : 0);
        if (folderOrder != 0) return folderOrder;
        final order = switch (_sort) {
          _FileSort.name => 0,
          _FileSort.size => right.metadata.size.compareTo(left.metadata.size),
          _FileSort.modified => right.metadata.modifiedUnixMs.compareTo(
            left.metadata.modifiedUnixMs,
          ),
        };
        return order == 0 ? left.name.compareTo(right.name) : order;
      });
    }
    _visibleKey = key;
    return _visibleCache = entries;
  }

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
          _query = '';
          _search.clear();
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
        final name = await showNameDialog(
          context,
          title: previous == null ? 'New folder' : 'Rename',
          label: previous == null ? 'Folder name' : 'Name',
          initialValue: previous,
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
    final entries = _visibleEntries;
    final index = entries.indexWhere(
      (entry) => entry.name.toLowerCase().startsWith(_typedPrefix),
    );
    if (index >= 0) {
      setState(
        () => _selected
          ..clear()
          ..add(entries[index].name),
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

  Widget _entry(
    String directory,
    DirectoryEntry entry, {
    bool showColumns = false,
  }) {
    final path = _paths.join(directory, entry.name);
    final isDirectory = _isDirectory(entry);
    final isLink = entry.metadata.kind == FileKind.FILE_KIND_SYMLINK;
    final canOpen = !_busy && (isDirectory || isLink);
    final icon = MacosIcon(
      isDirectory
          ? CupertinoIcons.folder_fill
          : isLink
          ? CupertinoIcons.link
          : CupertinoIcons.doc,
      size: _grid ? 34 : 16,
      color: isDirectory ? const Color(0xff72b5fa) : const Color(0xffbaabdf),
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
                      if (showColumns) ...[
                        SizedBox(
                          width: 88,
                          child: Text(
                            isDirectory
                                ? '—'
                                : _formatSize(entry.metadata.size.toInt()),
                            style: theme.typography.caption2,
                          ),
                        ),
                        SizedBox(
                          width: 92,
                          child: Text(
                            _modifiedDate(entry),
                            style: theme.typography.caption2,
                          ),
                        ),
                      ],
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
    final directory = _directory;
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
        Row(
          children: [
            Expanded(child: Text('Inspector', style: typography.headline)),
            MacosIconButton(
              semanticLabel: 'Hide inspector',
              icon: const MacosIcon(CupertinoIcons.xmark, size: 12),
              onPressed: () => setState(() => _showInspector = false),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          entries.isEmpty
              ? (directory == null
                    ? 'No items selected'
                    : _paths.basename(directory))
              : '${entries.length} selected',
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
          if (directory != null &&
              single.metadata.kind == FileKind.FILE_KIND_FILE &&
              _isPreviewable(single.name))
            _FileTextPreview(
              key: ValueKey((
                directory,
                single.name,
                single.metadata.modifiedUnixMs,
              )),
              client: widget.client,
              path: _paths.join(directory, single.name),
              size: single.metadata.size,
            ),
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

  bool _isPreviewable(String name) => const {
    '.txt',
    '.md',
    '.json',
    '.toml',
    '.yaml',
    '.yml',
    '.log',
    '.py',
    '.sh',
    '.csv',
    '.rs',
    '.dart',
    '.xml',
    '.html',
    '.ini',
    '.conf',
  }.contains(p.extension(name).toLowerCase());

  String _modifiedDate(DirectoryEntry entry) {
    if (!entry.metadata.hasModifiedUnixMs()) return '—';
    final date = DateTime.fromMillisecondsSinceEpoch(
      entry.metadata.modifiedUnixMs.toInt(),
    ).toLocal();
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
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
    _search.dispose();
    super.dispose();
  }

  void _togglePathEditor(String directory) => setState(() {
    _address.text = directory;
    _editingPath = !_editingPath;
  });

  Widget _navigationIcon(
    String label,
    IconData icon,
    VoidCallback? onPressed,
  ) => MacosTooltip(
    message: label,
    child: MacosIconButton(
      semanticLabel: label,
      backgroundColor: const Color(0x00000000),
      disabledColor: const Color(0x00000000),
      icon: MacosIcon(
        icon,
        size: 14,
        color: onPressed == null
            ? const Color(0xff666666)
            : const Color(0xffc0c0c0),
      ),
      onPressed: onPressed,
    ),
  );

  Widget _navigation(String? directory, String? home) {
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
        _navigationIcon(
          'Back',
          CupertinoIcons.chevron_left,
          !_busy && _historyIndex > 0
              ? () => _open(_history[_historyIndex - 1], _historyIndex - 1)
              : null,
        ),
        _navigationIcon(
          'Forward',
          CupertinoIcons.chevron_right,
          !_busy && _historyIndex + 1 < _history.length
              ? () => _open(_history[_historyIndex + 1], _historyIndex + 1)
              : null,
        ),
        _navigationIcon(
          'Home',
          CupertinoIcons.house,
          _busy || home == null || home.isEmpty ? null : () => _open(home),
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
        _navigationIcon(
          _editingPath ? 'Show breadcrumbs' : 'Edit path',
          _editingPath ? CupertinoIcons.list_bullet : CupertinoIcons.pencil,
          _busy || directory == null
              ? null
              : () => _togglePathEditor(directory),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final directory = _directory;
    final home = _locations?.home;
    final visible = _visibleEntries;
    final theme = MacosTheme.of(context);
    final content = ColoredBox(
      color: launcherBackground,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    directory == null
                        ? 'File Browser'
                        : _paths.basename(directory),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.headline,
                  ),
                ),
                PushButton(
                  controlSize: ControlSize.small,
                  secondary: true,
                  onPressed: _busy || directory == null
                      ? null
                      : () => _nameEntry(directory),
                  child: const Text('New folder'),
                ),
                const SizedBox(width: 6),
                PushButton(
                  controlSize: ControlSize.small,
                  color: launcherBlue,
                  onPressed: _busy || directory == null ? null : _chooseUpload,
                  child: const Text('Upload'),
                ),
                ContextMenuButton(
                  horizontal: true,
                  onPressedAt: (position) => showAppContextMenu(
                    context,
                    globalPosition: position,
                    actions: [
                      AppContextMenuAction(
                        label: 'Upload folder…',
                        icon: CupertinoIcons.square_arrow_up,
                        enabled: !_busy && directory != null,
                        onSelected: () => _chooseUpload(folder: true),
                      ),
                      AppContextMenuAction(
                        label: 'Refresh',
                        icon: CupertinoIcons.arrow_clockwise,
                        enabled: !_busy,
                        onSelected: () => _open(directory),
                      ),
                      AppContextMenuAction(
                        label: 'Edit path',
                        icon: CupertinoIcons.pencil,
                        enabled: !_busy && directory != null,
                        onSelected: () => _togglePathEditor(directory!),
                      ),
                      if (_clipboard.isNotEmpty)
                        AppContextMenuAction(
                          label: 'Paste (${_clipboard.length})',
                          icon: CupertinoIcons.doc_on_clipboard,
                          enabled: !_busy && directory != null,
                          onSelected: () => _paste(directory!),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _navigation(directory, home),
            const SizedBox(height: 6),
            Row(
              children: [
                MacosIconButton(
                  semanticLabel: 'Grid view',
                  icon: const MacosIcon(
                    CupertinoIcons.square_grid_2x2,
                    size: 14,
                  ),
                  onPressed: () => setState(() => _grid = true),
                  backgroundColor: _grid ? launcherSidebar : null,
                ),
                MacosIconButton(
                  semanticLabel: 'List view',
                  icon: const MacosIcon(CupertinoIcons.list_bullet, size: 14),
                  onPressed: () => setState(() => _grid = false),
                  backgroundColor: !_grid ? launcherSidebar : null,
                ),
                const SizedBox(width: 4),
                MacosPopupButton<_FileSort>(
                  value: _sort,
                  items: [
                    for (final sort in _FileSort.values)
                      MacosPopupMenuItem(value: sort, child: Text(sort.label)),
                  ],
                  onChanged: (value) =>
                      setState(() => _sort = value ?? _FileSort.name),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: MacosSearchField(
                    controller: _search,
                    placeholder: 'Search folder',
                    onChanged: (value) => setState(() {
                      _query = value.trim().toLowerCase();
                      _selected.clear();
                    }),
                  ),
                ),
                MacosIconButton(
                  semanticLabel: 'Toggle inspector',
                  icon: const MacosIcon(CupertinoIcons.sidebar_right, size: 14),
                  onPressed: () =>
                      setState(() => _showInspector = !_showInspector),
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
            if (directory != null && visible.isEmpty && !_loading)
              Text(
                _query.isEmpty
                    ? 'This directory is empty.'
                    : 'No matching items.',
              ),
            if (directory != null)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final inspectorWidth = _showInspector
                        ? (constraints.maxWidth * 0.32).clamp(0, 176).toDouble()
                        : 0.0;
                    final showColumns =
                        constraints.maxWidth - inspectorWidth >= 340;
                    final listing = _grid
                        ? GridView.builder(
                            controller: _listingScroll,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: _gridTileWidth,
                                  mainAxisExtent: _gridTileHeight,
                                ),
                            itemCount: visible.length,
                            itemBuilder: (_, index) =>
                                _entry(directory, visible[index]),
                          )
                        : ListView.builder(
                            controller: _listingScroll,
                            itemExtent: _listItemHeight,
                            itemCount: visible.length,
                            itemBuilder: (_, index) => _entry(
                              directory,
                              visible[index],
                              showColumns: showColumns,
                            ),
                          );
                    return Row(
                      children: [
                        Expanded(
                          child: Focus(
                            focusNode: _listingFocus,
                            autofocus: true,
                            onKeyEvent: _typeToSelect,
                            child: Column(
                              children: [
                                if (!_grid && showColumns)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      children: [
                                        const Expanded(child: Text('Name')),
                                        const SizedBox(
                                          width: 88,
                                          child: Text('Size'),
                                        ),
                                        const SizedBox(
                                          width: 92,
                                          child: Text('Modified'),
                                        ),
                                        const SizedBox(width: 28),
                                      ],
                                    ),
                                  ),
                                Expanded(child: _dragSelectable(listing)),
                              ],
                            ),
                          ),
                        ),
                        if (_showInspector) ...[
                          SizedBox(
                            width: 1,
                            height: double.infinity,
                            child: ColoredBox(
                              color: MacosTheme.of(context).dividerColor,
                            ),
                          ),
                          SizedBox(
                            width: inspectorWidth,
                            child: _selectionDetails(),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            if (directory != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _selected.isEmpty
                          ? '${visible.length} items'
                          : '${_selected.length} selected',
                      style: theme.typography.caption2,
                    ),
                  ),
                  if (_selected.isNotEmpty) ...[
                    LauncherLink(
                      'Download',
                      onPressed: _busy
                          ? null
                          : () => _downloadSelected(directory),
                    ),
                    LauncherLink(
                      'Delete',
                      onPressed: _busy
                          ? null
                          : () => _delete(directory, _selected.toList()),
                    ),
                  ],
                  LauncherLink(
                    'Refresh',
                    icon: CupertinoIcons.arrow_clockwise,
                    onPressed: _busy ? null : () => _open(directory),
                  ),
                ],
              ),
          ],
        ),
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

enum _FileSort {
  name('Name'),
  modified('Modified'),
  size('Size');

  const _FileSort(this.label);
  final String label;
}

class _FileTextPreview extends StatefulWidget {
  const _FileTextPreview({
    super.key,
    required this.client,
    required this.path,
    required this.size,
  });

  final FileSystemClient client;
  final String path;
  final Int64 size;

  @override
  State<_FileTextPreview> createState() => _FileTextPreviewState();
}

class _FileTextPreviewState extends State<_FileTextPreview> {
  static const _limit = 8192;
  late final _download = widget.client.download(
    DownloadRequest(path: widget.path, length: Int64(_limit)),
    options: CallOptions(timeout: const Duration(seconds: 8)),
  );
  late final _text = _read();

  Future<String> _read() async {
    final bytes = <int>[];
    await for (final chunk in _download) {
      bytes.addAll(chunk.data.take(_limit - bytes.length));
    }
    if (bytes.contains(0))
      throw const FormatException('This file contains binary data.');
    return const Utf8Decoder(allowMalformed: true).convert(bytes);
  }

  @override
  void dispose() {
    unawaited(_download.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _text,
    builder: (context, snapshot) {
      final type = MacosTheme.of(context).typography;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Preview', style: type.headline),
          const SizedBox(height: 4),
          if (snapshot.hasError)
            SelectableText(
              'Preview unavailable: ${snapshot.error}',
              style: type.caption1,
            )
          else if (snapshot.data case final text?)
            Container(
              decoration: BoxDecoration(
                color: launcherPanel,
                border: Border.all(color: launcherBorder),
              ),
              width: double.infinity,
              padding: const EdgeInsets.all(6),
              child: SelectableText(
                text.isEmpty
                    ? 'Empty file'
                    : text.split('\n').take(12).join('\n'),
                style: type.caption2.copyWith(fontFamily: 'monospace'),
              ),
            )
          else
            const Text('Loading preview…'),
          if (widget.size > Int64(_limit) ||
              (snapshot.data?.split('\n').length ?? 0) > 12)
            Text('Showing the start of the file', style: type.caption2),
          const SizedBox(height: 8),
        ],
      );
    },
  );
}
