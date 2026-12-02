import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';
import 'avatar.dart';
import 'forest.dart';
import 'pixel_ui.dart';
import 'theme.dart';

/// لونا بداية السماء. نفس لوني شاشة التشغيل في أندرويد حتى لا يظهر أي وميض.
const introLaunchTop = Color(0xFF9CC9E4);
const introLaunchBottom = Color(0xFFF3E3C3);

const _launchStyle = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: introLaunchBottom,
  systemNavigationBarIconBrightness: Brightness.dark,
);

const _homeStyle = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: bg,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// ألوان المكتب والشباك لكل وقت من اليوم.
class _Palette {
  const _Palette({
    required this.skyTop,
    required this.skyLow,
    required this.sea,
    required this.seaLight,
    required this.sun,
    required this.cloud,
    required this.bird,
    required this.sand,
    required this.wall,
    required this.wallLine,
    required this.lamp,
    required this.sunX,
    required this.sunY,
  });

  final Color skyTop;
  final Color skyLow;
  final Color sea;
  final Color seaLight;
  final Color sun;
  final Color cloud;
  final Color bird;
  final Color sand;
  final Color wall;
  final Color wallLine;

  /// شدة ضوء المصباح من 0 نهارًا إلى 1 ليلًا.
  final double lamp;
  final double sunX;
  final double sunY;

  bool get night => lamp >= 0.99;

  Color dim(Color color) =>
      Color.lerp(color, const Color(0xFF000000), 0.3 * lamp)!;
}

_Palette _paletteFor(SceneTime time) => switch (time) {
  SceneTime.morning => const _Palette(
    skyTop: Color(0xFF7FB8DE),
    skyLow: Color(0xFFF7D9A8),
    sea: Color(0xFF3F8FB5),
    seaLight: Color(0xFF9AD6E8),
    sun: Color(0xFFFFE9A3),
    cloud: Color(0xDDFFFFFF),
    bird: Color(0xFF2B3D4A),
    sand: Color(0xFFEAD2A0),
    wall: Color(0xFFEAD7B8),
    wallLine: Color(0xFFDCC6A2),
    lamp: 0.0,
    sunX: 0.28,
    sunY: 0.8,
  ),
  SceneTime.noon => const _Palette(
    skyTop: Color(0xFF3E97D6),
    skyLow: Color(0xFFC4E8F7),
    sea: Color(0xFF2C7FC0),
    seaLight: Color(0xFF7CC3EA),
    sun: Color(0xFFFFF27A),
    cloud: Color(0xFFFFFFFF),
    bird: Color(0xFF2B3D4A),
    sand: Color(0xFFF2DDA8),
    wall: Color(0xFFF1E4C9),
    wallLine: Color(0xFFE2D2B0),
    lamp: 0.0,
    sunX: 0.7,
    sunY: 0.22,
  ),
  SceneTime.sunset => const _Palette(
    skyTop: Color(0xFF45386A),
    skyLow: Color(0xFFF2985A),
    sea: Color(0xFF7A4F7E),
    seaLight: Color(0xFFF0A070),
    sun: Color(0xFFFF8A4C),
    cloud: Color(0xAAFFB9A0),
    bird: Color(0xFF241A2E),
    sand: Color(0xFFD9A878),
    wall: Color(0xFFD9A58A),
    wallLine: Color(0xFFC89479),
    lamp: 0.45,
    sunX: 0.3,
    sunY: 0.92,
  ),
  SceneTime.night => const _Palette(
    skyTop: Color(0xFF081626),
    skyLow: Color(0xFF1D3F5C),
    sea: Color(0xFF123552),
    seaLight: Color(0xFF4E86A8),
    sun: Color(0xFFF4EDC2),
    cloud: Color(0x00000000),
    bird: Color(0xFF000000),
    sand: Color(0xFF39464E),
    wall: Color(0xFF4A4066),
    wallLine: Color(0xFF3F3659),
    lamp: 1.0,
    sunX: 0.72,
    sunY: 0.3,
  ),
};

/// موجة بين -1 و 1 تتكرر [laps] مرة في الدورة.
double _wave(double t, int laps, [double shift = 0]) =>
    math.sin((t * laps + shift) * 2 * math.pi);

final Paint _pixel = Paint()..isAntiAlias = false;

/// مربع بحدود صحيحة حتى تلتصق المربعات دون فراغات.
void _fill(Canvas canvas, double x, double y, double w, double h, Color color) {
  _pixel.color = color;
  canvas.drawRect(
    Rect.fromLTRB(
      x.roundToDouble(),
      y.roundToDouble(),
      (x + w).roundToDouble(),
      (y + h).roundToDouble(),
    ),
    _pixel,
  );
}

/// قياسات المشهد كلها مشتقة من حجم الشاشة، فيناسب كل الأجهزة.
class _Layout {
  _Layout(Size size) : w = size.width, h = size.height;

  final double w;
  final double h;

  /// حجم المربع الواحد في الشخصية.
  late final double px = math.max(
    3.0,
    math.min(11.0, math.min(w * 0.40 / 16, h * 0.34 / 20).floorToDouble()),
  );

  /// حجم المربع في الشباك.
  late final double u = math.max(2.0, (px * 0.7).roundToDouble());

  /// حافة المكتب البعيدة، وعندها صف 15 من الشخصية.
  late final double deskY = (h * 0.60).roundToDouble();
  late final double ax = ((w - 16 * px) / 2).roundToDouble();
  late final double ay = deskY - 15 * px;
  late final double panelTop = deskY + 6 * px;

  late final double winW = math.min(w * 0.84, px * 60);
  late final double winLeft = ((w - winW) / 2).roundToDouble();
  late final double winTop = (h * 0.09).roundToDouble();
  late final double winBottom = math.max(winTop + px * 12, deskY - 6 * px);
  late final double frame = math.max(4.0, px.roundToDouble());
  late final Rect inner = Rect.fromLTRB(
    winLeft + frame,
    winTop + frame,
    winLeft + winW - frame,
    winBottom - frame,
  );

  late final double lampX = math.max(px * 1.5, ax - 6 * px);
  late final Offset lampShade = Offset(lampX + px * 2, deskY - px * 8.6);
}

/// يعرض مشهد البداية فوق الصفحة الرئيسية، ثم يتلاشى عنها.
class IntroGate extends StatefulWidget {
  const IntroGate({super.key, required this.child});

  final Widget child;

  /// تُعطَّل في الاختبارات العادية.
  static bool enabled = true;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  late bool showing = IntroGate.enabled;

  @override
  Widget build(BuildContext context) {
    // الصفحة الرئيسية تُبنى تحت المشهد من البداية، فتكون جاهزة عند انتهائه.
    return Stack(
      fit: StackFit.expand,
      children: [
        TickerMode(enabled: !showing, child: widget.child),
        if (showing)
          Positioned.fill(
            child: IntroScene(
              onDone: () {
                if (mounted) setState(() => showing = false);
              },
            ),
          ),
      ],
    );
  }
}

class IntroScene extends StatefulWidget {
  const IntroScene({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScene> createState() => _IntroSceneState();
}

class _IntroSceneState extends State<IntroScene>
    with TickerProviderStateMixin {
  late final AnimationController clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  late final AnimationController enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final AnimationController exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> sceneFade = CurvedAnimation(
    parent: enter,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  );
  late final Animation<double> bubbleFade = CurvedAnimation(
    parent: enter,
    curve: const Interval(0.55, 0.9, curve: Curves.easeOut),
  );
  late final Animation<double> hintFade = CurvedAnimation(
    parent: enter,
    curve: const Interval(0.8, 1.0),
  );
  late final Animation<double> outFade = Tween<double>(begin: 1, end: 0)
      .animate(CurvedAnimation(parent: exit, curve: Curves.easeInOut));
  late final Animation<double> outScale = Tween<double>(begin: 1, end: 1.05)
      .animate(CurvedAnimation(parent: exit, curve: Curves.easeIn));

  AvatarLook look = const AvatarLook();
  SceneTime scene = periodFor(DateTime.now());
  bool ready = false;
  bool leaving = false;
  Timer? hold;

  @override
  void initState() {
    super.initState();
    load();
  }

  /// يقرأ شكل الشخصية والإعدادات، ثم يبدأ العرض.
  Future<void> load() async {
    var loaded = const AvatarLook();
    try {
      final lookFuture = AvatarLook.load();
      final settingsFuture = AppSettings.load();
      loaded = await lookFuture.timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () => const AvatarLook(),
      );
      await settingsFuture.timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () {},
      );
    } catch (error) {
      debugPrint('Intro load failed: $error');
    }
    if (!mounted) return;
    setState(() {
      look = loaded;
      scene = sceneFor(DateTime.now(), appSettings.value.scene);
      ready = true;
    });
    start();
  }

  void start() {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final calm = reduce || !appSettings.value.animate || !LivingLayer.animate;
    if (calm) {
      clock.value = 0.3;
    } else {
      clock.repeat();
    }
    enter.forward();
    hold = Timer(Duration(milliseconds: calm ? 2500 : 4200), leave);
  }

  void leave() {
    if (leaving) return;
    setState(() => leaving = true);
    hold?.cancel();
    exit.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    hold?.cancel();
    clock.dispose();
    enter.dispose();
    exit.dispose();
    super.dispose();
  }

  SystemUiOverlayStyle overlayFor(_Palette p) {
    final bright = p.wall.computeLuminance() > 0.5;
    return SystemUiOverlayStyle(
      statusBarColor: const Color(0x00000000),
      statusBarIconBrightness: bright ? Brightness.dark : Brightness.light,
      statusBarBrightness: bright ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: p.dim(const Color(0xFF633C20)),
      systemNavigationBarIconBrightness: Brightness.light,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _paletteFor(scene);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: leaving ? _homeStyle : (ready ? overlayFor(p) : _launchStyle),
      child: FadeTransition(
        opacity: outFade,
        child: GestureDetector(
          key: const ValueKey('intro-scene'),
          behavior: HitTestBehavior.opaque,
          onTap: leave,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [introLaunchTop, introLaunchBottom],
                  ),
                ),
              ),
              if (ready)
                ScaleTransition(
                  scale: outScale,
                  child: FadeTransition(
                    opacity: sceneFade,
                    child: content(context, p),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget content(BuildContext context, _Palette p) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, box.maxHeight);
        final l = _Layout(size);
        final safeBottom = MediaQuery.paddingOf(context).bottom;
        final name = appSettings.value.name.trim();
        final greeting = name.isEmpty
            ? greetingFor(scene)
            : '${greetingFor(scene)} يا $name';
        final titleSize = math.min(60.0, math.max(34.0, l.px * 6));
        final bubble = look.bubble.trim();
        final bubbleX = l.ax + 16 * l.px + 2;
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _IntroPainter(clock, look, p),
              ),
            ),
            if (bubble.isNotEmpty)
              Positioned(
                left: bubbleX,
                top: l.ay + l.px * 1.5,
                child: FadeTransition(
                  opacity: bubbleFade,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(60.0, size.width - bubbleX - 8),
                    ),
                    child: SpeechBubble(text: bubble),
                  ),
                ),
              ),
            Positioned(
              left: 12,
              right: 12,
              top: l.panelTop + l.px * 1.5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'مذكراتي',
                    key: const ValueKey('intro-title'),
                    textAlign: TextAlign.center,
                    style: pixelText(
                      titleSize,
                      color: const Color(0xFFF6E9CC),
                    ).copyWith(
                      shadows: const [
                        Shadow(color: Color(0xFF2B1A0E), offset: Offset(3, 3)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    greeting,
                    textAlign: TextAlign.center,
                    style: pixelText(
                      math.max(20.0, l.px * 2.2),
                      color: firefly,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: safeBottom + 16,
              child: FadeTransition(
                opacity: hintFade,
                child: AnimatedBuilder(
                  animation: clock,
                  builder: (context, child) => Opacity(
                    opacity: 0.7 + 0.3 * _wave(clock.value, 6),
                    child: child,
                  ),
                  child: Text(
                    'المس الشاشة للدخول',
                    textAlign: TextAlign.center,
                    style: pixelText(17, color: const Color(0xFFE6CFA6)),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _IntroPainter extends CustomPainter {
  _IntroPainter(this.clock, this.look, this.p) : super(repaint: clock);

  final Animation<double> clock;
  final AvatarLook look;
  final _Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final l = _Layout(size);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    paintWall(canvas, size, l);
    paintWindow(canvas, l, t);
    paintGlow(canvas, l);
    // الشخصية كما عدّلها المستخدم، وتلوّح للترحيب ثم تقرأ.
    paintAvatar(canvas, Offset(l.ax, l.ay), l.px, look, t * 12);
    paintDesk(canvas, size, l, t);
    canvas.restore();
  }

  void paintWall(Canvas canvas, Size size, _Layout l) {
    _fill(canvas, 0, 0, size.width, size.height, p.wall);
    final step = l.px * 6;
    for (var x = step / 2; x < size.width; x += step) {
      _fill(canvas, x, 0, math.max(1.0, l.px * 0.25), l.deskY, p.wallLine);
    }
    final shade = Rect.fromLTWH(0, 0, size.width, size.height * 0.16);
    canvas.drawRect(
      shade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x26000000), Color(0x00000000)],
        ).createShader(shade),
    );
  }

  void paintWindow(Canvas canvas, _Layout l, double t) {
    final r = l.inner;
    final u = l.u;
    final horizon = r.top + (r.height * 0.62).roundToDouble();
    final seaBottom = r.top + (r.height * 0.86).roundToDouble();
    final sky = Rect.fromLTRB(r.left, r.top, r.right, horizon);
    canvas.save();
    canvas.clipRect(r);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.skyTop, p.skyLow],
        ).createShader(sky),
    );

    if (p.night) {
      final random = math.Random(3);
      for (var i = 0; i < 28; i++) {
        final x = r.left + random.nextDouble() * r.width;
        final y = r.top + random.nextDouble() * sky.height * 0.85;
        if (_wave(t, 2 + i % 3, i * 0.21) < -0.2) continue;
        final star = math.max(2.0, u * 0.45);
        _fill(canvas, x, y, star, star, Colors.white.withValues(alpha: 0.85));
      }
    }

    // الشمس أو القمر.
    final sx = r.left + r.width * p.sunX;
    final sy = r.top + sky.height * p.sunY;
    canvas.drawCircle(
      Offset(sx, sy),
      u * 7,
      Paint()..color = p.sun.withValues(alpha: 0.16),
    );
    for (var dy = -4; dy <= 4; dy++) {
      for (var dx = -4; dx <= 4; dx++) {
        if (dx * dx + dy * dy > 17) continue;
        final crater =
            p.night && ((dx == -1 && dy == -1) || (dx == 2 && dy == 1));
        _fill(
          canvas,
          sx + dx * u,
          sy + dy * u,
          u,
          u,
          crater ? const Color(0xFFD9CF9A) : p.sun,
        );
      }
    }

    if (!p.night) {
      for (final (start, high) in const [(0.1, 0.18), (0.5, 0.36), (0.82, 0.1)]) {
        final cx = r.left + ((start + t) % 1) * (r.width + 14 * u) - 12 * u;
        final cy = r.top + sky.height * high;
        _fill(canvas, cx + 2 * u, cy - u, 6 * u, u, p.cloud);
        _fill(canvas, cx, cy, 10 * u, u, p.cloud);
        _fill(canvas, cx + u, cy + u, 8 * u, u, p.cloud);
      }
      for (var i = 0; i < 2; i++) {
        final gx =
            r.left + ((0.2 + i * 0.35 + t) % 1) * (r.width + 10 * u) - 6 * u;
        final gy =
            r.top + sky.height * (0.28 + i * 0.16) + _wave(t, 3, i * 0.3) * u;
        final g = u * 0.8;
        final up = (t * 48 + i).floor().isEven;
        for (final (dx, dy) in up
            ? const [(0, 0), (1, 1), (2, 1), (3, 0)]
            : const [(0, 1), (1, 0), (2, 0), (3, 1)]) {
          _fill(canvas, gx + dx * g, gy + dy * g, g, g, p.bird);
        }
      }
    }

    // البحر.
    _fill(canvas, r.left, horizon, r.width, seaBottom - horizon, p.sea);
    _fill(
      canvas,
      r.left,
      horizon,
      r.width,
      math.max(1.0, u * 0.4),
      p.seaLight.withValues(alpha: 0.7),
    );
    final rowHeight = u * 2.2;
    final rows = ((seaBottom - horizon) / rowHeight).floor();
    for (var row = 0; row < rows; row++) {
      final y = horizon + (row + 0.6) * rowHeight;
      final reflect = u * (1.5 + row * 0.5);
      final fade = 1 - row / rows;
      _fill(
        canvas,
        sx - reflect / 2 + _wave(t, 3, row * 0.2) * u * 0.8,
        y,
        reflect,
        math.max(1.0, u * 0.6),
        p.sun.withValues(alpha: 0.55 * fade),
      );
      for (var k = 0; k < 5; k++) {
        if (_wave(t, 3, k * 0.37 + row * 0.5) < -0.1) continue;
        final x =
            r.left +
            ((k * 0.211 + row * 0.37) % 1) * r.width +
            _wave(t, 2, k * 0.3 + row * 0.1) * u * 2;
        _fill(
          canvas,
          x,
          y,
          u * (1.5 + row * 0.35),
          math.max(1.0, u * 0.5),
          p.seaLight.withValues(alpha: 0.55),
        );
      }
    }
    if (!p.night) {
      final bx = r.left + ((0.55 + t) % 1) * (r.width + 12 * u) - 10 * u;
      _fill(canvas, bx, horizon + u * 0.6, 6 * u, u, const Color(0xFF5A3A22));
      _fill(
        canvas,
        bx + 2.5 * u,
        horizon - 3.4 * u,
        1.6 * u,
        4 * u,
        const Color(0xFFF4F1E6),
      );
    }

    // الرمل وزبد الموج.
    _fill(canvas, r.left, seaBottom, r.width, r.bottom - seaBottom + 2, p.sand);
    final speck = math.Random(7);
    for (var i = 0; i < 9; i++) {
      _fill(
        canvas,
        r.left + speck.nextDouble() * r.width,
        seaBottom + u + speck.nextDouble() * (r.bottom - seaBottom - u),
        math.max(2.0, u * 0.5),
        math.max(2.0, u * 0.35),
        p.dim(const Color(0xFFC9AC72)),
      );
    }
    _fill(
      canvas,
      r.left,
      seaBottom - u * 0.4,
      r.width,
      u * 0.6,
      Colors.white.withValues(alpha: 0.35 + 0.25 * _wave(t, 3)),
    );

    // نخلة صغيرة.
    final palmX = r.right - 9 * u;
    final baseY = seaBottom + u * 2.2;
    final trunk = p.dim(const Color(0xFF6B4A32));
    final leaf = p.dim(const Color(0xFF3F7A3A));
    final sway = _wave(t, 2) * u * 0.3;
    for (var i = 0; i < 6; i++) {
      _fill(
        canvas,
        palmX + i * u * 0.4,
        baseY - (i + 1) * u * 1.6,
        u,
        u * 1.6 + 1,
        trunk,
      );
    }
    final topX = palmX + 6 * u * 0.4;
    final topY = baseY - 6 * u * 1.6;
    _fill(canvas, topX - 5 * u + sway, topY, 6 * u, u, leaf);
    _fill(canvas, topX - 7 * u + sway, topY + u, 3 * u, u, leaf);
    _fill(canvas, topX + u - sway, topY, 5 * u, u, leaf);
    _fill(canvas, topX + 4 * u - sway, topY + u, 3 * u, u, leaf);
    _fill(canvas, topX - u, topY - 1.5 * u, 3 * u, u, leaf);
    canvas.restore();

    // إطار الشباك.
    final f = l.frame;
    final outer = Rect.fromLTRB(
      l.winLeft,
      l.winTop,
      l.winLeft + l.winW,
      l.winBottom,
    );
    final wood = p.dim(const Color(0xFF8A5A33));
    final light = p.dim(const Color(0xFFB07A48));
    final dark = p.dim(const Color(0xFF5E3B20));
    _fill(canvas, outer.left, outer.top, outer.width, f, wood);
    _fill(canvas, outer.left, outer.bottom - f, outer.width, f, wood);
    _fill(canvas, outer.left, outer.top, f, outer.height, wood);
    _fill(canvas, outer.right - f, outer.top, f, outer.height, wood);
    _fill(canvas, r.left, r.top, r.width, math.max(2.0, f * 0.25), dark);
    for (var k = 1; k <= 2; k++) {
      final mx = r.left + r.width * k / 3;
      _fill(canvas, mx - f * 0.3, r.top, f * 0.6, r.height, wood);
    }
    _fill(canvas, outer.left - f, outer.bottom, outer.width + 2 * f, f * 1.2, light);
    _fill(
      canvas,
      outer.left - f,
      outer.bottom + f * 1.2,
      outer.width + 2 * f,
      math.max(2.0, f * 0.35),
      dark,
    );
  }

  /// وهج دافئ حول المصباح عند الغروب والليل.
  void paintGlow(Canvas canvas, _Layout l) {
    if (p.lamp <= 0) return;
    final center = l.lampShade;
    final radius = l.px * 12;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(255, 214, 122, 0.38 * p.lamp),
            const Color.fromRGBO(255, 214, 122, 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void paintDesk(Canvas canvas, Size size, _Layout l, double t) {
    final px = l.px;
    final y = l.deskY;
    final w = size.width;
    final top = p.dim(const Color(0xFFB07A48));
    final light = p.dim(const Color(0xFFC99560));
    final lip = p.dim(const Color(0xFF7A4B27));
    final panel = p.dim(const Color(0xFF633C20));
    final panelDark = p.dim(const Color(0xFF52311A));

    // سطح المكتب والحافة والواجهة الخشبية.
    _fill(canvas, 0, y, w, px * 4, top);
    final grain = math.Random(9);
    for (var i = 0; i < 16; i++) {
      _fill(
        canvas,
        grain.nextDouble() * w,
        y + (0.5 + grain.nextDouble() * 3.0) * px,
        (4 + grain.nextDouble() * 10) * px,
        math.max(1.0, px * 0.25),
        const Color(0x22000000),
      );
    }
    _fill(canvas, 0, y, w, math.max(2.0, px * 0.4), light);
    _fill(canvas, 0, y + px * 4, w, px * 2, lip);
    final panelHeight = size.height - l.panelTop + 2;
    _fill(canvas, 0, l.panelTop, w, panelHeight, panel);
    for (var x = px * 3; x < w; x += px * 8) {
      _fill(canvas, x, l.panelTop, math.max(2.0, px * 0.3), panelHeight, panelDark);
    }
    _fill(canvas, 0, l.panelTop, w, math.max(2.0, px * 0.5), const Color(0x44000000));

    void cell(double x, double yy, double cw, double ch, Color color) =>
        _fill(canvas, l.ax + x * px, l.ay + yy * px, cw * px, ch * px, color);

    final seconds = t * 12;
    final waving = seconds % 6 < 2.4;
    const paper = Color(0xFFF4EDC2);
    const lines = Color(0xFF9A8F6A);

    // الدفتر المفتوح على المكتب.
    cell(2.4, 16.0, 11.2, 3.5, const Color(0xFF7A4A2A));
    cell(2.9, 15.5, 4.9, 3.4, paper);
    cell(8.2, 15.5, 4.9, 3.4, paper);
    cell(7.8, 15.5, 0.4, 3.4, const Color(0xFFB58A62));
    for (var i = 0; i < 4; i++) {
      cell(3.4, 16.0 + i * 0.7, 3.9, 0.25, lines);
      cell(8.7, 16.0 + i * 0.7, 3.9, 0.25, lines);
    }
    // صفحة تنقلب كل ست ثوانٍ.
    final turn = (seconds % 6) / 6;
    if (turn > 0.7 && turn < 0.8) {
      final q = (turn - 0.7) / 0.1;
      const shade = Color(0xFFE7DFB0);
      if (q < 0.5) {
        cell(8.2, 15.4, 4.9 * (1 - 2 * q), 3.4, shade);
      } else {
        final width = 4.9 * (2 * q - 1);
        cell(8.0 - width, 15.4, width, 3.4, shade);
      }
    }

    // الساعدان واليدان على الدفتر. اليمنى ترتفع حين تلوّح.
    final skin = skinColors[look.skin];
    final sleeve = look.outfit == 1 ? skin : shirtColors[look.shirt];
    cell(2, 15, 2, 2.7, sleeve);
    cell(2, 17.6, 2, 1, skin);
    if (!waving) {
      cell(12, 15, 2, 2.7, sleeve);
      cell(12, 17.6, 2, 1, skin);
    }

    // المصباح.
    final lx = l.lampX;
    final shadeColor = Color.lerp(
      const Color(0xFFC9A646),
      const Color(0xFFFFD36B),
      p.lamp,
    )!;
    _fill(canvas, lx, y + px * 2.4, px * 4, px * 0.8, const Color(0xFF2E2A28));
    _fill(
      canvas,
      lx + px * 1.75,
      y - px * 8,
      math.max(2.0, px * 0.5),
      px * 10.6,
      const Color(0xFF2E2A28),
    );
    _fill(canvas, lx, y - px * 9.4, px * 4, px * 1.6, shadeColor);
    _fill(canvas, lx - px * 0.6, y - px * 7.8, px * 5.2, px * 0.6, shadeColor);
    if (p.lamp > 0) {
      _fill(
        canvas,
        lx + px * 1.2,
        y - px * 7.2,
        px * 1.6,
        px * 0.6,
        const Color(0xCCFFF0B0),
      );
    }

    // نبتة في أصيص.
    final potX = l.ax + 17.2 * px;
    final sway = _wave(t, 3) * px * 0.15;
    final leafA = p.dim(const Color(0xFF4F9A48));
    final leafB = p.dim(const Color(0xFF3B7C3A));
    _fill(canvas, potX, y + px * 0.6, px * 3.6, px * 2.4, p.dim(const Color(0xFFB5651D)));
    _fill(canvas, potX - px * 0.3, y + px * 0.2, px * 4.2, px * 0.6, p.dim(const Color(0xFFC9803A)));
    _fill(canvas, potX + px * 0.4 + sway, y - px * 3.6, px, px * 4.2, leafA);
    _fill(canvas, potX + px * 1.6 - sway, y - px * 5.2, px * 1.1, px * 5.8, leafB);
    _fill(canvas, potX + px * 2.7 + sway, y - px * 3.2, px, px * 3.8, leafA);
    _fill(canvas, potX - px * 0.6 + sway, y - px * 2.8, px * 1.8, px * 0.9, leafB);
    _fill(canvas, potX + px * 2.8 - sway, y - px * 2.2, px * 1.8, px * 0.9, leafB);

    // كوب شاي يتصاعد بخاره.
    final cupX = l.ax + 14.6 * px;
    final cupY = y + px * 3.4;
    const cup = Color(0xFFE9E1D0);
    _fill(canvas, cupX, cupY - px * 2, px * 1.9, px * 2, cup);
    _fill(canvas, cupX + px * 1.9, cupY - px * 1.5, math.max(2.0, px * 0.5), px, cup);
    _fill(canvas, cupX + px * 0.2, cupY - px * 2, px * 1.5, math.max(2.0, px * 0.4), const Color(0xFF6B4226));
    for (var i = 0; i < 3; i++) {
      final s = (t * 6 + i / 3) % 1;
      _fill(
        canvas,
        cupX + px * 0.6 + _wave(s, 1) * px * 0.5,
        cupY - px * 2.6 - s * px * 3,
        math.max(2.0, px * 0.4),
        math.max(2.0, px * 0.4),
        Colors.white.withValues(alpha: 0.8 * (1 - s)),
      );
    }
  }

  @override
  bool shouldRepaint(_IntroPainter oldDelegate) =>
      oldDelegate.look != look || oldDelegate.p != p;
}
