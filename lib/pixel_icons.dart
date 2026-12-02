import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// أيقونة بيكسل على شبكة 12×12.
/// '#' مربع كامل، 'o' مربع خفيف (40%)، '.' فراغ.
class PixelGlyph {
  PixelGlyph(List<String> rows)
    : rows = [
        for (var y = 0; y < grid; y++) _fit(y < rows.length ? rows[y] : ''),
      ];

  static const grid = 12;

  final List<String> rows;

  static String _fit(String s) =>
      s.length >= grid ? s.substring(0, grid) : s.padRight(grid, '.');

  PixelGlyph get mirrored =>
      PixelGlyph([for (final r in rows) r.split('').reversed.join()]);

  /// مقاطع أفقية: (x, y, العرض, خفيف؟). تُحسب مرة واحدة.
  late final List<(int, int, int, bool)> runs = _runs();

  List<(int, int, int, bool)> _runs() {
    final out = <(int, int, int, bool)>[];
    for (var y = 0; y < grid; y++) {
      var x = 0;
      while (x < grid) {
        final c = rows[y][x];
        if (c == '.') {
          x++;
          continue;
        }
        var end = x + 1;
        while (end < grid && rows[y][end] == c) {
          end++;
        }
        out.add((x, y, end - x, c == 'o'));
        x = end;
      }
    }
    return out;
  }
}

/// يرسم الأيقونة بلون النص الحالي، ويتبع حجم وألوان IconTheme.
class PixelIcon extends StatelessWidget {
  const PixelIcon(this.glyph, {super.key, this.size, this.color});

  final PixelGlyph glyph;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    return RepaintBoundary(
      child: SizedBox(
        width: side,
        height: side,
        child: CustomPaint(
          painter: _GlyphPainter(glyph, color ?? theme.color ?? ink),
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final PixelGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / PixelGlyph.grid;
    final solid = Paint()
      ..color = color
      ..isAntiAlias = false;
    final soft = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..isAntiAlias = false;
    for (final (x, y, w, isSoft) in glyph.runs) {
      canvas.drawRect(
        Rect.fromLTWH(x * cell, y * cell, w * cell, cell),
        isSoft ? soft : solid,
      );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// عائلة الأيقونات الموحدة.
class PixelIcons {
  PixelIcons._();

  static final undo = PixelGlyph([
    '',
    '...#........',
    '..##........',
    '.#########..',
    '..##.....##.',
    '...#......##',
    '..........##',
    '..........##',
    '.........##.',
    '..#######...',
  ]);
  static final redo = undo.mirrored;

  static final bold = PixelGlyph([
    '',
    '..#####.....',
    '..##..##....',
    '..##..##....',
    '..#####.....',
    '..##..###...',
    '..##...##...',
    '..##...##...',
    '..##..###...',
    '..######....',
  ]);

  static final italic = PixelGlyph([
    '',
    '....#######.',
    '.......##...',
    '......##....',
    '......##....',
    '.....##.....',
    '.....##.....',
    '....##......',
    '....##......',
    '.#######....',
  ]);

  static final underline = PixelGlyph([
    '',
    '..##....##..',
    '..##....##..',
    '..##....##..',
    '..##....##..',
    '..##....##..',
    '..###..###..',
    '...######...',
    '',
    '.##########.',
  ]);

  static final color = PixelGlyph([
    '',
    '.....##.....',
    '....####....',
    '...######...',
    '..########..',
    '.###oo#####.',
    '.###oo#####.',
    '.##########.',
    '..########..',
    '...######...',
  ]);

  static final pen = PixelGlyph([
    '........##..',
    '.......####.',
    '......####..',
    '.....####...',
    '....####....',
    '...####.....',
    '..####......',
    '..##........',
    '.###........',
    '.##.........',
  ]);

  static final highlight = PixelGlyph([
    '........##..',
    '.......####.',
    '......####..',
    '.....####...',
    '....####....',
    '...####.....',
    '..###.......',
    '..#.........',
    '',
    '.oooooooooo.',
    '.oooooooooo.',
  ]);

  static final draw = PixelGlyph([
    '.........###',
    '........####',
    '.......####.',
    '......####..',
    '.....####...',
    '..oo####....',
    '.oooo##.....',
    '.ooooo......',
    '.oooo.......',
    '..oo........',
  ]);

  static final eraser = PixelGlyph([
    '',
    '',
    '......####..',
    '.....#oo##..',
    '....#oo#o#..',
    '...#oo#oo#..',
    '..#oo#oo#...',
    '..#o#oo#....',
    '...##o#.....',
    '....##......',
    '.#########..',
  ]);

  static final image = PixelGlyph([
    '',
    '.##########.',
    '.#........#.',
    '.#.oo.....#.',
    '.#.oo..#..#.',
    '.#....###.#.',
    '.#..#####.#.',
    '.##########.',
  ]);

  static final delete = PixelGlyph([
    '',
    '....####....',
    '.##########.',
    '..#......#..',
    '..#.#..#.#..',
    '..#.#..#.#..',
    '..#.#..#.#..',
    '..#.#..#.#..',
    '..#......#..',
    '..########..',
  ]);

  static final add = PixelGlyph([
    '',
    '',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '..########..',
    '..########..',
    '.....##.....',
    '.....##.....',
    '.....##.....',
  ]);

  static final settings = PixelGlyph([
    '',
    '.....##.....',
    '.##.####.##.',
    '.##########.',
    '..###..###..',
    '.####..####.',
    '.####..####.',
    '..###..###..',
    '.##########.',
    '.##.####.##.',
    '.....##.....',
  ]);

  static final library = PixelGlyph([
    '',
    '',
    '......##....',
    '..oo..oo.oo.',
    '..##..##.##.',
    '..##..##.##.',
    '..##..##.##.',
    '..##..##.##.',
    '..##..##.##.',
    '.##########.',
  ]);

  static final back = PixelGlyph([
    '',
    '',
    '....#.......',
    '...##.......',
    '..##........',
    '.###########',
    '.###########',
    '..##........',
    '...##.......',
    '....#.......',
  ]);
  static final forward = back.mirrored;

  static final check = PixelGlyph([
    '',
    '',
    '',
    '',
    '.........##.',
    '........##..',
    '.##....##...',
    '..##..##....',
    '...####.....',
    '....##......',
  ]);

  static final close = PixelGlyph([
    '',
    '',
    '.##......##.',
    '..##....##..',
    '...##..##...',
    '....####....',
    '....####....',
    '...##..##...',
    '..##....##..',
    '.##......##.',
  ]);

  static final crop = PixelGlyph([
    '',
    '..#.........',
    '..#.#######.',
    '..#.......#.',
    '..#.......#.',
    '..#.......#.',
    '..#.......#.',
    '..#.......#.',
    '..#.......#.',
    '..##########',
  ]);

  static final layers = PixelGlyph([
    '',
    '.....##.....',
    '...#oooo#...',
    '.##oooooo##.',
    '...#oooo#...',
    '.....##.....',
    '',
    '.##......##.',
    '..###..###..',
    '....####....',
  ]);

  static final swap = PixelGlyph([
    '',
    '.......#....',
    '.......##...',
    '.#########..',
    '.......##...',
    '.......#....',
    '',
    '....#.......',
    '...##.......',
    '..#########.',
    '...##.......',
    '....#.......',
  ]);

  // أدوات الكتابة والرسم
  static final text = PixelGlyph([
    '',
    '',
    '.##########.',
    '.##########.',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '....####....',
  ]);

  static final move = PixelGlyph([
    '.....##.....',
    '....####....',
    '.....##.....',
    '.#...##...#.',
    '##...##...##',
    '############',
    '############',
    '##...##...##',
    '.#...##...#.',
    '.....##.....',
    '....####....',
    '.....##.....',
  ]);

  static final line = PixelGlyph([
    '',
    '',
    '',
    '',
    '',
    '.##########.',
    '.##########.',
  ]);

  static final arrow = back.mirrored;

  static final rect = PixelGlyph([
    '',
    '',
    '.##########.',
    '.#........#.',
    '.#........#.',
    '.#........#.',
    '.#........#.',
    '.#........#.',
    '.#........#.',
    '.##########.',
  ]);

  static final ellipse = PixelGlyph([
    '',
    '',
    '...######...',
    '..##....##..',
    '.##......##.',
    '.#........#.',
    '.#........#.',
    '.##......##.',
    '..##....##..',
    '...######...',
  ]);

  static final hand = PixelGlyph([
    '',
    '....#.#.#...',
    '....#.#.#.#.',
    '.#..#.#.#.#.',
    '.##.#######.',
    '..#########.',
    '..#########.',
    '...#######..',
    '....#####...',
  ]);

  static final extend = PixelGlyph([
    '',
    '.....##.....',
    '....####....',
    '...##..##...',
    '..##....##..',
    '',
    '',
    '..##....##..',
    '...##..##...',
    '....####....',
    '.....##.....',
  ]);

  /// يحوّل أيقونة Material المعروفة إلى مقابلها. null إن لم يوجد مقابل.
  static PixelGlyph? fromMaterial(IconData icon) => _byCodePoint[icon.codePoint];

  static final _byCodePoint = <int, PixelGlyph>{
    Icons.undo.codePoint: undo,
    Icons.redo.codePoint: redo,
    Icons.format_bold.codePoint: bold,
    Icons.format_italic.codePoint: italic,
    Icons.format_underlined.codePoint: underline,
    Icons.format_color_text.codePoint: color,
    Icons.format_color_fill.codePoint: color,
    Icons.palette.codePoint: color,
    Icons.edit.codePoint: pen,
    Icons.border_color.codePoint: highlight,
    Icons.brush.codePoint: draw,
    Icons.auto_fix_normal.codePoint: eraser,
    Icons.image.codePoint: image,
    Icons.image_outlined.codePoint: image,
    Icons.add_photo_alternate.codePoint: image,
    Icons.add_photo_alternate_outlined.codePoint: image,
    Icons.delete.codePoint: delete,
    Icons.delete_outline.codePoint: delete,
    Icons.delete_sweep_outlined.codePoint: delete,
    Icons.add.codePoint: add,
    Icons.settings.codePoint: settings,
    Icons.library_books.codePoint: library,
    Icons.library_books_outlined.codePoint: library,
    Icons.menu_book.codePoint: library,
    Icons.arrow_back.codePoint: back,
    Icons.check.codePoint: check,
    Icons.close.codePoint: close,
    Icons.crop.codePoint: crop,
    Icons.layers.codePoint: layers,
    Icons.swap_horiz.codePoint: swap,
    Icons.swap_vert.codePoint: swap,
    Icons.text_fields.codePoint: text,
    Icons.open_with.codePoint: move,
    Icons.horizontal_rule.codePoint: line,
    Icons.north_east.codePoint: arrow,
    Icons.crop_square.codePoint: rect,
    Icons.circle_outlined.codePoint: ellipse,
    Icons.pan_tool_outlined.codePoint: hand,
    Icons.expand.codePoint: extend,
  };
}

/// أيقونة بيكسل بدل أيقونة Material، وتبقى أيقونة Material إن لم يوجد مقابل.
Widget pixelIconFor(IconData icon, {double? size, Color? color}) {
  final glyph = PixelIcons.fromMaterial(icon);
  return glyph == null
      ? Icon(icon, size: size, color: color)
      : PixelIcon(glyph, size: size, color: color);
}
