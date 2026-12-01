import 'package:material_ui/material_ui.dart';

import 'avatar.dart';
import 'pixel_ui.dart';
import 'theme.dart';

/// الإعدادات: كلام الفقاعة وشكل الشخصية وملابسها. كل تغيير يُحفظ مباشرة.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.look, required this.onChanged});

  final AvatarLook look;
  final ValueChanged<AvatarLook> onChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late AvatarLook look = widget.look;
  late final bubble = TextEditingController(text: widget.look.bubble);

  @override
  void dispose() {
    bubble.dispose();
    super.dispose();
  }

  void update(AvatarLook next) {
    setState(() => look = next);
    widget.onChanged(next);
    next.save();
  }

  Widget title(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: Text(text, style: pixelText(22, color: accent)),
  );

  Widget choices(List<String> names, int chosen, ValueChanged<int> pick) {
    return Wrap(
      spacing: 8,
      children: [
        for (var i = 0; i < names.length; i++)
          ChoiceChip(
            label: Text(names[i]),
            selected: chosen == i,
            onSelected: (_) => pick(i),
          ),
      ],
    );
  }

  Widget colors(List<Color> list, int chosen, ValueChanged<int> pick) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < list.length; i++)
          GestureDetector(
            onTap: () => pick(i),
            child: Container(
              width: 44,
              height: 44,
              decoration: pixelBox(
                color: list[i],
                border: i == chosen ? firefly : moss,
                width: i == chosen ? 4 : 2,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الشخصية')),
      body: Column(
        children: [
          // المعاينة ثابتة في الأعلى أثناء التعديل.
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(8),
            decoration: pixelBox(color: moss.withValues(alpha: 0.35)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              textDirection: TextDirection.ltr,
              children: [
                AvatarPreview(look: look),
                if (look.bubble.trim().isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Flexible(child: SpeechBubble(text: look.bubble)),
                ],
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'اجعلها تشبهك',
                    textAlign: TextAlign.center,
                    style: pixelText(24, color: firefly),
                  ),
                  title('كلام الفقاعة'),
                  TextField(
                    key: const ValueKey('bubble-field'),
                    controller: bubble,
                    maxLength: 60,
                    onChanged: (value) =>
                        update(look.copyWith(bubble: value)),
                    decoration: const InputDecoration(
                      hintText: 'اتركه فارغًا لإخفاء الفقاعة',
                    ),
                  ),
                  title('الملابس'),
                  choices(
                    outfits,
                    look.outfit,
                    (i) => update(look.copyWith(outfit: i)),
                  ),
                  title('لون الملابس'),
                  colors(
                    shirtColors,
                    look.shirt,
                    (i) => update(look.copyWith(shirt: i)),
                  ),
                  title('لون البنطلون'),
                  colors(
                    pantsColors,
                    look.pants,
                    (i) => update(look.copyWith(pants: i)),
                  ),
                  title('الوجه'),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('نظارة'),
                        selected: look.glasses,
                        onSelected: (v) => update(look.copyWith(glasses: v)),
                      ),
                      FilterChip(
                        label: const Text('لحية'),
                        selected: look.beard,
                        onSelected: (v) => update(look.copyWith(beard: v)),
                      ),
                    ],
                  ),
                  title('لون البشرة'),
                  colors(
                    skinColors,
                    look.skin,
                    (i) => update(look.copyWith(skin: i)),
                  ),
                  title('الشعر'),
                  choices(
                    hairStyles,
                    look.hair,
                    (i) => update(look.copyWith(hair: i)),
                  ),
                  title('لون الشعر'),
                  colors(
                    hairColors,
                    look.hairColor,
                    (i) => update(look.copyWith(hairColor: i)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
