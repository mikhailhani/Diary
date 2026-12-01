import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// يعيد مستطيل القص بنسب من 0 إلى 1.
class CropPage extends StatefulWidget {
  const CropPage({
    super.key,
    required this.path,
    required this.aspect,
    required this.initial,
  });

  final String path;
  final double aspect;
  final Rect initial;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  late Rect crop = widget.initial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('قص الصورة'),
        actions: [
          IconButton(
            tooltip: 'تطبيق',
            onPressed: () => Navigator.pop(context, crop),
            icon: const Icon(Icons.check, color: accent),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: widget.aspect,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(
                          File(widget.path),
                          fit: BoxFit.fill,
                          cacheWidth: 1200,
                        ),
                        CustomPaint(painter: _CropShade(crop)),
                      ],
                    ),
                  ),
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    const Text('الحدّان الأيسر والأيمن'),
                    RangeSlider(
                      values: RangeValues(crop.left, crop.right),
                      onChanged: (v) {
                        if (v.end - v.start < 0.1) return;
                        setState(() {
                          crop = Rect.fromLTRB(
                            v.start,
                            crop.top,
                            v.end,
                            crop.bottom,
                          );
                        });
                      },
                    ),
                    const Text('الأعلى (يسارًا) والأسفل (يمينًا)'),
                    RangeSlider(
                      values: RangeValues(crop.top, crop.bottom),
                      onChanged: (v) {
                        if (v.end - v.start < 0.1) return;
                        setState(() {
                          crop = Rect.fromLTRB(
                            crop.left,
                            v.start,
                            crop.right,
                            v.end,
                          );
                        });
                      },
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => crop = const Rect.fromLTRB(0, 0, 1, 1)),
                child: const Text('الصورة كاملة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CropShade extends CustomPainter {
  const _CropShade(this.crop);

  final Rect crop;

  @override
  void paint(Canvas canvas, Size size) {
    final kept = Rect.fromLTRB(
      crop.left * size.width,
      crop.top * size.height,
      crop.right * size.width,
      crop.bottom * size.height,
    );
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(kept);
    canvas.drawPath(outside, Paint()..color = const Color(0xB3000000));
    canvas.drawRect(
      kept,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CropShade oldDelegate) => oldDelegate.crop != crop;
}
