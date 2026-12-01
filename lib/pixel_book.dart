import 'package:material_ui/material_ui.dart';

/// كتاب Pixel Art المستخدم في أيقونة التطبيق وداخل الواجهة.
class PixelBook extends StatelessWidget {
  const PixelBook({super.key, this.width = 96});

  final double width;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, width * _rows.length / _rows.first.length),
      painter: const _PixelBookPainter(),
    );
  }
}

const _rows = <String>[
  '.................oo.....',
  '..oooooo........orrooo..',
  '.oppppppooo..oooprrpppo.',
  'coppppppppsoosppprrpppoc',
  'copllllllpsoospllrrllpoc',
  'coppppppppsoosppprrpppoc',
  'copllllllpsoospllrrllpoc',
  'coppppppppsoosppprrpppoc',
  'copllllpppsoosppprrllpoc',
  'coppppppppsoosppprppppoc',
  'copllllllpsoospllllllpoc',
  'coppppppppsoosppppppppoc',
  'cooooooppssoossppooooooc',
  'cccccccooosoosoooccccccc',
  'dcccccccccoooocccccccccd',
  '.dddddddddddddddddddddd.',
];

const _colors = <String, Color>{
  'o': Color(0xFF2B1B45),
  'c': Color(0xFF8B63D1),
  'd': Color(0xFF5B3C99),
  'p': Color(0xFFF4ECD8),
  's': Color(0xFFCDBFA6),
  'l': Color(0xFFA89BC4),
  'r': Color(0xFFE879B9),
};

class _PixelBookPainter extends CustomPainter {
  const _PixelBookPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pixel = size.width / _rows.first.length;
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < _rows.length; y++) {
      for (var x = 0; x < _rows[y].length; x++) {
        final color = _colors[_rows[y][x]];
        if (color == null) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(x * pixel, y * pixel, pixel + 0.3, pixel + 0.3),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PixelBookPainter oldDelegate) => false;
}
