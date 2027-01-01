import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:xterm/src/ui/custom_text_edit.dart';

import '../../../../../state/app_state.dart';
import '../../../../../daemon/connection.dart';
import '../../../../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../../../../../entities/terminal_theme_preset.dart';
import 'terminal_canvas.dart';
import '../../../../widgets/window_file_drop.dart';

class TerminalPane extends StatefulWidget {
  const TerminalPane({
    super.key,
    required this.connection,
    required this.session,
    this.initiallyRunning = true,
    this.themePreset,
    this.onRunningChanged,
    this.mobile = false,
    this.controls,
  });
  final bool mobile;
  final Widget Function(
    BuildContext,
    void Function(rpc.AttachRequest),
    VoidCallback,
    VoidCallback?,
  )?
  controls;
  final DaemonConnection connection;
  final rpc.SessionRef session;
  final bool initiallyRunning;
  final TerminalThemePreset? themePreset;
  final ValueChanged<bool>? onRunningChanged;

  @override
  State<TerminalPane> createState() => _TerminalPaneState();
}

class _TerminalPaneState extends State<TerminalPane>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final _focus = FocusNode();
  String? _composingText;
  final _textInput = GlobalKey<CustomTextEditState>();
  final _rows = <int, List<rpc.Cell>>{};
  final _historyRows = <List<rpc.Cell>>[];
  final _primary = <List<rpc.Cell>>[];
  final _alternate = <List<rpc.Cell>>[];
  final _pendingPrimary = <List<rpc.Cell>>[];
  final _pendingAlternate = <List<rpc.Cell>>[];
  int _history = 0;
  double _scrollOffset = 0;
  late final _momentum = AnimationController.unbounded(vsync: this)
    ..addListener(_advanceMomentum);
  VelocityTracker? _panVelocity;
  double _momentumRowHeight = 1;
  int? _momentumAttachment;
  bool _alternateActive = false;

  (int, int)? _anchor, _selectionEnd, _lastMouseCell;
  final _selectionPaint = ValueNotifier<int>(0);
  double _wheelRemainder = 0;

  int? _dragPointer, _mouseButton;
  rpc.ScreenUpdate? _screen;
  rpc.Size? _size;
  rpc.Size? _sentSize;
  Timer? _resizeTimer;
  StreamController<rpc.AttachRequest>? _input;
  StreamSubscription<rpc.ScreenUpdate>? _output;
  String? _status;
  bool _stopped = false;
  bool _attaching = false;
  bool? _visible;
  var _attachment = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_clearCompositionOnBlur);
    if (widget.initiallyRunning) {
      _attach();
    } else {
      _stopped = true;
      _status = 'Terminal stopped';
    }
  }

  void _clearCompositionOnBlur() {
    if (!_focus.hasFocus && _composingText != null) {
      setState(() => _composingText = null);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context);
    if (visible && _visible == false) _focus.requestFocus();
    _visible = visible;
  }

  void _attach() {
    _composingText = null;
    final attachment = ++_attachment;
    _resizeTimer?.cancel();
    _resizeTimer = null;
    if (_output case final output?) unawaited(output.cancel());
    if (_input case final input?) unawaited(input.close());
    final input = _input = StreamController<rpc.AttachRequest>();
    _sentSize = null;
    _screen = null;
    _anchor = _selectionEnd = _lastMouseCell = null;
    _dragPointer = _mouseButton = null;
    _rows.clear();
    _historyRows.clear();
    _primary.clear();
    _alternate.clear();
    _pendingPrimary.clear();
    _pendingAlternate.clear();
    _history = 0;
    _momentum.stop();
    _scrollOffset = 0;
    _alternateActive = false;
    _stopped = false;
    _attaching = true;
    _status = 'Attaching…';
    input.add(rpc.AttachRequest(session: widget.session, fullBuffers: true));
    _output = widget.connection.client
        .attach(input.stream)
        .listen(
          (update) {
            if (!mounted || attachment != _attachment) return;
            if (update.hasBufferChunk()) {
              (update.bufferChunk.alternate
                      ? _pendingAlternate
                      : _pendingPrimary)
                  .addAll(update.bufferChunk.rows.map((row) => row.cells));
              return;
            }
            final screen = _screen;
            if (update.hasBaseRevision() &&
                (screen == null ||
                    update.generation != screen.generation ||
                    update.baseRevision != screen.revision)) {
              setState(_attach);
              return;
            }
            final firstScreen = _screen == null;
            setState(() {
              if (!update.hasBaseRevision()) {
                _rows.clear();
                if (_alternateActive != update.alternateScreen) {
                  _momentum.stop();
                  _wheelRemainder = 0;
                }
                _alternateActive = update.alternateScreen;
                _anchor = _selectionEnd = null;
                _history = update.retainedHistoryRows;
                _primary
                  ..clear()
                  ..addAll(_pendingPrimary.skip(_history));
                _alternate
                  ..clear()
                  ..addAll(_pendingAlternate);
                _historyRows
                  ..clear()
                  ..addAll(_pendingPrimary.take(_history));
                _scrollOffset = _scrollOffset.clamp(0.0, _history.toDouble());
                final active = _alternateActive ? _alternate : _primary;
                for (var index = 0; index < active.length; index++) {
                  _rows[index] = active[index];
                }
              } else {
                final drop = update.historyDrop.clamp(0, _historyRows.length);
                _historyRows.removeRange(0, drop);
                _historyRows.addAll(_pendingPrimary);
                _history = _historyRows.length;
                if (_scrollOffset > 0 && _pendingPrimary.isNotEmpty) {
                  _momentum.stop();
                  _scrollOffset = (_scrollOffset + _pendingPrimary.length)
                      .clamp(0.0, _history.toDouble());
                }
              }
              _pendingPrimary.clear();
              _pendingAlternate.clear();
              for (final row in update.rows) {
                _rows[row.index] = row.cells;
                final active = _alternateActive ? _alternate : _primary;
                if (row.index < active.length) active[row.index] = row.cells;
              }
              _screen = update;
              _attaching = false;
              _status = null;
            });
            if (firstScreen) widget.onRunningChanged?.call(true);
            if (_sentSize == null && _size != null) _resize(_size!);
          },
          onError: (Object error) {
            if (mounted && attachment == _attachment)
              setState(() {
                _attaching = false;
                _status = error.toString();
              });
          },
          onDone: () {
            if (mounted && attachment == _attachment)
              setState(() {
                _attaching = false;
                if (_status == null || _status == 'Attaching…') {
                  _stopped = true;
                  _status = 'Terminal stopped';
                }
              });
          },
        );
  }

  void _send(rpc.AttachRequest request) => _input?.add(request);

  void _resize(rpc.Size size) {
    if (size == _size && _resizeTimer != null) return;
    _size = size;
    _resizeTimer?.cancel();
    _resizeTimer = null;
    if (_screen == null || _status != null || size == _sentSize) return;
    _resizeTimer = Timer(const Duration(milliseconds: 300), () {
      _resizeTimer = null;
      if (_status != null) return;
      _sentSize = size;
      _send(rpc.AttachRequest(resize: size));
    });
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || _status != null) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyC &&
        (keyboard.isMetaPressed ||
            (keyboard.isControlPressed && keyboard.isShiftPressed)) &&
        _anchor != null &&
        _selectionEnd != null) {
      unawaited(Clipboard.setData(ClipboardData(text: _selectedText())));
      return KeyEventResult.handled;
    }
    if (keyboard.isMetaPressed && key == LogicalKeyboardKey.keyV) {
      unawaited(
        Clipboard.getData(Clipboard.kTextPlain).then((value) {
          if (mounted && value?.text != null)
            _send(rpc.AttachRequest(text: value!.text!));
        }),
      );
      return KeyEventResult.handled;
    }
    if (keyboard.isMetaPressed) return KeyEventResult.ignored;

    final kind = switch (key) {
      LogicalKeyboardKey.arrowUp => rpc.Key_Kind.UP,
      LogicalKeyboardKey.arrowDown => rpc.Key_Kind.DOWN,
      LogicalKeyboardKey.arrowLeft => rpc.Key_Kind.LEFT,
      LogicalKeyboardKey.arrowRight => rpc.Key_Kind.RIGHT,
      LogicalKeyboardKey.enter ||
      LogicalKeyboardKey.numpadEnter => rpc.Key_Kind.ENTER,
      LogicalKeyboardKey.backspace => rpc.Key_Kind.BACKSPACE,
      LogicalKeyboardKey.tab => rpc.Key_Kind.TAB,
      LogicalKeyboardKey.escape => rpc.Key_Kind.ESCAPE,
      _ => rpc.Key_Kind.CHARACTER,
    };
    final character = keyboard.isControlPressed
        ? key.keyLabel
        : event.character ?? '';
    if (const bool.fromEnvironment('REMINAL_TRACE_IME') &&
        kind == rpc.Key_Kind.CHARACTER) {
      debugPrint(
        'IME key ${character.runes.toList()} '
        'alt=${keyboard.isAltPressed} ctrl=${keyboard.isControlPressed} '
        'attached=${_textInput.currentState?.hasInputConnection}',
      );
    }
    if (kind == rpc.Key_Kind.CHARACTER) {
      if (!keyboard.isControlPressed &&
          !keyboard.isAltPressed &&
          _textInput.currentState?.hasInputConnection == true) {
        // The platform sends ordinary text after the input method commits it.
        return KeyEventResult.ignored;
      }
      if (character.isEmpty ||
          (keyboard.isControlPressed && character.runes.length != 1)) {
        return KeyEventResult.ignored;
      }
      if (character.runes.length != 1) {
        _send(rpc.AttachRequest(text: character));
        return KeyEventResult.handled;
      }
    }
    _send(
      rpc.AttachRequest(
        key: rpc.Key(
          kind: kind,
          character: kind == rpc.Key_Kind.CHARACTER ? character : '',
          ctrl: keyboard.isControlPressed,
          alt: keyboard.isAltPressed,
          shift: keyboard.isShiftPressed,
        ),
      ),
    );
    return KeyEventResult.handled;
  }

  Map<int, List<rpc.Cell>> _viewRows() {
    if (_alternateActive || _scrollOffset == 0) return Map.of(_rows);
    final start = _history - _scrollOffset.ceil();
    final height = _viewportRows;
    return {
      for (var row = 0; row < height; row++)
        if (start + row >= 0 && start + row < _history)
          row: _historyRows[start + row]
        else if (_rows[start + row - _history] case final cells?)
          row: cells,
    };
  }

  int _viewportRows = 1;
  double get _fractionalRow =>
      _alternateActive ? 0 : _scrollOffset.ceil() - _scrollOffset;

  bool get _reportsMouse =>
      _status == null &&
      _screen != null &&
      _screen!.mouseMode != rpc.MouseMode.MOUSE_OFF &&
      (_alternateActive || _scrollOffset == 0);

  (int, int) _cellAt(Offset point, Size cell) {
    return (
      (point.dy / cell.height + _fractionalRow).floor().clamp(
        0,
        _viewportRows - 1,
      ),
      (point.dx / cell.width).floor().clamp(0, (_size?.cols ?? 1) - 1),
    );
  }

  void _reportMouse((int, int) point, int button, {bool release = false}) {
    final screen = _screen;
    if (screen == null) return;
    final keyboard = HardwareKeyboard.instance;
    final modifiers =
        (keyboard.isShiftPressed ? 4 : 0) |
        (keyboard.isAltPressed ? 8 : 0) |
        (keyboard.isControlPressed ? 16 : 0);
    final (row, col) = point;
    final x = col + 1, y = row + 1;
    final List<int> bytes;
    switch (screen.mouseEncoding) {
      case rpc.MouseEncoding.MOUSE_SGR:
        bytes = ascii.encode(
          '\x1b[<${button | modifiers};$x;$y${release ? 'm' : 'M'}',
        );
      case rpc.MouseEncoding.MOUSE_UTF8:
        bytes = [
          27,
          91,
          77,
          ...utf8.encode(
            String.fromCharCodes([
              32 + ((release ? 3 : button) | modifiers),
              32 + x,
              32 + y,
            ]),
          ),
        ];
      default:
        if (x > 223 || y > 223) return;
        bytes = [
          27,
          91,
          77,
          32 + ((release ? 3 : button) | modifiers),
          32 + x,
          32 + y,
        ];
    }
    _send(rpc.AttachRequest(protocolBytes: bytes));
  }

  static const _touchDevices = {PointerDeviceKind.touch};

  bool _usesTouchGestures(PointerEvent event) =>
      widget.mobile && _touchDevices.contains(event.kind);

  Widget _touchSurface(Widget child, Size cell) => GestureDetector(
    supportedDevices: _touchDevices,
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _momentum.stop(),
    onTapUp: (details) {
      if (_anchor != null) {
        setState(() => _anchor = _selectionEnd = null);
        _selectionPaint.value++;
      }
      if (_reportsMouse) {
        final point = _cellAt(details.localPosition, cell);
        _reportMouse(point, 0);
        if (_screen!.mouseMode != rpc.MouseMode.MOUSE_PRESS) {
          _reportMouse(point, 0, release: true);
        }
      } else {
        _focus.requestFocus();
        _textInput.currentState?.requestKeyboard();
      }
    },
    onVerticalDragStart: (_) {
      _momentum.stop();
      _wheelRemainder = 0;
    },
    onVerticalDragUpdate: (details) =>
        _scroll(details.localPosition, -details.delta.dy, cell, precise: true),
    onVerticalDragEnd: (details) {
      if (!_reportsMouse) {
        _animateMomentum(cell, details.velocity.pixelsPerSecond.dy);
      }
    },
    onLongPressStart: (details) {
      _momentum.stop();
      final point = _cellAt(details.localPosition, cell);
      _anchor = _selectionEnd = point;
      _selectionPaint.value++;
    },
    onLongPressMoveUpdate: (details) {
      final point = _cellAt(details.localPosition, cell);
      if (point != _selectionEnd) {
        _selectionEnd = point;
        _selectionPaint.value++;
      }
    },
    child: child,
  );

  void _pointerDown(PointerDownEvent event, Size cell) {
    if (_usesTouchGestures(event)) return;
    _momentum.stop();
    _setScrollOffset(_scrollOffset);
    _focus.requestFocus();
    if (_dragPointer != null) return;
    final point = _cellAt(event.localPosition, cell);
    if (_reportsMouse && !HardwareKeyboard.instance.isShiftPressed) {
      final button = switch (event.buttons) {
        kPrimaryMouseButton => 0,
        kMiddleMouseButton => 1,
        kSecondaryMouseButton => 2,
        _ => null,
      };
      if (button == null) return;
      _dragPointer = event.pointer;
      _mouseButton = button;
      _lastMouseCell = point;
      setState(() => _anchor = _selectionEnd = null);
      _reportMouse(point, button);
    } else if (event.buttons == kPrimaryMouseButton) {
      _dragPointer = event.pointer;
      _anchor = point;
      _selectionEnd = null;
      _selectionPaint.value++;
    }
  }

  void _pointerMove(PointerMoveEvent event, Size cell) {
    if (_usesTouchGestures(event)) return;
    if (event.pointer != _dragPointer) return;
    final point = _cellAt(event.localPosition, cell);
    if (_mouseButton case final button?) {
      final mode = _screen?.mouseMode;
      if (_reportsMouse &&
          point != _lastMouseCell &&
          (mode == rpc.MouseMode.MOUSE_DRAG ||
              mode == rpc.MouseMode.MOUSE_ANY_MOTION)) {
        _lastMouseCell = point;
        _reportMouse(point, button | 32);
      }
    } else {
      if (_selectionEnd != point) {
        _selectionEnd = point;
        _selectionPaint.value++;
      }
    }
  }

  void _pointerEnd(PointerEvent event, Size cell) {
    if (_usesTouchGestures(event)) return;
    if (_dragPointer != event.pointer) return;
    if (_mouseButton case final button?) {
      if (_reportsMouse && _screen!.mouseMode != rpc.MouseMode.MOUSE_PRESS) {
        _reportMouse(_cellAt(event.localPosition, cell), button, release: true);
      }
    }
    _dragPointer = _mouseButton = null;
    _lastMouseCell = null;
  }

  bool _selected(int row, int col) {
    final anchor = _anchor, end = _selectionEnd;
    if (anchor == null || end == null) return false;
    final (first, last) = _compare(anchor, end) <= 0
        ? (anchor, end)
        : (end, anchor);
    return _compare(first, (row, col)) <= 0 && _compare((row, col), last) <= 0;
  }

  int _compare((int, int) a, (int, int) b) =>
      a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1);

  String _selectedText() {
    final rows = _viewRows();
    final first = math.min(_anchor!.$1, _selectionEnd!.$1);
    final last = math.max(_anchor!.$1, _selectionEnd!.$1);
    return [
      for (var row = first; row <= last; row++)
        (rows[row] ?? [])
            .asMap()
            .entries
            .where(
              (entry) => _selected(row, entry.key) && !entry.value.continuation,
            )
            .map((entry) => entry.value.text.isEmpty ? ' ' : entry.value.text)
            .join()
            .trimRight(),
    ].join('\n');
  }

  void _scroll(
    Offset position,
    double delta,
    Size cell, {
    bool precise = false,
  }) {
    if (delta == 0) return;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    if (!shift && (_reportsMouse || (_alternateActive && _status == null))) {
      _wheelRemainder += delta;
      final steps = precise ? (_wheelRemainder.abs() / cell.height).floor() : 1;
      if (steps == 0) return;
      final up = _wheelRemainder < 0;
      _wheelRemainder = precise
          ? _wheelRemainder.sign * (_wheelRemainder.abs() % cell.height)
          : 0;
      for (var step = 0; step < math.min(steps, 12); step++) {
        if (_reportsMouse) {
          _reportMouse(_cellAt(position, cell), up ? 64 : 65);
        } else {
          _send(
            rpc.AttachRequest(
              key: rpc.Key(kind: up ? rpc.Key_Kind.UP : rpc.Key_Kind.DOWN),
            ),
          );
        }
      }
    } else if (!_alternateActive && _history > 0) {
      _momentum.stop();
      _setScrollOffset(_scrollOffset - delta / cell.height);
    }
  }

  void _setScrollOffset(double offset) {
    final next = offset.clamp(0.0, _history.toDouble());
    if (next == _scrollOffset) return;
    setState(() {
      _anchor = _selectionEnd = null;
      _scrollOffset = next;
    });
  }

  void _advanceMomentum() {
    if (_momentumAttachment != _attachment || _alternateActive) return;
    final offset = _momentum.value / _momentumRowHeight;
    _setScrollOffset(offset);
    if (offset <= 0 || offset >= _history) _momentum.stop();
  }

  void _startMomentum(Size cell) {
    final velocity = _panVelocity?.getVelocity().pixelsPerSecond.dy ?? 0;
    _panVelocity = null;
    _animateMomentum(cell, velocity);
  }

  void _animateMomentum(Size cell, double velocity) {
    if (_alternateActive || _history == 0 || velocity.abs() < 50) return;
    _momentumRowHeight = cell.height;
    _momentumAttachment = _attachment;
    _momentum.animateWith(
      ClampingScrollSimulation(
        position: _scrollOffset * cell.height,
        velocity: velocity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final globalAppearance = context.watch<AppState>().globalAppearance;
    final appearance = globalAppearance.copyWith(
      theme: widget.themePreset?.theme,
      fontSize: widget.mobile ? globalAppearance.mobileFontSize : null,
    );
    final cell = TerminalCanvas.measureCell(appearance);
    Widget content = CustomTextEdit(
      key: _textInput,
      focusNode: _focus,
      autofocus: !widget.mobile,
      readOnly: _status != null,
      keyboardAppearance: Brightness.dark,
      onInsert: (text) {
        if (_status == null && text.isNotEmpty) {
          if (const bool.fromEnvironment('REMINAL_TRACE_IME')) {
            debugPrint('IME send ${text.runes.toList()}');
          }
          _send(rpc.AttachRequest(text: text));
        }
      },
      onComposing: (text) {
        if (_composingText != text) setState(() => _composingText = text);
      },
      deleteDetection: widget.mobile,
      enableSuggestions: widget.mobile,
      onDelete: () {
        if (widget.mobile && _status == null) {
          _send(rpc.AttachRequest(key: rpc.Key(kind: rpc.Key_Kind.BACKSPACE)));
        }
      },
      onAction: (action) {
        if (_status == null &&
            (action == TextInputAction.newline ||
                action == TextInputAction.done)) {
          _send(rpc.AttachRequest(key: rpc.Key(kind: rpc.Key_Kind.ENTER)));
        }
      },
      onKeyEvent: _key,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _focus.requestFocus();
          if (widget.mobile) _textInput.currentState?.requestKeyboard();
        },
        child: ColoredBox(
          color: appearance.theme.background,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!context.mounted || !_focus.hasFocus) return;
                  final box = context.findRenderObject();
                  if (box is! RenderBox || !box.hasSize) return;
                  final cursor = _screen?.cursor;
                  _textInput.currentState?.setEditableRect(
                    Offset.zero & box.size,
                    Offset(
                          (cursor?.col ?? 0) * cell.width,
                          (cursor?.row ?? 0) * cell.height,
                        ) &
                        cell,
                    transform: box.getTransformTo(null),
                  );
                });
                _viewportRows = math.max(
                  1,
                  ((constraints.maxHeight / cell.height) + _fractionalRow)
                      .ceil(),
                );
                final viewport = rpc.Size(
                  cols: (constraints.maxWidth / cell.width).floor().clamp(
                    2,
                    1024,
                  ),
                  rows: (constraints.maxHeight / cell.height).floor().clamp(
                    1,
                    1024,
                  ),
                );
                if (viewport != _size) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _resize(viewport);
                  });
                }
                final canvas = TerminalCanvas(
                  rows: _viewRows(),
                  cursor: !_alternateActive && _scrollOffset != 0
                      ? null
                      : _screen?.cursor,
                  appearance: appearance,
                  cell: cell,
                  verticalOffset: _fractionalRow * cell.height,
                  selectionChanges: _selectionPaint,
                  selection: () => (_anchor, _selectionEnd),
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) => _pointerDown(event, cell),
                      onPointerMove: (event) => _pointerMove(event, cell),
                      onPointerUp: (event) => _pointerEnd(event, cell),
                      onPointerCancel: (event) => _pointerEnd(event, cell),
                      onPointerHover: (event) {
                        final point = _cellAt(event.localPosition, cell);
                        if (_reportsMouse &&
                            !HardwareKeyboard.instance.isShiftPressed &&
                            _screen!.mouseMode ==
                                rpc.MouseMode.MOUSE_ANY_MOTION &&
                            point != _lastMouseCell) {
                          _lastMouseCell = point;
                          _reportMouse(point, 35);
                        }
                      },
                      onPointerPanZoomStart: (event) {
                        _momentum.stop();
                        _wheelRemainder = 0;
                        if (!_alternateActive &&
                            (!_reportsMouse ||
                                HardwareKeyboard.instance.isShiftPressed)) {
                          _panVelocity = VelocityTracker.withKind(event.kind)
                            ..addPosition(event.timeStamp, Offset.zero);
                        } else {
                          _panVelocity = null;
                        }
                      },
                      onPointerPanZoomUpdate: (event) {
                        _panVelocity?.addPosition(event.timeStamp, event.pan);
                        _scroll(
                          event.localPosition,
                          -event.panDelta.dy,
                          cell,
                          precise: true,
                        );
                      },
                      onPointerPanZoomEnd: (_) => _startMomentum(cell),
                      onPointerSignal: (signal) {
                        if (signal is PointerScrollEvent &&
                            signal.scrollDelta.dy != 0) {
                          GestureBinding.instance.pointerSignalResolver
                              .register(signal, (_) {
                                _scroll(
                                  signal.localPosition,
                                  signal.scrollDelta.dy,
                                  cell,
                                );
                              });
                        }
                      },
                      child: widget.mobile
                          ? _touchSurface(canvas, cell)
                          : canvas,
                    ),
                    if (_status == null && _focus.hasFocus)
                      if (_composingText case final String composing
                          when composing.isNotEmpty)
                        Positioned(
                          left: ((_screen?.cursor.col ?? 0) * cell.width).clamp(
                            0.0,
                            math.max(0.0, constraints.maxWidth - cell.width),
                          ),
                          top: ((_screen?.cursor.row ?? 0) * cell.height).clamp(
                            0.0,
                            math.max(0.0, constraints.maxHeight - cell.height),
                          ),
                          right: 0,
                          child: IgnorePointer(
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                composing,
                                style: TextStyle(
                                  color: appearance.theme.foreground,
                                  backgroundColor: appearance.theme.background,
                                  fontFamily: appearance.fontFamily,
                                  fontFamilyFallback:
                                      appearance.fontFamilyFallback,
                                  fontSize: appearance.fontSize,
                                  height: appearance.lineHeight,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ),
                    if (_stopped)
                      Center(
                        child: PushButton(
                          controlSize: ControlSize.regular,
                          onPressed: () {
                            setState(_attach);
                            _focus.requestFocus();
                          },
                          child: const Text('Start terminal'),
                        ),
                      )
                    else if (_status case final status?)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: MacosTheme.of(context).canvasColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SelectableText(status),
                                if (!_attaching) ...[
                                  const SizedBox(height: 8),
                                  PushButton(
                                    controlSize: ControlSize.regular,
                                    onPressed: () {
                                      setState(_attach);
                                      _focus.requestFocus();
                                    },
                                    child: const Text('Attach again'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    if (Platform.isMacOS || Platform.isWindows) {
      content = WindowFileDrop(
        onDrop: (files) {
          if (_status != null || files.isEmpty) return;
          final paths = files
              .map((file) => "'${file.replaceAll("'", "'\"'\"'")}'")
              .join(' ');
          _send(rpc.AttachRequest(text: paths));
        },
        child: content,
      );
    }
    final controls = widget.controls;
    if (controls == null) return content;
    return Column(
      children: [
        Expanded(child: content),
        ListenableBuilder(
          listenable: _selectionPaint,
          builder: (context, _) => controls(
            context,
            (request) {
              if (_status == null) _send(request);
            },
            () => _textInput.currentState?.requestKeyboard(),
            _anchor != null && _selectionEnd != null
                ? () {
                    if (_anchor != null && _selectionEnd != null) {
                      unawaited(
                        Clipboard.setData(ClipboardData(text: _selectedText())),
                      );
                    }
                  }
                : null,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _attachment++;
    _resizeTimer?.cancel();
    if (_output case final output?) unawaited(output.cancel());
    if (_input case final input?) unawaited(input.close());
    _momentum.dispose();
    _selectionPaint.dispose();
    _focus.removeListener(_clearCompositionOnBlur);
    _focus.dispose();
    super.dispose();
  }
}
