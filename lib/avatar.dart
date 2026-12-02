import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'forest.dart';
import 'models.dart';
import 'pixel_ui.dart';
import 'scene_life.dart';
import 'theme.dart';

const skinColors = [
  Color(0xFFF3C9A0),
  Color(0xFFE0AC7E),
  Color(0xFFC68A5E),
  Color(0xFF8D5A3B),
];
const hairColors = [
  Color(0xFF1B1512),
  Color(0xFF4A2E1B),
  Color(0xFF8A5A2B),
  Color(0xFFC9A25A),
];
const shirtColors = [
  Color(0xFF3F6B40),
  Color(0xFF3C5A8C),
  Color(0xFF8C3C45),
  Color(0xFF55555F),
  Color(0xFFC98A2E),
  Color(0xFFE8E4D8),
];
const hairStyles = ['قصير', 'مجعد', 'طويل', 'بدون'];
const outfits = ['قميص', 'تيشيرت', 'هودي', 'بدلة'];
const pantsColors = [
  Color(0xFF2A2A33),
  Color(0xFF31528A),
  Color(0xFF6B5337),
  Color(0xFFD8CFB8),
];

/// اسم المزاج دون رمز النظام، لأن الوجه يعبّر عنه.
String moodName(String mood) => mood.split(' ').last;

/// شكل الشخصية وكلامها. يُحفظ كنص صغير على الهاتف.
class AvatarLook {
  const AvatarLook({
    this.skin = 1,
    this.hair = 0,
    this.hairColor = 0,
    this.shirt = 1,
    this.glasses = true,
    this.beard = false,
    this.outfit = 0,
    this.pants = 0,
    this.bubble = 'أهلًا بك!',
  });

  final int skin;
  final int hair;
  final int hairColor;
  final int shirt;
  final bool glasses;
  final bool beard;
  final int outfit;
  final int pants;
  final String bubble;

  static const _key = 'avatar_look_v2';
  static const _oldKey = 'avatar_look';
  static const _bubbleKey = 'avatar_bubble';

  AvatarLook copyWith({
    int? skin,
    int? hair,
    int? hairColor,
    int? shirt,
    bool? glasses,
    bool? beard,
    int? outfit,
    int? pants,
    String? bubble,
  }) => AvatarLook(
    skin: skin ?? this.skin,
    hair: hair ?? this.hair,
    hairColor: hairColor ?? this.hairColor,
    shirt: shirt ?? this.shirt,
    glasses: glasses ?? this.glasses,
    beard: beard ?? this.beard,
    outfit: outfit ?? this.outfit,
    pants: pants ?? this.pants,
    bubble: bubble ?? this.bubble,
  );

  String encode() => [
    skin,
    hair,
    hairColor,
    shirt,
    glasses ? 1 : 0,
    beard ? 1 : 0,
    outfit,
    pants,
  ].join(',');

  static AvatarLook decode(String? text) {
    final v = text?.split(',').map(int.tryParse).toList();
    // 6 قيم هي الصيغة السابقة.
    if (v == null || (v.length != 6 && v.length != 8)) {
      return const AvatarLook();
    }
    int pick(int i, int length) =>
        i < v.length ? (v[i] ?? 0).clamp(0, length - 1) : 0;
    return AvatarLook(
      skin: pick(0, skinColors.length),
      hair: pick(1, hairStyles.length),
      hairColor: pick(2, hairColors.length),
      shirt: pick(3, shirtColors.length),
      glasses: v[4] == 1,
      beard: v[5] == 1,
      outfit: pick(6, outfits.length),
      pants: pick(7, pantsColors.length),
    );
  }

  static Future<AvatarLook> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      final old = prefs.getString(_oldKey);
      // من حفظ شكلًا قديمًا يحتفظ به، مع إضافة النظارة.
      final look = saved != null
          ? decode(saved)
          : decode(old).copyWith(glasses: true);
      return look.copyWith(bubble: prefs.getString(_bubbleKey));
    } catch (error) {
      debugPrint('Avatar load failed: $error');
      return const AvatarLook();
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, encode());
      await prefs.setString(_bubbleKey, bubble);
    } catch (error) {
      debugPrint('Avatar save failed: $error');
    }
  }
}

/// يرسم الشخصية على شبكة 16×26 مربعًا. [time] بالثواني.
void paintAvatar(
  Canvas canvas,
  Offset origin,
  double px,
  AvatarLook look,
  double time, {
  String? mood,
  bool portrait = false,
}) {
  // ترتيب المزاج كما في قائمة moods، و -1 تعني دون تحديد.
  final feeling = mood == null ? -1 : moods.indexOf(mood);
  const happy = 0, sad = 1, calm = 2, anxious = 3;
  const angry = 4, thinking = 5, grateful = 6;
  final paint = Paint()..isAntiAlias = false;
  // تنفّس خفيف: الجزء العلوي ينزل قليلًا ثم يعود.
  final bob = !portrait && (time / 0.75).floor().isOdd ? px / 2 : 0.0;
  final closed = feeling == calm || feeling == grateful || time % 4 > 3.75;
  final waving =
      !portrait &&
      (feeling == -1 || feeling == happy || feeling == grateful) &&
      time % 6 < 2.4;
  final swing = (time * 4).floor().isOdd ? 1 : 0;

  void r(int x, int y, int w, int h, Color color, {bool still = false}) {
    paint.color = color;
    canvas.drawRect(
      Rect.fromLTWH(
        origin.dx + x * px,
        origin.dy + y * px + (still ? 0 : bob),
        w * px,
        h * px,
      ),
      paint,
    );
  }

  final skin = skinColors[look.skin];
  final shade = Color.lerp(skin, Colors.black, 0.35)!;
  final hair = hairColors[look.hairColor];
  final shirt = shirtColors[look.shirt];
  final pants = pantsColors[look.pants];
  const shoes = Color(0xFF1A1210);

  final dark = Color.lerp(shirt, Colors.black, 0.35)!;
  // غطاء الهودي خلف الرأس
  if (look.outfit == 2) r(3, 9, 10, 4, dark);
  if (look.hair == 2) {
    r(2, 2, 2, 11, hair);
    r(12, 2, 2, 11, hair);
  }
  // الساقان
  r(5, 19, 2, 5, pants, still: true);
  r(9, 19, 2, 5, pants, still: true);
  r(7, 19, 2, 2, pants, still: true);
  r(4, 24, 3, 2, shoes, still: true);
  r(9, 24, 3, 2, shoes, still: true);
  // الملابس
  const white = Color(0xFFF4F1E6);
  r(7, 11, 2, 1, shade);
  r(4, 12, 8, 7, shirt);
  r(7, 12, 2, 1, skin);
  switch (look.outfit) {
    case 0: // قميص بياقة وأزرار
      r(5, 12, 2, 1, white);
      r(9, 12, 2, 1, white);
      r(6, 13, 1, 1, white);
      r(9, 13, 1, 1, white);
      r(7, 13, 2, 5, Color.lerp(shirt, Colors.white, 0.18)!);
      r(7, 14, 1, 1, dark);
      r(7, 16, 1, 1, dark);
      r(9, 15, 2, 1, dark);
    case 1: // تيشيرت برسمة
      r(6, 12, 1, 1, dark);
      r(9, 12, 1, 1, dark);
      r(7, 13, 2, 1, dark);
      r(7, 15, 2, 2, firefly);
    case 2: // هودي
      r(6, 13, 1, 3, white);
      r(9, 13, 1, 3, white);
      r(5, 16, 6, 2, dark);
    case 3: // بدلة وربطة عنق
      r(6, 12, 4, 2, white);
      r(7, 14, 2, 1, white);
      r(7, 12, 2, 4, const Color(0xFFB3343F));
      r(5, 12, 1, 3, dark);
      r(10, 12, 1, 3, dark);
  }
  r(4, 18, 8, 1, const Color(0xFF17110E));
  r(7, 18, 2, 1, const Color(0xFFC9A25A));
  // الرأس والوجه
  r(4, 2, 8, 9, skin);
  r(3, 6, 1, 2, skin);
  r(12, 6, 1, 2, skin);

  void dots(List<(int, int)> points, Color color) {
    for (final (x, y) in points) {
      r(x, y, 1, 1, color);
    }
  }

  void f(double x, double y, double w, double h, Color color) {
    paint.color = color;
    canvas.drawRect(
      Rect.fromLTWH(
        origin.dx + x * px,
        origin.dy + y * px + bob,
        w * px,
        h * px,
      ),
      paint,
    );
  }

  const eye = Color(0xFF17110E);
  const mouth = Color(0xFF8E302C);
  const tooth = Color(0xFFFFFFFF);
  if (feeling == angry) f(4, 2.8, 8, 2.4, const Color(0x55D9362B));
  // الحاجبان
  dots(switch (feeling) {
    sad || anxious => const [(5, 4), (6, 3), (9, 3), (10, 4)],
    angry => const [(5, 3), (6, 4), (9, 4), (10, 3)],
    thinking => const [(5, 4), (6, 4), (9, 3), (10, 3)],
    _ => const [(5, 4), (6, 4), (9, 4), (10, 4)],
  }, hair);
  // العينان
  if (feeling == calm) {
    // عينان مبتسمتان في سكون.
    for (final x in const [5.4, 9.05]) {
      f(x, 6.5, 0.55, 0.6, eye);
      f(x + 0.45, 7.0, 0.75, 0.55, eye);
      f(x + 1.1, 6.5, 0.55, 0.6, eye);
    }
  } else if (closed) {
    for (final x in const [5.45, 9.05]) {
      f(x, 6.9, 1.5, 0.55, eye);
    }
  } else if (feeling == anxious) {
    // عينان واسعتان وبؤبؤ يرتجف.
    final shake = portrait ? 0.0 : ((time * 8).floor().isOdd ? 0.25 : 0.0);
    for (final x in const [5.3, 8.95]) {
      f(x, 5.7, 1.75, 2.4, tooth);
      f(x + 0.5 + shake, 6.5, 0.75, 0.85, eye);
    }
  } else if (feeling == angry) {
    f(5.4, 6.4, 0.8, 0.5, eye);
    f(6.0, 6.8, 1.0, 1.0, eye);
    f(9.8, 6.4, 0.8, 0.5, eye);
    f(9.0, 6.8, 1.0, 1.0, eye);
  } else if (feeling == sad) {
    // عينان دامعتان منخفضتان.
    for (final x in const [5.6, 9.2]) {
      f(x, 6.7, 1.3, 1.2, eye);
      f(x + 0.15, 6.85, 0.45, 0.45, tooth);
    }
  } else {
    r(6, 6, 1, 2, eye);
    r(9, 6, 1, 2, eye);
  }
  if (look.beard) {
    r(4, 8, 1, 3, hair);
    r(11, 8, 1, 3, hair);
    r(5, 9, 6, 2, hair);
  }
  if (feeling == happy || feeling == grateful || feeling == angry) {
    final cheek = feeling == angry
        ? const Color(0xFFC9413B)
        : const Color(0xFFE88A80);
    dots(const [(4, 9), (11, 9)], cheek);
  }
  // الفم
  if (feeling == sad) {
    f(6.8, 9.1, 2.4, 0.7, mouth);
    f(6.0, 9.6, 0.9, 0.8, mouth);
    f(9.1, 9.6, 0.9, 0.8, mouth);
  } else if (feeling == calm) {
    f(6.2, 9.1, 0.7, 0.55, mouth);
    f(6.8, 9.5, 2.4, 0.55, mouth);
    f(9.1, 9.1, 0.7, 0.55, mouth);
    dots(const [(4, 9), (11, 9)], const Color(0x99E88A80));
  } else if (feeling == anxious) {
    for (var i = 0; i < 6; i++) {
      f(5.9 + i * 0.7, i.isEven ? 9.7 : 9.15, 0.75, 0.55, mouth);
    }
  } else if (feeling == angry) {
    // أسنان مطبقة.
    f(5.7, 9.0, 4.6, 1.8, mouth);
    f(6.1, 9.4, 3.8, 1.0, tooth);
    f(6.1, 9.8, 3.8, 0.2, mouth);
    for (final x in const [7.0, 7.9, 8.8]) {
      f(x, 9.4, 0.2, 1.0, mouth);
    }
  } else {
    dots(switch (feeling) {
      happy || grateful => const [(6, 9), (9, 9), (7, 10), (8, 10)],
      thinking => const [(8, 9), (9, 9)],
      _ => const [(7, 9), (8, 9)],
    }, mouth);
  }
  if (look.glasses) {
    // إطار رفيع وعدسة فاتحة حتى تظهر العينان والملامح.
    for (final left in const [4.9, 8.55]) {
      final lens = Rect.fromLTWH(
        origin.dx + left * px,
        origin.dy + 5.45 * px + bob,
        2.55 * px,
        2.95 * px,
      );
      canvas.drawRect(lens, Paint()..color = const Color(0x30FFFFFF));
      canvas.drawRect(
        lens,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = px * 0.35
          ..color = const Color(0xFF2B2F36),
      );
    }
    paint.color = const Color(0xFF2B2F36);
    canvas.drawRect(
      Rect.fromLTWH(
        origin.dx + 7.45 * px,
        origin.dy + 6.2 * px + bob,
        1.1 * px,
        0.35 * px,
      ),
      paint,
    );
  }
  switch (look.hair) {
    case 0:
      r(4, 1, 8, 2, hair);
      r(3, 2, 1, 3, hair);
      r(12, 2, 1, 3, hair);
      r(4, 3, 1, 1, hair);
    case 1:
      r(3, 0, 10, 3, hair);
      for (final x in const [4, 7, 10]) {
        r(x, -1, 2, 1, hair);
      }
      r(3, 3, 1, 3, hair);
      r(12, 3, 1, 3, hair);
    case 2:
      r(4, 1, 8, 2, hair);
      r(4, 3, 1, 1, hair);
  }
  // علامات المزاج
  final step = portrait ? 0 : (time * 2).floor() % 3;
  const water = Color(0xFF7FC8F0);
  const tear = Color(0xFF3FA9F5);
  if (feeling == sad) {
    // دمعتان تسيلان وغيمة ممطرة.
    for (final x in const [5.3, 9.9]) {
      f(x, 8.5, 0.8, 1.2, tear);
      f(x, 9.7 + step * 0.7, 0.8, 0.9, water);
    }
    const cloud = Color(0xFFB8C4D0);
    f(12.3, -1.2, 3.4, 1.2, cloud);
    f(13.0, -1.9, 1.8, 0.8, cloud);
    f(12.8, 0.4 + step * 0.5, 0.4, 0.8, tear);
    f(14.6, 0.9 - step * 0.3, 0.4, 0.8, tear);
  }
  if (feeling == calm) {
    const leaf = Color(0xFF9CCB6B);
    f(13.0, -0.6 + step * 0.4, 2.2, 1.1, leaf);
    f(13.6, -1.3 + step * 0.4, 1.4, 0.8, leaf);
    f(12.4, 0.5 + step * 0.4, 0.9, 0.5, leaf);
  }
  if (feeling == anxious) {
    f(12.9, 2.6 + step * 0.8, 1.0, 1.6, water);
    f(2.3, 3.4 + step * 0.6, 0.9, 1.4, water);
    for (final (x, y, w, h) in const [
      (12.6, -1.6, 3.0, 0.4),
      (15.2, -1.6, 0.4, 2.2),
      (13.2, 0.2, 2.4, 0.4),
      (13.2, -0.8, 0.4, 1.4),
      (13.2, -0.8, 1.4, 0.4),
    ]) {
      f(x, y, w, h, const Color(0xFFD8C8FF));
    }
  }
  if (feeling == angry) {
    const flame = Color(0xFFFF6A52);
    f(13.2, -1.4, 0.7, 2.6, flame);
    f(12.3, -0.4, 2.5, 0.6, flame);
    f(14.4, -0.6, 0.7, 2.2, flame);
    f(2.2, 0.2 - step * 0.4, 1.4, 1.0, tooth);
    f(12.6, 2.4 - step * 0.4, 1.4, 1.0, tooth);
  }
  if (feeling == thinking) {
    dots(const [(13, -1), (14, -1), (15, 0), (14, 1), (14, 3)], firefly);
  }
  if (feeling == grateful) {
    const red = Color(0xFFE0455C);
    r(12, -1 - step ~/ 2, 1, 1, red);
    r(14, -1 - step ~/ 2, 1, 1, red);
    r(12, 0 - step ~/ 2, 3, 1, red);
    r(13, 1 - step ~/ 2, 1, 1, red);
  }
  // الذراع التي تمسك الدفتر. التيشيرت بكم قصير.
  final short = look.outfit == 1;
  r(2, 12, 2, 5, shirt);
  if (short) r(2, 14, 2, 3, skin);
  r(0, 15, 5, 5, const Color(0xFF7A4A2A));
  r(1, 16, 3, 3, const Color(0xFFF4EDC2));
  r(2, 16, 1, 3, const Color(0xFFB58A62));
  r(3, 18, 2, 1, skin);
  // الذراع الأخرى: تلوّح أحيانًا
  if (waving) {
    r(12, 12, 2, 2, shirt);
    r(13, 10, 2, 2, short ? skin : shirt);
    r(13 + swing, 8, 2, 2, skin);
  } else {
    r(12, 12, 2, 6, shirt);
    if (short) r(12, 14, 2, 4, skin);
    r(12, 18, 2, 1, skin);
  }
}

/// وجه شخصيتك بملامح المزاج، بدل رموز النظام.
class MoodFace extends StatelessWidget {
  const MoodFace({super.key, required this.look, this.mood, this.pixel = 4});

  final AvatarLook look;
  final String? mood;
  final double pixel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: mood == null ? 'دون مزاج محدد' : moodName(mood!),
      child: Container(
        width: 14 * pixel,
        height: 14 * pixel,
        color: moss.withValues(alpha: 0.35),
        child: RepaintBoundary(
          child: CustomPaint(painter: _FacePainter(look, mood, pixel)),
        ),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  const _FacePainter(this.look, this.mood, this.pixel);

  final AvatarLook look;
  final String? mood;
  final double pixel;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // يعرض الرأس وعلامات المزاج فقط.
    paintAvatar(
      canvas,
      Offset(-2 * pixel, 2 * pixel),
      pixel,
      look,
      0,
      mood: mood,
      portrait: true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FacePainter oldDelegate) =>
      oldDelegate.look != look ||
      oldDelegate.mood != mood ||
      oldDelegate.pixel != pixel;
}

/// معاينة الشخصية كاملة في الإعدادات.
class AvatarPreview extends StatelessWidget {
  const AvatarPreview({super.key, required this.look});

  final AvatarLook look;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 140,
      child: RepaintBoundary(
        child: CustomPaint(painter: _PreviewPainter(look)),
      ),
    );
  }
}

/// فقاعة كلام على طراز الكرتون، وذيلها يشير إلى الشخصية.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _BubblePainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 9, 16, 17),
        child: Text(
          text,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: pixelText(18, color: const Color(0xFF241A16)),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter();

  static const _tail = 14.0;
  static const _drop = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - _drop;
    final body = RRect.fromLTRBR(
      _tail,
      0,
      size.width,
      bottom,
      const Radius.circular(18),
    );
    // ذيل منحنٍ ينزل نحو الشخصية.
    final tail = Path()
      ..moveTo(_tail + 2, bottom - 24)
      ..quadraticBezierTo(_tail - 4, bottom - 6, 0, size.height)
      ..quadraticBezierTo(_tail + 8, bottom + 1, _tail + 20, bottom - 2)
      ..close();
    final shape = Path.combine(
      PathOperation.union,
      Path()..addRRect(body),
      tail,
    );
    canvas.drawPath(
      shape.shift(const Offset(2, 3)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawPath(shape, Paint()..color = const Color(0xFFFFFDF4));
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF241A16),
    );
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => false;
}

/// الطبقة المتحركة: العصافير واليراعات والشخصية.
class LivingLayer extends StatefulWidget {
  const LivingLayer({
    super.key,
    required this.period,
    required this.look,
    this.mood,
    this.moving = true,
  });

  final String? mood;

  /// إعداد الحركة في التطبيق.
  final bool moving;

  /// تُوقف الاختبارات الحركة المستمرة.
  static bool animate = true;

  final SceneTime period;
  final AvatarLook look;

  @override
  State<LivingLayer> createState() => _LivingLayerState();
}

class _LivingLayerState extends State<LivingLayer>
    with TickerProviderStateMixin {
  late final AnimationController clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  /// تأثير اللمس.
  late final AnimationController burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  Offset tapped = Offset.zero;

  /// Recorded avatar poses, replayed instead of redrawn every frame.
  final frames = _AvatarFrames();

  void sync() {
    if (widget.moving &&
        LivingLayer.animate &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!clock.isAnimating) clock.repeat();
    } else {
      clock.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  @override
  void didUpdateWidget(LivingLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    sync();
  }

  @override
  void dispose() {
    clock.dispose();
    burst.dispose();
    frames.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) {
        setState(() => tapped = details.localPosition);
        burst.forward(from: 0);
      },
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _LivingPainter(
            clock,
            burst,
            tapped,
            widget.period,
            widget.look,
            widget.mood,
            frames,
          ),
        ),
      ),
    );
  }
}

/// The avatar changes only in discrete steps (breathing, blink, wave,
/// arm swing, shake, mood marks). Each distinct pose is recorded once.
class _AvatarFrames {
  AvatarLook? _look;
  String? _mood;
  final _pictures = <int, ui.Picture>{};

  void clear() => _pictures.clear();

  ui.Picture at(AvatarLook look, String? mood, double time, double px) {
    if (_look != look || _mood != mood) {
      _pictures.clear();
      _look = look;
      _mood = mood;
    }
    // Same expressions paintAvatar uses to pick the pose.
    final key =
        ((time / 0.75).floor().isOdd ? 1 : 0) |
        (time % 4 > 3.75 ? 2 : 0) |
        (time % 6 < 2.4 ? 4 : 0) |
        ((time * 4).floor().isOdd ? 8 : 0) |
        ((time * 8).floor().isOdd ? 16 : 0) |
        (((time * 2).floor() % 3) << 5);
    return _pictures[key] ??= _record(look, mood, time, px);
  }

  ui.Picture _record(AvatarLook look, String? mood, double time, double px) {
    final recorder = ui.PictureRecorder();
    paintAvatar(Canvas(recorder), Offset.zero, px, look, time, mood: mood);
    return recorder.endRecording();
  }
}

class _LivingPainter extends CustomPainter {
  _LivingPainter(
    this.clock,
    this.burst,
    this.tapped,
    this.period,
    this.look,
    this.mood,
    this.frames,
  ) : super(repaint: Listenable.merge([clock, burst]));

  final Animation<double> clock;
  final Animation<double> burst;
  final Offset tapped;
  final SceneTime period;
  final AvatarLook look;
  final String? mood;
  final _AvatarFrames frames;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    paintAmbient(canvas, size, t, period);
    const px = 4.0;
    // يقفز قليلًا عند لمس المشهد.
    final jump = burst.isAnimating
        ? (burst.value < 0.5 ? burst.value : 1 - burst.value) * 20
        : 0.0;
    canvas.save();
    canvas.translate(18, size.height - groundHeight - 26 * px + 3 - jump);
    canvas.drawPicture(frames.at(look, mood, t * 12, px));
    canvas.restore();
    if (burst.isAnimating) paintBurst(canvas, tapped, burst.value, period);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LivingPainter oldDelegate) =>
      oldDelegate.period != period ||
      oldDelegate.look != look ||
      oldDelegate.mood != mood ||
      oldDelegate.tapped != tapped;
}

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter(this.look);

  final AvatarLook look;

  @override
  void paint(Canvas canvas, Size size) =>
      paintAvatar(canvas, const Offset(0, 5), 5, look, 3);

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) => oldDelegate.look != look;
}
