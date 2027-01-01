import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/widgets.dart';
import 'package:xterm/xterm.dart' show TerminalTheme;

import '../../../../../daemon/generated/terminal.pb.dart' as rpc;
import '../../../../../entities/terminal_appearance.dart';

/// Renders a terminal viewport from styled rows supplied by its caller.
class TerminalCanvas extends StatelessWidget {
  const TerminalCanvas({
    super.key,
    required this.rows,
    required this.appearance,
    required this.cell,
    this.cursor,
    this.verticalOffset = 0,
    this.selectionChanges,
    this.selection,
  });

  final Map<int, List<rpc.Cell>> rows;
  final rpc.Cursor? cursor;
  final TerminalAppearanceProfile appearance;
  final Size cell;
  final double verticalOffset;
  final Listenable? selectionChanges;

  /// Endpoints use zero-based (row, column) coordinates in the viewport.
  final ((int, int)?, (int, int)?) Function()? selection;

  static Size measureCell(TerminalAppearanceProfile appearance) {
    final metrics = TextPainter(
      text: TextSpan(text: 'M', style: _style(appearance)),
      textDirection: TextDirection.ltr,
    )..layout();
    final size = Size(metrics.width, metrics.height);
    metrics.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: appearance.theme.background,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _ScreenPainter(
              rows,
              cursor,
              appearance,
              cell,
              verticalOffset,
            ),
          ),
        ),
        if (selection case final range?)
          RepaintBoundary(
            child: CustomPaint(
              painter: _SelectionPainter(
                selectionChanges,
                range,
                appearance.theme.selection,
                cell,
                verticalOffset,
              ),
            ),
          ),
      ],
    ),
  );
}

TextStyle _style(TerminalAppearanceProfile appearance) => TextStyle(
  fontFamily: appearance.fontFamily,
  fontFamilyFallback: appearance.fontFamilyFallback,
  fontSize: appearance.fontSize,
  height: appearance.lineHeight,
);

class _ScreenPainter extends CustomPainter {
  _ScreenPainter(
    this.rows,
    this.cursor,
    this.appearance,
    this.cell,
    this.verticalOffset,
  );
  final Map<int, List<rpc.Cell>> rows;
  final rpc.Cursor? cursor;
  final TerminalAppearanceProfile appearance;
  final Size cell;
  final double verticalOffset;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final theme = appearance.theme;
    final text = TextPainter(textDirection: TextDirection.ltr);
    final paint = Paint();
    final style = _style(appearance).copyWith(
      fontFeatures: const [
        FontFeature.disable('liga'),
        FontFeature.disable('clig'),
        FontFeature.disable('calt'),
      ],
    );
    final rtl = RegExp(r'[\u0590-\u08ff\ufb1d-\ufdff\ufe70-\ufeff]');
    for (final entry in rows.entries) {
      final y = entry.key * cell.height - verticalOffset;
      if (y >= size.height || y + cell.height <= 0) continue;
      final cells = entry.value;
      final last = cells.lastIndexWhere((value) => value.text.isNotEmpty);
      final spans = <TextSpan>[];
      final run = StringBuffer();
      TextStyle? runStyle;
      var runStart = 0;
      final hasRtl = cells.any((value) => rtl.hasMatch(value.text));

      void flush() {
        if (run.isEmpty) return;
        final span = TextSpan(text: run.toString(), style: runStyle);
        run.clear();
        if (hasRtl) {
          spans.add(span);
        } else {
          text.text = span;
          text.layout();
          text.paint(canvas, Offset(runStart * cell.width, y));
        }
      }

      for (var col = 0; col < cells.length; col++) {
        final value = cells[col];
        if (value.continuation) continue;
        var foreground = _color(value.foreground, theme.foreground, theme);
        var background = _color(value.background, theme.background, theme);
        if (value.inverse) (foreground, background) = (background, foreground);
        if (background != theme.background && col * cell.width < size.width) {
          canvas.drawRect(
            Offset(col * cell.width, y) &
                Size(cell.width * (value.wide ? 2 : 1), cell.height),
            paint..color = background,
          );
        }
        if (col > last) continue;
        if (!hasRtl && value.text.isEmpty) {
          flush();
          continue;
        }
        final nextStyle = style.copyWith(
          color: foreground,
          fontWeight: value.bold ? FontWeight.bold : FontWeight.normal,
          fontStyle: value.italic ? FontStyle.italic : FontStyle.normal,
          decoration: value.underline
              ? TextDecoration.underline
              : TextDecoration.none,
        );
        // Keep wide and complex cells anchored on rows without bidi text.
        final isolated =
            !hasRtl &&
            (value.wide ||
                value.text.length != 1 ||
                value.text.codeUnitAt(0) > 0x7e);
        if (isolated || nextStyle != runStyle) flush();
        if (run.isEmpty) {
          runStart = col;
          runStyle = nextStyle;
        }
        run.write(value.text.isEmpty ? ' ' : value.text);
        if (isolated) flush();
      }
      flush();
      if (hasRtl && spans.isNotEmpty) {
        // Give the layout engine the whole logical row for contextual shaping
        // and bidi ordering. Keep the base direction for terminal prompts LTR.
        text.text = TextSpan(children: spans);
        text.layout();
        text.paint(canvas, Offset(0, y));
      }
    }
    if (cursor case final cursor? when !cursor.hidden) {
      canvas.drawRect(
        Rect.fromLTWH(
          cursor.col * cell.width,
          cursor.row * cell.height - verticalOffset,
          cell.width,
          cell.height,
        ),
        paint..color = theme.cursor.withValues(alpha: .45),
      );
    }
    text.dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScreenPainter oldDelegate) => true;
}

class _SelectionPainter extends CustomPainter {
  _SelectionPainter(
    Listenable? repaint,
    this.range,
    this.color,
    this.cell,
    this.verticalOffset,
  ) : super(repaint: repaint);

  final ((int, int)?, (int, int)?) Function() range;
  final Color color;
  final Size cell;
  final double verticalOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final (anchor, end) = range();
    if (anchor == null || end == null) return;
    final forward =
        anchor.$1 < end.$1 || (anchor.$1 == end.$1 && anchor.$2 <= end.$2);
    final (first, last) = forward ? (anchor, end) : (end, anchor);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()..color = color.withValues(alpha: .35);
    for (var row = first.$1; row <= last.$1; row++) {
      final left = row == first.$1 ? first.$2 * cell.width : 0.0;
      final right = row == last.$1 ? (last.$2 + 1) * cell.width : size.width;
      canvas.drawRect(
        Rect.fromLTRB(
          left,
          row * cell.height - verticalOffset,
          right,
          (row + 1) * cell.height - verticalOffset,
        ),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SelectionPainter oldDelegate) => true;
}

Color _color(rpc.Color color, Color fallback, TerminalTheme theme) {
  if (color.hasRgb()) return Color(0xff000000 | color.rgb);
  if (!color.hasIndexed()) return fallback;
  final index = color.indexed;
  if (index < 16) {
    return [
      theme.black,
      theme.red,
      theme.green,
      theme.yellow,
      theme.blue,
      theme.magenta,
      theme.cyan,
      theme.white,
      theme.brightBlack,
      theme.brightRed,
      theme.brightGreen,
      theme.brightYellow,
      theme.brightBlue,
      theme.brightMagenta,
      theme.brightCyan,
      theme.brightWhite,
    ][index];
  }
  if (index < 232) {
    const levels = [0, 95, 135, 175, 215, 255];
    final value = index - 16;
    return Color.fromARGB(
      255,
      levels[value ~/ 36],
      levels[value ~/ 6 % 6],
      levels[value % 6],
    );
  }
  final gray = math.min(255, 8 + (index - 232) * 10);
  return Color.fromARGB(255, gray, gray, gray);
}
