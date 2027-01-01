// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: implementation_imports

import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/src/widgets/_window_linux.dart';
import 'package:flutter/src/widgets/_window_win32.dart';

import 'window_navigator/windows_window_frame.dart';

enum EmptyWindowPolicy { relaunchDefault, quitApplication, doNothing }

class WindowSpec {
  const WindowSpec({
    required this.id,
    required this.title,
    required this.builder,
    this.size,
    this.onClosed,
  });

  final String id;
  final String title;
  final Size? size;
  final WidgetBuilder builder;
  final VoidCallback? onClosed;
}

class WindowNavigator extends StatefulWidget {
  const WindowNavigator({
    super.key,
    required this.defaultWindow,
    this.emptyWindowPolicy = EmptyWindowPolicy.relaunchDefault,
    this.onQuitRequested,
  });

  final WindowSpec defaultWindow;
  final EmptyWindowPolicy emptyWindowPolicy;
  final Future<void> Function(BuildContext context)? onQuitRequested;

  static WindowNavigatorController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_WindowNavigatorScope>();
    assert(scope != null, 'No WindowNavigator found in the widget tree.');
    return scope!.controller;
  }

  @override
  State<WindowNavigator> createState() => _WindowNavigatorState();
}

class WindowNavigatorController {
  WindowNavigatorController._(this._state);

  final _WindowNavigatorState _state;

  void open(WindowSpec spec) => _state._open(spec);
  void openOrFocus(WindowSpec spec) => _state._open(spec);
  void openDefault() => _state._open(_state.widget.defaultWindow);
  void focus(String id) => _state._focus(id);
  void close(String id) => _state._close(id);
  void closeCurrent(BuildContext context) =>
      _state._controllerFor(context)?.destroy();
  void minimizeCurrent(BuildContext context) =>
      _state._controllerFor(context)?.setMinimized(true);
  void closeAll({bool quit = true}) => _state._closeAll(quit: quit);
  Future<void> requestQuit(BuildContext context) async {
    final callback = _state.widget.onQuitRequested;
    if (callback != null) await callback(context);
  }

  void registerContext(String id, BuildContext context) {
    _state._entryContexts[id] = context;
  }
}

class _WindowNavigatorState extends State<WindowNavigator> {
  late final WindowNavigatorController controller;
  late final WindowEntry _defaultEntry;
  final _entries = <String, _WindowHandle>{};
  final _openWorkspaces = ValueNotifier<List<WindowSpec>>([]);
  bool _disposing = false;

  final _entryContexts = <String, BuildContext>{};
  WindowRegistry? _registry;
  var _suppressEmptyPolicy = false;

  @override
  void initState() {
    super.initState();
    controller = WindowNavigatorController._(this);
    _defaultEntry = _createEntry(widget.defaultWindow);
    FocusManager.instance.addEarlyKeyEventHandler(_handleEarlyKeyEvent);
  }

  WindowEntry _createEntry(WindowSpec spec) {
    late final WindowEntry entry;
    final nativeController = WindowController(
      size: spec.size ?? const Size(980, 700),
      title: spec.title,
      delegate: _NavigatorWindowDelegate(
        onDestroyed: () {
          _registry?.unregister(entry);
          _entries.remove(spec.id);
          _entryContexts.remove(spec.id);
          _publishOpenWorkspaces();
          spec.onClosed?.call();
          _handleEmptyWindows();
        },
      ),
    );
    if (Platform.isLinux && nativeController is WindowControllerLinux) {
      nativeController.setDecorated(false);
    } else if (Platform.isWindows &&
        nativeController is WindowControllerWin32) {
      WindowsWindowFrame.hideCaption(nativeController.windowHandle);
    }
    entry = WindowEntry(
      controller: nativeController,
      builder: (context) {
        _registry ??= WindowRegistry.of(context);
        _entryContexts[spec.id] = context;
        final child = spec.builder(context);
        final showTitle = spec.id != widget.defaultWindow.id;
        final workspaceHeader = showTitle
            ? _WorkspaceWindowSwitcher(
                currentId: spec.id,
                windows: _openWorkspaces,
                navigator: controller,
              )
            : null;
        if (Platform.isMacOS) {
          return _MacosWindowHeader(
            controller: nativeController,
            workspaceHeader: workspaceHeader,
            child: child,
          );
        }
        if (Platform.isLinux || Platform.isWindows) {
          return _DesktopWindowHeader(
            controller: nativeController,
            height: 32,
            workspaceHeader: workspaceHeader,
            child: child,
          );
        }
        return child;
      },
    );
    _entries[spec.id] = _WindowHandle(spec: spec, entry: entry);
    _publishOpenWorkspaces();
    return entry;
  }

  void _publishOpenWorkspaces() {
    if (_disposing) return;
    _openWorkspaces.value = [
      for (final handle in _entries.values)
        if (handle.spec.id != widget.defaultWindow.id) handle.spec,
    ];
  }

  void _open(WindowSpec spec) {
    final registry = _registry;
    if (registry == null) return;
    final existing = _entries[spec.id];
    if (existing != null && !existing.controller.isDestroyed) {
      _focus(spec.id);
      return;
    }
    final entry = _createEntry(spec);
    registry.register(entry);
    (entry.controller as WindowController).activate();
  }

  void _focus(String id) {
    final window = _entries[id]?.controller;
    if (window == null || window.isDestroyed) return;
    if (window.isMinimized) window.setMinimized(false);
    window.activate();
  }

  void _close(String id) {
    _entries[id]?.controller.destroy();
  }

  void _closeAll({required bool quit}) {
    _suppressEmptyPolicy = true;
    final controllers = _entries.values
        .where((handle) => handle.spec.id != widget.defaultWindow.id)
        .map((handle) => handle.controller)
        .toList();
    for (final controller in controllers) {
      controller.destroy();
    }
    _suppressEmptyPolicy = false;
    if (quit) {
      ServicesBinding.instance.exitApplication(AppExitType.required);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(widget.defaultWindow);
      });
    }
  }

  WindowController? _controllerFor(BuildContext context) {
    final current = WindowScope.maybeOf(context);
    for (final handle in _entries.values) {
      if (identical(handle.controller, current)) return handle.controller;
    }
    return null;
  }

  KeyEventResult _handleEarlyKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || !HardwareKeyboard.instance.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final context = FocusManager.instance.primaryFocus?.context;
    final current = context == null ? null : _controllerFor(context);
    switch (event.logicalKey) {
      case LogicalKeyboardKey.keyN:
        controller.openDefault();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyM:
        if (current == null) return KeyEventResult.ignored;
        current.setMinimized(true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyW:
        if (current == null) return KeyEventResult.ignored;
        current.destroy();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyQ:
        final dialogContext = context ?? _entryContexts[_activeHandle?.spec.id];
        if (dialogContext == null) return KeyEventResult.ignored;
        unawaited(controller.requestQuit(dialogContext));
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  _WindowHandle? get _activeHandle {
    for (final handle in _entries.values) {
      if (!handle.controller.isDestroyed && handle.controller.isActivated) {
        return handle;
      }
    }
    return null;
  }

  void _minimizeActive() => _activeHandle?.controller.setMinimized(true);

  void _closeActive() => _activeHandle?.controller.destroy();

  Future<void> _requestQuitFromMenu() async {
    final context = _entryContexts[_activeHandle?.spec.id];
    if (context == null) {
      await ServicesBinding.instance.exitApplication(AppExitType.required);
      return;
    }
    final callback = widget.onQuitRequested;
    if (callback != null) await callback(context);
  }

  void _handleEmptyWindows() {
    if (_suppressEmptyPolicy || _entries.isNotEmpty) return;
    switch (widget.emptyWindowPolicy) {
      case EmptyWindowPolicy.relaunchDefault:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _open(widget.defaultWindow);
        });
      case EmptyWindowPolicy.quitApplication:
        ServicesBinding.instance.exitApplication(AppExitType.required);
      case EmptyWindowPolicy.doNothing:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: 'Sexy terminal',
          menus: [
            PlatformMenuItem(
              label: 'Quit Sexy terminal',
              onSelected: _requestQuitFromMenu,
            ),
          ],
        ),
        PlatformMenu(
          label: 'Window',
          menus: [
            PlatformMenuItem(
              label: 'New Window',
              onSelected: controller.openDefault,
            ),
            PlatformMenuItem(label: 'Minimize', onSelected: _minimizeActive),
            PlatformMenuItem(label: 'Close Window', onSelected: _closeActive),
          ],
        ),
      ],
      child: _WindowNavigatorScope(
        controller: controller,
        child: WindowManager(initialWindows: [_defaultEntry]),
      ),
    );
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_handleEarlyKeyEvent);
    _disposing = true;
    _openWorkspaces.dispose();
    _suppressEmptyPolicy = true;
    for (final handle in List<_WindowHandle>.from(_entries.values)) {
      if (!handle.controller.isDestroyed) handle.controller.destroy();
    }
    super.dispose();
  }
}

class _WindowHandle {
  const _WindowHandle({required this.spec, required this.entry});

  final WindowSpec spec;
  final WindowEntry entry;

  WindowController get controller => entry.controller as WindowController;
}

class _WindowNavigatorScope extends InheritedWidget {
  const _WindowNavigatorScope({required this.controller, required super.child});

  final WindowNavigatorController controller;

  @override
  bool updateShouldNotify(_WindowNavigatorScope oldWidget) =>
      controller != oldWidget.controller;
}

class _NavigatorWindowDelegate with WindowControllerDelegate {
  _NavigatorWindowDelegate({required this.onDestroyed});

  final VoidCallback onDestroyed;

  @override
  void onWindowDestroyed() {
    onDestroyed();
    super.onWindowDestroyed();
  }
}

/// Lets the launcher lay out its sidebar and main pane under AppKit's title bar.
class WindowHeaderInset extends InheritedWidget {
  const WindowHeaderInset({
    super.key,
    required this.height,
    required super.child,
  });

  final double height;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WindowHeaderInset>()?.height ??
      0;

  @override
  bool updateShouldNotify(WindowHeaderInset oldWidget) =>
      height != oldWidget.height;
}

/// Gives the native title bar a matching background and reserves its hit area
/// above the Flutter content.
class _MacosWindowHeader extends StatefulWidget {
  const _MacosWindowHeader({
    required this.controller,
    required this.workspaceHeader,
    required this.child,
  });

  final WindowController controller;
  final Widget? workspaceHeader;
  final Widget child;

  @override
  State<_MacosWindowHeader> createState() => _MacosWindowHeaderState();
}

class _MacosWindowHeaderState extends State<_MacosWindowHeader> {
  static const _channel = MethodChannel('reminal/window_chrome');
  int? _viewId;
  double _height = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final viewId = View.of(context).viewId;
    if (viewId == _viewId) return;
    _viewId = viewId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_configure(viewId));
    });
  }

  Future<void> _configure(int viewId) async {
    try {
      final height = await _channel.invokeMethod<double>(
        'configureWindowsControls',
        viewId,
      );
      if (!mounted || _viewId != viewId || height == null) return;
      setState(() => _height = height);
    } on PlatformException catch (error) {
      debugPrint('Could not style macOS window $viewId: ${error.message}');
    } on MissingPluginException {
      // The native frame is available before a macOS app rebuild.
    }
  }

  @override
  Widget build(BuildContext context) => _DesktopWindowHeader(
    controller: widget.controller,
    height: _height,
    workspaceHeader: widget.workspaceHeader,
    child: widget.child,
  );
}

class _WindowHeaderLayout extends StatelessWidget {
  const _WindowHeaderLayout({
    required this.height,
    required this.workspaceHeader,
    required this.child,
    required this.onDoubleTap,
    this.onPanStart,
  });

  final double height;
  final Widget? workspaceHeader;
  final Widget child;
  final VoidCallback onDoubleTap;
  final GestureDragStartCallback? onPanStart;

  @override
  Widget build(BuildContext context) {
    if (height <= 0) return child;
    if (workspaceHeader == null)
      return WindowHeaderInset(height: height, child: child);
    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: onDoubleTap,
          onPanStart: onPanStart,
          child: Container(
            height: height,
            width: double.infinity,
            color: const Color(0xff292929),
            alignment: Alignment.center,
            padding: EdgeInsets.only(
              left: Platform.isMacOS ? 86 : 8,
              right: Platform.isMacOS ? 12 : 136,
            ),
            child: workspaceHeader,
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _DesktopWindowHeader extends StatelessWidget {
  const _DesktopWindowHeader({
    required this.controller,
    required this.height,
    required this.workspaceHeader,
    required this.child,
  });

  final double height;
  final WindowController controller;
  final Widget? workspaceHeader;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (height <= 0) return child;
    final isMac = Platform.isMacOS;
    final window = controller;
    void toggleMaximized() {
      if (!window.isDestroyed && !window.isFullscreen) {
        window.setMaximized(!window.isMaximized);
      }
    }

    void beginMove(DragStartDetails details) {
      if (window.isDestroyed) return;
      switch (window) {
        case WindowControllerLinux():
          window.beginMoveDrag(button: 1);
        case WindowControllerWin32():
          WindowsWindowFrame.beginMove(window.windowHandle);
      }
    }

    return Stack(
      alignment: Alignment.topLeft,
      fit: StackFit.expand,
      children: [
        _WindowHeaderLayout(
          height: height,
          workspaceHeader: workspaceHeader,
          onDoubleTap: toggleMaximized,
          onPanStart: isMac ? null : beginMove,
          child: child,
        ),
        if (workspaceHeader == null)
          Positioned(
            left: 196,
            right: isMac ? 0 : 132,
            top: 0,
            height: height,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: toggleMaximized,
              onPanStart: isMac ? null : beginMove,
            ),
          ),
        Positioned(
          top: 0,
          left: isMac ? 13 : null,
          right: isMac ? null : 0,
          height: height,
          child: _WindowCaptionControls(
            controller: window,
            trafficLights: isMac,
          ),
        ),
        if (window is WindowControllerLinux)
          ListenableBuilder(
            listenable: window,
            builder: (context, _) => Stack(
              alignment: Alignment.topLeft,
              children: [
                if (!window.isDestroyed && !window.isMaximized)
                  for (final edge in WindowDragEdge.values)
                    _resizeHandle(window, edge),
              ],
            ),
          ),
      ],
    );
  }

  Widget _resizeHandle(WindowControllerLinux controller, WindowDragEdge edge) {
    const size = 4.0;
    final west =
        edge == WindowDragEdge.west ||
        edge == WindowDragEdge.northWest ||
        edge == WindowDragEdge.southWest;
    final east =
        edge == WindowDragEdge.east ||
        edge == WindowDragEdge.northEast ||
        edge == WindowDragEdge.southEast;
    final north =
        edge == WindowDragEdge.north ||
        edge == WindowDragEdge.northWest ||
        edge == WindowDragEdge.northEast;
    final south =
        edge == WindowDragEdge.south ||
        edge == WindowDragEdge.southWest ||
        edge == WindowDragEdge.southEast;
    return Positioned(
      left: west
          ? 0
          : east
          ? null
          : size,
      right: east
          ? 0
          : west
          ? null
          : size,
      top: north
          ? 0
          : south
          ? null
          : size,
      bottom: south
          ? 0
          : north
          ? null
          : size,
      width: west || east ? size : null,
      height: north || south ? size : null,
      child: MouseRegion(
        cursor: switch (edge) {
          WindowDragEdge.north ||
          WindowDragEdge.south => SystemMouseCursors.resizeUpDown,
          WindowDragEdge.west ||
          WindowDragEdge.east => SystemMouseCursors.resizeLeftRight,
          WindowDragEdge.northWest ||
          WindowDragEdge.southEast => SystemMouseCursors.resizeUpLeftDownRight,
          WindowDragEdge.northEast ||
          WindowDragEdge.southWest => SystemMouseCursors.resizeUpRightDownLeft,
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (event.buttons == kPrimaryMouseButton) {
              controller.beginResizeDrag(edge: edge, button: 1);
            }
          },
        ),
      ),
    );
  }
}

class _WorkspaceWindowSwitcher extends StatelessWidget {
  const _WorkspaceWindowSwitcher({
    required this.currentId,
    required this.windows,
    required this.navigator,
  });

  final String currentId;
  final ValueListenable<List<WindowSpec>> windows;
  final WindowNavigatorController navigator;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Material(
      type: MaterialType.transparency,
      child: Row(
        children: [
          _WindowSwitchButton(
            label: 'Launcher',
            icon: Icons.chevron_left,
            onPressed: navigator.openDefault,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ValueListenableBuilder<List<WindowSpec>>(
              valueListenable: windows,
              builder: (context, entries, _) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in entries)
                      _WindowSwitchButton(
                        label: entry.title,
                        icon: Icons.terminal,
                        selected: currentId == entry.id,
                        onPressed: () => navigator.focus(entry.id),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WindowSwitchButton extends StatelessWidget {
  const _WindowSwitchButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 13),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: selected
            ? const Color(0xfff4f4f4)
            : const Color(0xffbdbdbd),
        backgroundColor: selected ? const Color(0xff414141) : null,
        textStyle: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 25),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
      ),
    ),
  );
}

class _WindowCaptionControls extends StatelessWidget {
  const _WindowCaptionControls({
    required this.controller,
    required this.trafficLights,
  });

  final bool trafficLights;

  final WindowController controller;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Material(
      type: MaterialType.transparency,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.isDestroyed) return const SizedBox.shrink();
          final maximized = controller.isMaximized;
          if (trafficLights) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TrafficLight(
                  label: 'Close',
                  color: const Color(0xffff5f57),
                  icon: Icons.close,
                  onPressed: controller.destroy,
                ),
                _TrafficLight(
                  label: 'Minimize',
                  color: const Color(0xfffebc2e),
                  icon: Icons.horizontal_rule,
                  onPressed: () => controller.setMinimized(true),
                ),
                _TrafficLight(
                  label: controller.isFullscreen
                      ? 'Exit fullscreen'
                      : 'Enter fullscreen',
                  color: const Color(0xff28c840),
                  icon: Icons.fullscreen,
                  onPressed: () =>
                      controller.setFullscreen(!controller.isFullscreen),
                ),
              ],
            );
          }
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WindowCaptionButton(
                label: 'Minimize',
                icon: Icons.horizontal_rule,
                onPressed: () => controller.setMinimized(true),
              ),
              _WindowCaptionButton(
                label: maximized ? 'Restore' : 'Maximize',
                icon: maximized ? Icons.filter_none : Icons.crop_square,
                onPressed: () =>
                    controller.setMaximized(!controller.isMaximized),
              ),
              _WindowCaptionButton(
                label: 'Close',
                icon: Icons.close,
                hoverColor: const Color(0xffe81123),
                onPressed: controller.destroy,
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _WindowCaptionButton extends StatelessWidget {
  const _WindowCaptionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.hoverColor = const Color(0xff3c3c3c),
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color hoverColor;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: SizedBox(
      width: 44,
      child: TextButton(
        style:
            TextButton.styleFrom(
              foregroundColor: const Color(0xffefefef),
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              shape: const RoundedRectangleBorder(),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.focused) ||
                        states.contains(WidgetState.pressed)
                    ? hoverColor
                    : null,
              ),
            ),
        onPressed: onPressed,
        child: Icon(icon, size: 15),
      ),
    ),
  );
}

class _TrafficLight extends StatelessWidget {
  const _TrafficLight({
    required this.label,
    required this.color,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox.square(
        dimension: 14,
        child: TextButton(
          style:
              TextButton.styleFrom(
                backgroundColor: color,
                foregroundColor: const Color(0xff272727),
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ).copyWith(
                iconColor: WidgetStateProperty.resolveWith(
                  (states) =>
                      states.contains(WidgetState.hovered) ||
                          states.contains(WidgetState.focused) ||
                          states.contains(WidgetState.pressed)
                      ? const Color(0xff272727)
                      : const Color(0x00000000),
                ),
              ),
          onPressed: onPressed,
          child: Icon(icon, size: 10),
        ),
      ),
    ),
  );
}
