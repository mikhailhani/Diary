
import 'package:material_ui/material_ui.dart';

import 'daily.dart';
import 'theme.dart';

const pixelFont = 'PixelArabic';

/// نمط خط البيكسل الموحد في التطبيق.
TextStyle pixelText(double size, {Color color = ink}) => TextStyle(
  fontFamily: pixelFont,
  fontSize: size,
  height: 1.3,
  color: color,
  fontVariations: const [FontVariation('wght', 600)],
);

/// إطار بزوايا مدرّجة على طراز Pixel Art، يوحّد شكل التطبيق.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({
    super.side = const BorderSide(color: moss, width: 2),
    this.step = 4,
  });

  final double step;

  static final Paint _light = Paint()..color = const Color(0x22FFFFFF);
  static final Paint _shade = Paint()..color = const Color(0x55000000);

  Path _path(Rect r) {
    final s = step;
    return Path()
      ..moveTo(r.left + 2 * s, r.top)
      ..lineTo(r.right - 2 * s, r.top)
      ..lineTo(r.right - 2 * s, r.top + s)
      ..lineTo(r.right - s, r.top + s)
      ..lineTo(r.right - s, r.top + 2 * s)
      ..lineTo(r.right, r.top + 2 * s)
      ..lineTo(r.right, r.bottom - 2 * s)
      ..lineTo(r.right - s, r.bottom - 2 * s)
      ..lineTo(r.right - s, r.bottom - s)
      ..lineTo(r.right - 2 * s, r.bottom - s)
      ..lineTo(r.right - 2 * s, r.bottom)
      ..lineTo(r.left + 2 * s, r.bottom)
      ..lineTo(r.left + 2 * s, r.bottom - s)
      ..lineTo(r.left + s, r.bottom - s)
      ..lineTo(r.left + s, r.bottom - 2 * s)
      ..lineTo(r.left, r.bottom - 2 * s)
      ..lineTo(r.left, r.top + 2 * s)
      ..lineTo(r.left + s, r.top + 2 * s)
      ..lineTo(r.left + s, r.top + s)
      ..lineTo(r.left + 2 * s, r.top + s)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    // حافة مضيئة وظل سفلي يعطيان شكل المكعب.
    final box = rect.deflate(side.width);
    final s = 2 * step;
    if (box.width > 3 * s && box.height > 3 * s) {
      final light = _light;
      final shade = _shade;
      canvas
        ..drawRect(
          Rect.fromLTRB(box.left + s, box.top, box.right - s, box.top + 3),
          light,
        )
        ..drawRect(
          Rect.fromLTRB(box.left, box.top + s, box.left + 3, box.bottom - s),
          light,
        )
        ..drawRect(
          Rect.fromLTRB(
            box.left + s,
            box.bottom - 4,
            box.right - s,
            box.bottom,
          ),
          shade,
        )
        ..drawRect(
          Rect.fromLTRB(box.right - 3, box.top + s, box.right, box.bottom - s),
          shade,
        );
    }
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  PixelBorder copyWith({BorderSide? side}) =>
      PixelBorder(side: side ?? this.side, step: step);

  @override
  ShapeBorder scale(double t) =>
      PixelBorder(side: side.scale(t), step: step * t);

  @override
  bool operator ==(Object other) =>
      other is PixelBorder && other.side == side && other.step == step;

  @override
  int get hashCode => Object.hash(side, step);
}

ShapeDecoration pixelBox({
  Color color = surface,
  Color border = moss,
  double width = 2,
}) => ShapeDecoration(
  color: color,
  shape: PixelBorder(
    side: BorderSide(color: border, width: width),
  ),
);

/// خط فاصل من مربعات صغيرة.
class PixelDivider extends StatelessWidget {
  const PixelDivider({super.key, this.height = 24});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const RepaintBoundary(child: CustomPaint(painter: _DashPainter())),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = moss;
    for (var x = 0.0; x < size.width - 4; x += 10) {
      canvas.drawRect(Rect.fromLTWH(x, size.height / 2 - 2, 6, 4), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}

/// رسالة اليوم داخل بطاقة التحية.
class DailyMessageBox extends StatelessWidget {
  const DailyMessageBox({super.key, required this.date, this.mode = 0});

  final int mode;

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final message = messageOf(date, mode);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: pixelBox(
        color: bg.withValues(alpha: 0.78),
        border: firefly.withValues(alpha: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            showsQuestion(date, mode) ? 'سؤال اليوم' : 'فكرة اليوم',
            style: pixelText(18, color: firefly),
          ),
          Text(
            message.text,
            textAlign: TextAlign.center,
            style: pixelText(20).copyWith(height: 1.6),
          ),
          Text(
            message.source,
            textAlign: TextAlign.end,
            style: pixelText(15, color: muted),
          ),
        ],
      ),
    );
  }
}

