import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'pixel_icons.dart';
import 'pixel_ui.dart';
import 'theme.dart';

enum EditorMode { write, arrange, draw }

class ToolButton extends StatelessWidget {
  const ToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      iconSize: 24,
      icon: pixelIconFor(icon),
      color: selected ? bg : ink,
      style: IconButton.styleFrom(
        minimumSize: const Size(52, 52),
        tapTargetSize: MaterialTapTargetSize.padded,
        backgroundColor: selected ? accent : Colors.transparent,
        shape: PixelBorder(
          step: 3,
          side: selected
              ? const BorderSide(color: firefly, width: 2)
              : BorderSide.none,
        ),
      ),
    );
  }
}

/// زر مكعب باسم، لأقسام شريط الكتابة.
class ToolPill extends StatelessWidget {
  const ToolPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? bg : ink;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      child: Material(
        color: selected ? accent : bg,
        shape: PixelBorder(
          step: 3,
          side: BorderSide(color: selected ? firefly : moss, width: 2),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  pixelIconFor(icon!, size: 24, color: color),
                  const SizedBox(width: 6),
                ],
                Text(label, style: pixelText(17, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// صف أدوات يمكن تمريره أفقيًا على الشاشات الضيقة.
class ToolRow extends StatelessWidget {
  const ToolRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: children),
      ),
    );
  }
}

class ColorDot extends StatelessWidget {
  const ColorDot({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(
              color: selected ? accent : Colors.white24,
              width: selected ? 3 : 1,
            ),
          ),
        ),
      ),
    );
  }
}

class ModeBar extends StatelessWidget {
  const ModeBar({super.key, required this.mode, required this.onChanged});

  final EditorMode mode;
  final ValueChanged<EditorMode> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget item(EditorMode value, IconData icon, String label) {
      final color = value == mode ? accent : muted;
      return Expanded(
        child: InkWell(
          key: ValueKey('mode-${value.name}'),
          onTap: () => onChanged(value),
          child: Container(
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: value == mode
                ? pixelBox(color: moss.withValues(alpha: 0.35))
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                pixelIconFor(icon, size: 24, color: color),
                Text(label, style: pixelText(15, color: color)),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        item(EditorMode.write, Icons.text_fields, 'كتابة'),
        item(EditorMode.arrange, Icons.open_with, 'ترتيب'),
        item(EditorMode.draw, Icons.brush, 'رسم'),
      ],
    );
  }
}

class DrawToolbar extends StatelessWidget {
  const DrawToolbar({
    super.key,
    required this.tool,
    required this.color,
    required this.size,
    required this.canUndo,
    required this.canRedo,
    required this.onTool,
    required this.onColor,
    required this.onSize,
    required this.onUndo,
    required this.onRedo,
    required this.onClear,
    required this.onExtend,
  });

  final DrawTool tool;
  final Color color;
  final double size;
  final bool canUndo;
  final bool canRedo;
  final ValueChanged<DrawTool> onTool;
  final ValueChanged<Color> onColor;
  final ValueChanged<double> onSize;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onClear;
  final VoidCallback onExtend;

  static const _tools = <DrawTool, (IconData, String)>{
    DrawTool.pen: (Icons.edit, 'قلم'),
    DrawTool.marker: (Icons.border_color, 'قلم تظليل'),
    DrawTool.eraser: (Icons.auto_fix_normal, 'ممحاة'),
    DrawTool.line: (Icons.horizontal_rule, 'خط'),
    DrawTool.arrow: (Icons.north_east, 'سهم'),
    DrawTool.rectangle: (Icons.crop_square, 'مستطيل'),
    DrawTool.ellipse: (Icons.circle_outlined, 'دائرة'),
    DrawTool.hand: (Icons.pan_tool_outlined, 'تمرير الصفحة'),
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ToolRow(
          children: [
            ToolButton(
              icon: Icons.undo,
              label: 'تراجع',
              onPressed: canUndo ? onUndo : null,
            ),
            ToolButton(
              icon: Icons.redo,
              label: 'إعادة',
              onPressed: canRedo ? onRedo : null,
            ),
            for (final item in _tools.entries)
              ToolButton(
                icon: item.value.$1,
                label: item.value.$2,
                selected: tool == item.key,
                onPressed: () => onTool(item.key),
              ),
            ToolButton(
              icon: Icons.delete_sweep_outlined,
              label: 'مسح كل الرسم',
              onPressed: onClear,
            ),
            ToolButton(
              icon: Icons.expand,
              label: 'إطالة الصفحة',
              onPressed: onExtend,
            ),
          ],
        ),
        if (tool != DrawTool.hand) ...[
          if (tool != DrawTool.eraser)
            ToolRow(
              children: [
                for (final c in palette)
                  ColorDot(
                    color: c,
                    selected: c == color,
                    onTap: () => onColor(c),
                  ),
              ],
            ),
          SizedBox(
            height: 40,
            child: Slider(
              min: 1,
              max: 40,
              value: size.clamp(1, 40),
              label: 'السمك',
              onChanged: onSize,
            ),
          ),
        ],
      ],
    );
  }
}
