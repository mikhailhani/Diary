import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// أوقات اليوم التي يتغير معها المشهد.
enum SceneTime { morning, noon, sunset, night }

SceneTime periodFor(DateTime time) {
  final h = time.hour;
  if (h >= 5 && h < 11) return SceneTime.morning;
  if (h >= 11 && h < 16) return SceneTime.noon;
  if (h >= 16 && h < 19) return SceneTime.sunset;
  return SceneTime.night;
}

String greetingFor(SceneTime period) => switch (period) {
  SceneTime.morning => 'صباح الخير 🌿',
  SceneTime.noon => 'نهارك سعيد ☀️',
  SceneTime.sunset => 'مساء الخير 🌇',
  SceneTime.night => 'مساء الخير 🌙',
};

/// المشهد المختار في الإعدادات، أو حسب الساعة.
SceneTime sceneFor(DateTime time, int choice) =>
    choice == 0 ? periodFor(time) : SceneTime.values[choice - 1];

/// ارتفاع أرض المكعبات أسفل المشهد.
const groundHeight = 22.0;

/// مشهد غابة من المربعات، مرسوم بالكود دون صور، ويتغير حسب الوقت.
class ForestScene extends StatelessWidget {
  const ForestScene({super.key, this.period});

  final SceneTime? period;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _ForestPainter(period ?? periodFor(DateTime.now())),
      ),
    );
  }
}

/// شريط من مكعبات العشب والتراب.
class BlockStrip extends StatelessWidget {
  const BlockStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: groundHeight,
      width: double.infinity,
      child: RepaintBoundary(child: CustomPaint(painter: _StripPainter())),
    );
  }
}

void paintBlocks(Canvas canvas, Size size, double top, {bool dark = false}) {
  final random = math.Random(5);
  final paint = Paint()..isAntiAlias = false;
  void block(double x, double y, double w, double h, Color color) {
    paint.color = dark ? Color.lerp(color, Colors.black, 0.35)! : color;
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
  }

  for (var x = 0.0; x < size.width; x += groundHeight) {
    block(x, top, groundHeight, groundHeight, const Color(0xFF6B4A32));
    block(x, top, groundHeight, 6, const Color(0xFF5E9B3C));
    for (var i = 0; i < 3; i++) {
      block(
        x + 2 + random.nextInt(5) * 4,
        top + 8 + random.nextInt(3) * 4,
        4,
        4,
        i.isEven ? const Color(0xFF513723) : const Color(0xFF85603F),
      );
    }
    block(x + random.nextInt(5) * 4, top + 6, 4, 3, const Color(0xFF5E9B3C));
    block(x + groundHeight - 2, top, 2, groundHeight, const Color(0x55000000));
  }
}

class _StripPainter extends CustomPainter {
  const _StripPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    paintBlocks(canvas, size, 0, dark: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StripPainter oldDelegate) => false;
}

class _ForestPainter extends CustomPainter {
  const _ForestPainter(this.period);

  final SceneTime period;

  static const _pixel = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    // بذرة ثابتة حتى يظهر المشهد نفسه كل مرة.
    final random = math.Random(11);
    final area = Offset.zero & size;
    final night = period == SceneTime.night;
    final (sky, trees) = switch (period) {
      SceneTime.morning => (
        const [Color(0xFF7FB8DE), Color(0xFFF7D9A8)],
        const [Color(0xFF6FA06A), Color(0xFF47794D), Color(0xFF2C5A3A)],
      ),
      SceneTime.noon => (
        const [Color(0xFF3E97D6), Color(0xFFC4E8F7)],
        const [Color(0xFF5FA45F), Color(0xFF3D8048), Color(0xFF265E36)],
      ),
      SceneTime.sunset => (
        const [Color(0xFF45386A), Color(0xFFF2985A)],
        const [Color(0xFF6A4C4E), Color(0xFF42403A), Color(0xFF223026)],
      ),
      SceneTime.night => (
        const [Color(0xFF081626), Color(0xFF23503F)],
        const [Color(0xFF214A39), Color(0xFF17352A), Color(0xFF0E2018)],
      ),
    };
    canvas.save();
    canvas.clipRect(area);
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
        ).createShader(area),
    );

    final paint = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }

    if (night) {
      for (var i = 0; i < 34; i++) {
        block(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height * 0.45,
          2,
          2,
          const Color(0x99EEF3E2),
        );
      }
    }

    // الشمس أو القمر، ومكانه يدل على الوقت.
    final height = switch (period) {
      SceneTime.morning => 0.34,
      SceneTime.noon => 0.18,
      SceneTime.sunset => 0.44,
      SceneTime.night => 0.22,
    };
    final sunX = period == SceneTime.noon ? size.width * 0.28 : 40.0;
    final sunY = math.max(26.0, size.height * height);
    final sun = switch (period) {
      SceneTime.morning => const Color(0xFFFFE9A3),
      SceneTime.noon => const Color(0xFFFFF27A),
      SceneTime.sunset => const Color(0xFFFF8A4C),
      SceneTime.night => const Color(0xFFF4EDC2),
    };
    canvas.drawCircle(
      Offset(sunX + 2, sunY + 2),
      34,
      Paint()..color = sun.withValues(alpha: 0.18),
    );
    for (var dy = -5; dy <= 5; dy++) {
      for (var dx = -5; dx <= 5; dx++) {
        if (dx * dx + dy * dy > 27) continue;
        final crater =
            night && ((dx == -2 && dy == -1) || (dx == 2 && dy == 2));
        block(
          sunX + dx * _pixel,
          sunY + dy * _pixel,
          _pixel,
          _pixel,
          crater ? const Color(0xFFD9CF9A) : sun,
        );
      }
    }

    final ground = size.height - groundHeight;
    // صفّان من أشجار الصنوبر.
    void pines(Color color, double base, double gap) {
      for (var x = -10.0; x < size.width + 20; x += gap) {
        final center = x + random.nextDouble() * gap * 0.6;
        final most = math.max(6, (size.height * 0.30 / _pixel).floor());
        final rows = 5 + random.nextInt(most - 4);
        for (var r = 0; r < rows; r++) {
          final half = 1 + (r * 0.4).floor() + r % 4;
          block(
            center - half * _pixel,
            base - (rows - r) * _pixel,
            half * _pixel * 2,
            _pixel + 0.4,
            color,
          );
        }
      }
      block(0, base, size.width, size.height - base, color);
    }

    pines(trees[0], size.height * 0.66, 30);
    pines(trees[1], size.height * 0.77, 46);

    // أشجار مكعبة قريبة.
    for (final fx in const [0.46, 0.84]) {
      final x = size.width * fx;
      final s = math.min(40.0, size.height * 0.2);
      block(x + s * 0.38, ground - s, s * 0.24, s, const Color(0xFF4A3424));
      block(x, ground - s * 1.7, s, s * 0.8, trees[2]);
      block(x + s * 0.2, ground - s * 2.05, s * 0.6, s * 0.35, trees[2]);
      for (var i = 0; i < 6; i++) {
        block(
          x + random.nextInt(8) * s / 8,
          ground - s * 1.7 + random.nextInt(5) * s / 8,
          s / 8,
          s / 8,
          trees[0],
        );
      }
    }

    paintBlocks(canvas, size, ground, dark: night);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ForestPainter oldDelegate) =>
      oldDelegate.period != period;
}
