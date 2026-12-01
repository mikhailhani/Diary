import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'forest.dart';
import 'theme.dart';

void _box(Canvas canvas, double x, double y, double w, double h, Color color) {
  canvas.drawRect(
    Rect.fromLTWH(x, y, w, h),
    Paint()
      ..isAntiAlias = false
      ..color = color,
  );
}

/// موجة بين -1 و 1 تتكرر [laps] مرة في الدورة.
double _wave(double t, int laps, [double shift = 0]) =>
    math.sin((t * laps + shift) * 2 * math.pi);

void _bird(Canvas canvas, double x, double y, bool up, Color color) {
  final shape = up
      ? const [(0, 0), (1, 1), (2, 2), (3, 2), (4, 1), (5, 0)]
      : const [(0, 3), (1, 2), (2, 2), (3, 2), (4, 2), (5, 3)];
  for (final (dx, dy) in shape) {
    _box(canvas, x + dx * 3, y + dy * 3, 3, 3, color);
  }
}

void _cloud(Canvas canvas, double x, double y, Color color) {
  _box(canvas, x + 12, y - 8, 28, 8, color);
  _box(canvas, x, y, 60, 8, color);
  _box(canvas, x + 8, y + 8, 40, 4, color);
}

void _clouds(Canvas canvas, Size size, double t, Color color) {
  for (final (start, high) in const [(0.15, 0.30), (0.65, 0.48)]) {
    final x = ((start + t) % 1) * (size.width + 80) - 70;
    _cloud(canvas, x, size.height * high, color);
  }
}

void _butterfly(Canvas canvas, double x, double y, bool open, Color color) {
  final wing = open ? 5.0 : 2.0;
  _box(canvas, x - wing, y - 3, wing, 4, color);
  _box(canvas, x + 2, y - 3, wing, 4, color);
  _box(canvas, x - wing + 1, y + 1, wing - 1, 3, color);
  _box(canvas, x + 2, y + 1, wing - 1, 3, color);
  _box(canvas, x, y - 3, 2, 8, const Color(0xFF241A16));
}

void _flowers(Canvas canvas, Size size, double t) {
  final ground = size.height - groundHeight;
  const colors = [Color(0xFFFF7FA8), Color(0xFFFFF3F0), Color(0xFFFFD94A)];
  for (var i = 0; i < 7; i++) {
    final x = 100 + i * (size.width - 120) / 7;
    final sway = (_wave(t, 4, i * 0.17) * 1.6).roundToDouble();
    final h = 10.0 + (i % 3) * 4;
    _box(canvas, x, ground - h, 2, h, const Color(0xFF2F6B2F));
    final c = colors[i % colors.length];
    _box(canvas, x - 3 + sway, ground - h - 3, 8, 4, c);
    _box(canvas, x - 1 + sway, ground - h - 5, 4, 8, c);
    _box(canvas, x - 1 + sway, ground - h - 3, 4, 4, const Color(0xFFB5651D));
  }
}

/// أشعة تدور حول الشمس.
void _rays(Canvas canvas, Offset sun, double t, Color color) {
  for (var i = 0; i < 8; i++) {
    final angle = (i / 8 + t) * 2 * math.pi;
    final far = 33 + _wave(t, 6, i * 0.5) * 4;
    _box(
      canvas,
      sun.dx + math.cos(angle) * far - 2,
      sun.dy + math.sin(angle) * far - 2,
      5,
      5,
      color,
    );
  }
}

/// بيئة كل وقت: ما يتحرك فوق المشهد الثابت.
void paintAmbient(Canvas canvas, Size size, double t, SceneTime scene) {
  final w = size.width;
  final h = size.height;
  final ground = h - groundHeight;
  final flap = (t * 48).floor().isEven;
  switch (scene) {
    case SceneTime.morning:
      _rays(
        canvas,
        Offset(40, math.max(26, h * 0.34)),
        t / 2,
        const Color(0x99FFF2B0),
      );
      _clouds(canvas, size, t, const Color(0xDDFFFFFF));
      for (var i = 0; i < 3; i++) {
        final x = ((i * 0.13 + t) % 1) * (w + 60) - 30;
        final y = h * (0.14 + i * 0.07) + _wave(t, 5, i * 0.3) * 4;
        _bird(canvas, x, y, (t * 48 + i).floor().isEven, const Color(0xFF2B3D4A));
      }
      _flowers(canvas, size, t);
      for (var i = 0; i < 3; i++) {
        _butterfly(
          canvas,
          w * (0.42 + i * 0.2) + _wave(t, 2, i * 0.33) * 24,
          ground - 34 + _wave(t, 5, i * 0.21) * 10,
          (t * 60 + i).floor().isEven,
          i.isEven ? const Color(0xFFF59E42) : const Color(0xFF8E7CFF),
        );
      }
      // كوب دافئ يتصاعد بخاره.
      final cup = w * 0.34;
      _box(canvas, cup, ground - 14, 14, 14, const Color(0xFFE9E1D0));
      _box(canvas, cup + 14, ground - 11, 4, 7, const Color(0xFFE9E1D0));
      _box(canvas, cup + 2, ground - 14, 10, 3, const Color(0xFF6B4226));
      for (var i = 0; i < 3; i++) {
        final p = (t * 6 + i / 3) % 1;
        _box(
          canvas,
          cup + 5 + _wave(p, 1) * 4,
          ground - 18 - p * 20,
          3,
          3,
          Colors.white.withValues(alpha: 0.8 * (1 - p)),
        );
      }
    case SceneTime.noon:
      _rays(
        canvas,
        Offset(w * 0.28, math.max(26, h * 0.18)),
        t,
        const Color(0xCCFFF27A),
      );
      _clouds(canvas, size, t, Colors.white);
      _flowers(canvas, size, t);
      // طائرة ورقية
      final kx = w * 0.62 + _wave(t, 2) * 22;
      final ky = h * 0.55 + _wave(t, 3, 0.2) * 9;
      const red = Color(0xFFE0455C);
      _box(canvas, kx - 3, ky - 12, 6, 6, red);
      _box(canvas, kx - 9, ky - 6, 18, 8, red);
      _box(canvas, kx - 3, ky + 2, 6, 7, firefly);
      for (var i = 1; i < 6; i++) {
        _box(
          canvas,
          kx - i * 5 + _wave(t, 8, i * 0.2) * 3,
          ky + 8 + i * 6,
          3,
          3,
          Colors.white,
        );
      }
      // نحلة
      final bx = w * 0.45 + _wave(t, 3) * w * 0.2;
      final by = ground - 24 + _wave(t, 11) * 8;
      _box(canvas, bx, by, 10, 7, const Color(0xFFFFD21F));
      _box(canvas, bx + 3, by, 2, 7, Colors.black);
      _box(canvas, bx + 7, by, 2, 7, Colors.black);
      _box(canvas, bx + 3, by - (flap ? 5 : 3), 5, 4, const Color(0xCCFFFFFF));
      _butterfly(
        canvas,
        w * 0.82 + _wave(t, 2, 0.4) * 20,
        ground - 40 + _wave(t, 4) * 12,
        flap,
        const Color(0xFF3FC1E0),
      );
    case SceneTime.sunset:
      _clouds(canvas, size, t, const Color(0xAAFFB9A0));
      // سرب على شكل رقم سبعة
      final lead = (t % 1) * (w + 140) - 20;
      for (var i = -2; i <= 2; i++) {
        _bird(
          canvas,
          lead - i.abs() * 24,
          h * 0.26 + i * 10,
          (t * 36 + i).floor().isEven,
          const Color(0xFF241A2E),
        );
      }
      // أوراق تتساقط
      for (var i = 0; i < 16; i++) {
        final p = (t * 2 + i * 0.137) % 1;
        final x = (i * 0.618 % 1) * w + _wave(p, 2, i * 0.1) * 16 - p * 30;
        _box(
          canvas,
          x,
          p * ground,
          (t * 30 + i).floor().isEven ? 6 : 3,
          4,
          i.isEven ? const Color(0xFFE8823A) : const Color(0xFFC9462F),
        );
      }
      // فانوس يضيء
      final lx = w * 0.5;
      _box(canvas, lx + 4, ground - 30, 3, 30, const Color(0xFF3A2A1E));
      canvas.drawCircle(
        Offset(lx + 5.5, ground - 34),
        14 + _wave(t, 9) * 3,
        Paint()..color = const Color(0x44FFC04D),
      );
      _box(canvas, lx, ground - 40, 11, 12, const Color(0xFF3A2A1E));
      _box(canvas, lx + 2, ground - 38, 7, 8, const Color(0xFFFFD36B));
    case SceneTime.night:
      for (var i = 0; i < 12; i++) {
        final glow = _wave(t, 3 + i % 4, i * 0.31);
        if (glow < 0.2) continue;
        final x = (i * 0.618 % 1) * w;
        final y = (i * 0.377 % 1) * h * 0.45;
        _box(canvas, x - 2, y, 6, 2, Colors.white);
        _box(canvas, x, y - 2, 2, 6, Colors.white);
      }
      // شهاب مرة في كل دورة
      if (t > 0.25 && t < 0.37) {
        final p = (t - 0.25) / 0.12;
        for (var i = 0; i < 8; i++) {
          _box(
            canvas,
            w * (0.85 - p * 0.6) + i * 6,
            h * (0.08 + p * 0.3) - i * 3,
            4,
            3,
            Colors.white.withValues(alpha: 1 - i / 8),
          );
        }
      }
      for (var i = 0; i < 14; i++) {
        final x = (i * 0.618 % 1) * w + _wave(t, 2, i * 0.23) * 14;
        final y = h * (0.5 + (i * 0.283) % 0.36) + _wave(t, 3, i * 0.41) * 8;
        if (_wave(t, 7, i * 0.37) < -0.2) continue;
        _box(canvas, x - 3, y - 3, 9, 9, const Color(0x33F2D675));
        _box(canvas, x, y, 3, 3, firefly);
      }
      // نار مخيم
      final fx = w * 0.4;
      canvas.drawCircle(
        Offset(fx + 10, ground - 8),
        26 + _wave(t, 17) * 3,
        Paint()..color = const Color(0x33FF9A3C),
      );
      _box(canvas, fx, ground - 4, 22, 4, const Color(0xFF5A3A22));
      final tall = 12 + (_wave(t, 23) * 4).roundToDouble();
      _box(canvas, fx + 4, ground - 4 - tall, 14, tall, const Color(0xFFFF6A2A));
      _box(canvas, fx + 7, ground - 8 - tall, 5, 6, const Color(0xFFFF6A2A));
      _box(canvas, fx + 8, ground - 12, 6, 8, const Color(0xFFFFD94A));
      for (var i = 0; i < 4; i++) {
        final p = (t * 8 + i / 4) % 1;
        _box(canvas, fx + 5 + i * 4, ground - 18 - p * 26, 2, 2, firefly);
      }
      // بومة ترمش
      final ox = w * 0.68;
      _box(canvas, ox + 3, ground - 8, 14, 8, const Color(0xFF4A3424));
      _box(canvas, ox, ground - 28, 20, 20, const Color(0xFF8A6A4A));
      _box(canvas, ox, ground - 32, 5, 4, const Color(0xFF8A6A4A));
      _box(canvas, ox + 15, ground - 32, 5, 4, const Color(0xFF8A6A4A));
      final open = (t * 4) % 1 < 0.9;
      for (final dx in const [3.0, 11.0]) {
        _box(canvas, ox + dx, ground - 25, 6, open ? 6 : 2, firefly);
        if (open) _box(canvas, ox + dx + 2, ground - 23, 2, 2, Colors.black);
      }
      _box(canvas, ox + 8, ground - 18, 4, 4, const Color(0xFFE8995A));
  }
}

/// تأثير يظهر مكان لمسك للمشهد. [p] من 0 إلى 1.
void paintBurst(
  Canvas canvas,
  Offset at,
  double p,
  SceneTime scene,
) {
  for (var i = 0; i < 12; i++) {
    final angle = i / 12 * 2 * math.pi;
    final far = 12 + p * (34 + (i % 3) * 14);
    final fall = switch (scene) {
      SceneTime.sunset => p * p * 50,
      SceneTime.noon => -p * 26,
      _ => 0.0,
    };
    final x = at.dx + math.cos(angle) * far;
    final y = at.dy + math.sin(angle) * far + fall;
    final fade = 1 - p;
    switch (scene) {
      case SceneTime.morning:
        final c = const Color(0xFFFF7FA8).withValues(alpha: fade);
        _box(canvas, x - 4, y - 1, 10, 4, c);
        _box(canvas, x - 1, y - 4, 4, 10, c);
        _box(canvas, x - 1, y - 1, 4, 4, firefly.withValues(alpha: fade));
      case SceneTime.noon:
        _butterfly(
          canvas,
          x,
          y,
          (p * 16 + i).floor().isEven,
          (i.isEven ? const Color(0xFFF59E42) : const Color(0xFF8E7CFF))
              .withValues(alpha: fade),
        );
      case SceneTime.sunset:
        _box(
          canvas,
          x,
          y,
          (p * 14 + i).floor().isEven ? 7 : 3,
          5,
          const Color(0xFFE8823A).withValues(alpha: fade),
        );
      case SceneTime.night:
        final c = firefly.withValues(alpha: fade);
        _box(canvas, x - 4, y, 11, 3, c);
        _box(canvas, x, y - 4, 3, 11, c);
    }
  }
}
