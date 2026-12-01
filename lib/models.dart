import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset, Path, Rect;

/// عرض الصفحة المنطقي ثابت، وتُكبَّر الصفحة لتناسب الشاشة،
/// فتبقى الصور والرسومات في أماكنها.
const double pageWidth = 360;
const double minimumPageHeight = 640;

const moods = <String>[
  '😊 سعيد',
  '😔 حزين',
  '😌 هادئ',
  '😰 قلق',
  '😡 غاضب',
  '🤔 متأمل',
  '❤️ ممتن',
];

final _random = math.Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 30)}';

double _num(Object? value, [double fallback = 0]) =>
    value is num ? value.toDouble() : fallback;

/// صورة داخل الصفحة. (x, y) هو مركزها. القص نسب من 0 إلى 1.
class DiaryImage {
  DiaryImage({
    required this.id,
    required this.file,
    required this.aspect,
    this.x = pageWidth / 2,
    this.y = 200,
    this.width = 220,
    this.angle = 0,
    this.front = true,
    this.cropLeft = 0,
    this.cropTop = 0,
    this.cropRight = 1,
    this.cropBottom = 1,
  });

  final String id;
  String file;

  /// عرض الصورة الأصلية مقسومًا على ارتفاعها.
  double aspect;
  double x;
  double y;
  double width;
  double angle;
  bool front;
  double cropLeft;
  double cropTop;
  double cropRight;
  double cropBottom;

  double get height =>
      width * (cropBottom - cropTop) / ((cropRight - cropLeft) * aspect);

  /// أبعاد المستطيل المحيط بالصورة بعد التدوير.
  double get boundsWidth =>
      math.cos(angle).abs() * width + math.sin(angle).abs() * height;
  double get boundsHeight =>
      math.sin(angle).abs() * width + math.cos(angle).abs() * height;

  Rect get crop => Rect.fromLTRB(cropLeft, cropTop, cropRight, cropBottom);

  DiaryImage copy() => DiaryImage(
    id: id,
    file: file,
    aspect: aspect,
    x: x,
    y: y,
    width: width,
    angle: angle,
    front: front,
    cropLeft: cropLeft,
    cropTop: cropTop,
    cropRight: cropRight,
    cropBottom: cropBottom,
  );

  Map<String, Object?> toRow(String entryId, int position) => {
    'id': id,
    'entry_id': entryId,
    'position': position,
    'file': file,
    'aspect': aspect,
    'x': x,
    'y': y,
    'width': width,
    'angle': angle,
    'front': front ? 1 : 0,
    'crop_l': cropLeft,
    'crop_t': cropTop,
    'crop_r': cropRight,
    'crop_b': cropBottom,
  };

  factory DiaryImage.fromRow(Map<String, Object?> row) => DiaryImage(
    id: row['id'] as String,
    file: row['file'] as String,
    aspect: _num(row['aspect'], 1),
    x: _num(row['x']),
    y: _num(row['y']),
    width: _num(row['width'], 220),
    angle: _num(row['angle']),
    front: row['front'] != 0,
    cropLeft: _num(row['crop_l']),
    cropTop: _num(row['crop_t']),
    cropRight: _num(row['crop_r'], 1),
    cropBottom: _num(row['crop_b'], 1),
  );
}

enum DrawTool { hand, pen, marker, eraser, line, arrow, rectangle, ellipse }

extension DrawToolKind on DrawTool {
  bool get isShape =>
      this == DrawTool.line ||
      this == DrawTool.arrow ||
      this == DrawTool.rectangle ||
      this == DrawTool.ellipse;
}

/// خط مرسوم، محفوظ كنقاط حتى يبقى قابلًا للتعديل.
class Stroke {
  Stroke({
    required this.tool,
    required this.color,
    required this.size,
    required this.points,
  });

  final DrawTool tool;
  final int color;
  final double size;
  final List<Offset> points;

  late final Path path = _buildPath();

  double get bottom => points.fold(0.0, (m, p) => math.max(m, p.dy)) + size;

  Path _buildPath() {
    final result = Path();
    if (points.isEmpty) return result;
    final a = points.first;
    final b = points.last;
    switch (tool) {
      case DrawTool.line:
        result
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
      case DrawTool.arrow:
        final direction = math.atan2(b.dy - a.dy, b.dx - a.dx);
        final length = math.max(12.0, size * 3);
        Offset head(double turn) =>
            b -
            Offset(math.cos(direction + turn), math.sin(direction + turn)) *
                length;
        final left = head(-math.pi / 6);
        final right = head(math.pi / 6);
        result
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..moveTo(left.dx, left.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(right.dx, right.dy);
      case DrawTool.rectangle:
        result.addRect(Rect.fromPoints(a, b));
      case DrawTool.ellipse:
        result.addOval(Rect.fromPoints(a, b));
      case DrawTool.hand:
      case DrawTool.pen:
      case DrawTool.marker:
      case DrawTool.eraser:
        result.moveTo(a.dx, a.dy);
        for (var i = 1; i < points.length; i++) {
          final previous = points[i - 1];
          final middle = (previous + points[i]) / 2;
          result.quadraticBezierTo(
            previous.dx,
            previous.dy,
            middle.dx,
            middle.dy,
          );
        }
        result.lineTo(b.dx, b.dy);
    }
    return result;
  }

  static double _round(double v) => (v * 10).roundToDouble() / 10;

  Map<String, Object?> toRow(String entryId, int position) => {
    'entry_id': entryId,
    'position': position,
    'tool': tool.name,
    'color': color,
    'size': size,
    'points': jsonEncode([
      for (final p in points) ...[_round(p.dx), _round(p.dy)],
    ]),
  };

  factory Stroke.fromRow(Map<String, Object?> row) {
    final flat = jsonDecode(row['points'] as String) as List<dynamic>;
    return Stroke(
      tool: DrawTool.values.firstWhere(
        (t) => t.name == row['tool'],
        orElse: () => DrawTool.pen,
      ),
      color: row['color'] as int,
      size: _num(row['size'], 3),
      points: [
        for (var i = 0; i + 1 < flat.length; i += 2)
          Offset(_num(flat[i]), _num(flat[i + 1])),
      ],
    );
  }
}

class DiaryEntry {
  DiaryEntry({
    required this.id,
    this.title = '',
    this.content = '',
    this.mood,
    required this.createdAt,
    DateTime? updatedAt,
    this.fontSize = 16,
    this.bold = false,
    this.align = 0,
    this.textColor,
    this.pageHeight = 0,
    this.spans,
    List<DiaryImage>? images,
    List<Stroke>? strokes,
  }) : updatedAt = updatedAt ?? createdAt,
       images = images ?? [],
       strokes = strokes ?? [];

  factory DiaryEntry.create() =>
      DiaryEntry(id: newId(), createdAt: DateTime.now());

  final String id;
  String title;
  String content;
  String? mood;
  final DateTime createdAt;
  DateTime updatedAt;
  double fontSize;
  bool bold;

  /// 0 بداية السطر، 1 الوسط، 2 النهاية.
  int align;

  /// null يعني اللون الافتراضي.
  int? textColor;

  /// أقل ارتفاع للصفحة، يزيد عند طلب مساحة إضافية.
  double pageHeight;

  /// تنسيق أجزاء النص، بصيغة JSON.
  String? spans;
  List<DiaryImage> images;

  /// تُستبدل القائمة كاملة عند كل تغيير، ولا تُعدَّل في مكانها.
  List<Stroke> strokes;

  bool get isEmpty =>
      title.trim().isEmpty &&
      content.trim().isEmpty &&
      mood == null &&
      images.isEmpty &&
      strokes.isEmpty;

  DiaryEntry copy() => DiaryEntry(
    id: id,
    title: title,
    content: content,
    mood: mood,
    createdAt: createdAt,
    updatedAt: updatedAt,
    fontSize: fontSize,
    bold: bold,
    align: align,
    textColor: textColor,
    pageHeight: pageHeight,
    spans: spans,
    images: [for (final image in images) image.copy()],
    strokes: List.of(strokes),
  );

  Map<String, Object?> toRow() => {
    'id': id,
    'title': title,
    'content': content,
    'mood': mood,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'font_size': fontSize,
    'bold': bold ? 1 : 0,
    'align': align,
    'text_color': textColor,
    'page_height': pageHeight,
    'spans': spans,
  };

  factory DiaryEntry.fromRow(
    Map<String, Object?> row, {
    List<DiaryImage>? images,
    List<Stroke>? strokes,
  }) => DiaryEntry(
    id: row['id'] as String,
    title: row['title'] as String? ?? '',
    content: row['content'] as String? ?? '',
    mood: row['mood'] as String?,
    createdAt: DateTime.parse(row['created_at'] as String),
    updatedAt: DateTime.parse(row['updated_at'] as String),
    fontSize: _num(row['font_size'], 16),
    bold: row['bold'] == 1,
    align: row['align'] as int? ?? 0,
    textColor: row['text_color'] as int?,
    pageHeight: _num(row['page_height']),
    spans: row['spans'] as String?,
    images: images,
    strokes: strokes,
  );
}

class LegacyEntries {
  LegacyEntries(this.entries, this.skipped);

  final List<DiaryEntry> entries;
  final int skipped;
}

/// يقرأ مذكرات النسخة القديمة المحفوظة في SharedPreferences.
LegacyEntries parseLegacyEntries(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) throw const FormatException('Not a list');
  final entries = <DiaryEntry>[];
  var skipped = 0;
  for (final item in decoded) {
    try {
      final map = item as Map<String, dynamic>;
      entries.add(
        DiaryEntry(
          id: map['id'] as String,
          title: map['title'] as String? ?? '',
          content: map['content'] as String? ?? '',
          mood: map['mood'] as String?,
          createdAt: DateTime.parse(map['date'] as String),
        ),
      );
    } catch (_) {
      skipped++;
    }
  }
  return LegacyEntries(entries, skipped);
}

/// يوحّد أشكال الحروف العربية ليصبح البحث أسهل.
String searchNormalize(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[ً-ٰٟـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .trim();

String formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

/// بتنسيق 12 ساعة. العلامتان الخفيتان تحفظان ترتيبه داخل النص العربي.
String formatTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '\u2066$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}\u2069';
}
