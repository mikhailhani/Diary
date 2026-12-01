import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'theme.dart';

/// يمنع التمرير من خطف اللمسة التي تبدأ فوق هذا العنصر.
Widget claimTouches({required Widget child}) {
  return RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: <Type, GestureRecognizerFactory>{
      EagerGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
            EagerGestureRecognizer.new,
            (recognizer) {},
          ),
    },
    child: child,
  );
}

/// خلفية الورقة: أخضر داكن مع أوراق شجر صغيرة بأسلوب Pixel.
class PaperPainter extends CustomPainter {
  const PaperPainter();

  static const _leaf = <(int, int)>[
    (2, 0),
    (1, 1),
    (2, 1),
    (0, 2),
    (1, 2),
    (2, 2),
    (0, 3),
    (1, 3),
    (-1, 4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    final dot = Paint()..color = accent.withValues(alpha: 0.10);
    for (var y = 20.0; y < size.height; y += 24) {
      for (var x = 12.0; x < size.width; x += 24) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), dot);
      }
    }
    final leaf = Paint()..color = moss.withValues(alpha: 0.28);
    var row = 0;
    for (var y = 70.0; y < size.height - 20; y += 130) {
      final x = row.isEven ? size.width - 34 : 18.0;
      for (final (dx, dy) in _leaf) {
        canvas.drawRect(Rect.fromLTWH(x + dx * 4, y + dy * 4, 4, 4), leaf);
      }
      row++;
    }
    // هامش الدفتر على الجانبين.
    final margin = Paint()..color = moss.withValues(alpha: 0.45);
    for (var y = 12.0; y < size.height - 30; y += 14) {
      canvas.drawRect(Rect.fromLTWH(6, y, 3, 7), margin);
      canvas.drawRect(Rect.fromLTWH(size.width - 9, y, 3, 7), margin);
    }
    // عشب أسفل الصفحة.
    final grass = Paint()..color = moss.withValues(alpha: 0.8);
    var blade = 0;
    for (var x = 0.0; x < size.width; x += 6) {
      final tall = 6.0 + (blade * 7 % 5) * 4;
      canvas.drawRect(Rect.fromLTWH(x, size.height - tall, 4, tall), grass);
      blade++;
    }
  }

  @override
  bool shouldRepaint(PaperPainter oldDelegate) => false;
}

/// طبقة الرسم المستقلة. الممحاة تمسح هذه الطبقة فقط.
class InkPainter extends CustomPainter {
  InkPainter({
    required this.strokes,
    required this.activeStroke,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final List<Stroke> strokes;
  final Stroke? Function() activeStroke;

  @override
  void paint(Canvas canvas, Size size) {
    final active = activeStroke();
    final all = [...strokes, ?active];
    if (all.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final stroke in all) {
      _draw(canvas, stroke);
    }
    canvas.restore();
    canvas.restore();
  }

  void _draw(Canvas canvas, Stroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = Paint()
      ..strokeWidth = stroke.size
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..color = Color(stroke.color);
    if (stroke.tool == DrawTool.marker) {
      paint.color = Color(stroke.color).withValues(alpha: 0.35);
    }
    if (stroke.tool == DrawTool.eraser) {
      paint.blendMode = BlendMode.clear;
    }
    if (stroke.points.length == 1) {
      paint.style = PaintingStyle.fill;
      canvas.drawCircle(stroke.points.first, stroke.size / 2, paint);
    } else {
      canvas.drawPath(stroke.path, paint);
    }
  }

  @override
  bool shouldRepaint(InkPainter oldDelegate) => true;
}

/// يعرض الجزء المقصوص من الصورة دون تعديل الملف الأصلي.
class CroppedImage extends StatelessWidget {
  const CroppedImage({super.key, required this.path, required this.image});

  final String path;
  final DiaryImage image;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fullWidth = box.maxWidth / (image.cropRight - image.cropLeft);
        final fullHeight = box.maxHeight / (image.cropBottom - image.cropTop);
        return ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: -image.cropLeft * fullWidth,
                top: -image.cropTop * fullHeight,
                width: fullWidth,
                height: fullHeight,
                child: Image.file(
                  File(path),
                  fit: BoxFit.fill,
                  // نحدّ دقة العرض لتوفير الذاكرة.
                  cacheWidth: 1200,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stack) => const ColoredBox(
                    color: surface,
                    child: Center(child: Icon(Icons.broken_image_outlined)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
