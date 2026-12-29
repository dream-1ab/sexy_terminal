import 'dart:ffi';

/// Removes the Win32 caption while retaining the native resize frame.
class WindowsWindowFrame {
  static final _user32 = DynamicLibrary.open('user32.dll');
  static final _getStyle = _user32
      .lookupFunction<
        Int32 Function(Pointer<Void>, Int32),
        int Function(Pointer<Void>, int)
      >('GetWindowLongW');
  static final _setStyle = _user32
      .lookupFunction<
        Int32 Function(Pointer<Void>, Int32, Int32),
        int Function(Pointer<Void>, int, int)
      >('SetWindowLongW');
  static final _setWindowPos = _user32
      .lookupFunction<
        Int32 Function(
          Pointer<Void>,
          Pointer<Void>,
          Int32,
          Int32,
          Int32,
          Int32,
          Uint32,
        ),
        int Function(Pointer<Void>, Pointer<Void>, int, int, int, int, int)
      >('SetWindowPos');
  static final _releaseCapture = _user32
      .lookupFunction<Int32 Function(), int Function()>('ReleaseCapture');
  static final _postMessage = _user32
      .lookupFunction<
        Int32 Function(Pointer<Void>, Uint32, UintPtr, IntPtr),
        int Function(Pointer<Void>, int, int, int)
      >('PostMessageW');

  static void hideCaption(Pointer<Void> window) {
    const styleIndex = -16; // GWL_STYLE
    const caption = 0x00c00000; // WS_CAPTION
    final style = _getStyle(window, styleIndex);
    _setStyle(window, styleIndex, style & ~caption);
    const refreshFrame =
        0x0037; // FRAMECHANGED | NOACTIVATE | NOZORDER | NOMOVE | NOSIZE
    _setWindowPos(window, nullptr, 0, 0, 0, 0, refreshFrame);
  }

  static void beginMove(Pointer<Void> window) {
    _releaseCapture();
    const systemCommand = 0x0112; // WM_SYSCOMMAND
    const moveCaption = 0xf012; // SC_MOVE | HTCAPTION
    _postMessage(window, systemCommand, moveCaption, 0);
  }
}
