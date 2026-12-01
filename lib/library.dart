import 'package:material_ui/material_ui.dart';

import 'daily.dart';
import 'pixel_ui.dart';
import 'theme.dart';
import 'toolbars.dart';
import 'writing.dart';

/// مكتبة الإدراج: تعيد النص المختار أو null.
Future<String?> showLibrary(BuildContext context) {
  String quote(DailyMessage m) => '«${m.text}»\n— ${m.source}\n';
  // لكل قسم: قائمة من (العنوان الظاهر، النص المُدرج).
  final sections = <String, List<(String, String)>>{
    'قوالب': [for (final e in writingTemplates.entries) (e.key, e.value)],
    for (final group in promptGroups.entries)
      group.key: [for (final q in group.value) (q, '✦ $q\n')],
    'آيات': [for (final m in verses) ('${m.text}\n${m.source}', quote(m))],
    'أشعار': [for (final m in poems) ('${m.text}\n${m.source}', quote(m))],
    'زخارف': [
      for (final e in writingDecorations.entries)
        ('${e.key}   ${e.value.trim()}', e.value),
    ],
  };
  var chosen = sections.keys.first;
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: surface,
    isScrollControlled: true,
    shape: const PixelBorder(),
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'مكتبة الكتابة',
                  style: pixelText(24, color: firefly),
                ),
              ),
              ToolRow(
                children: [
                  for (final name in sections.keys)
                    ToolPill(
                      label: name,
                      selected: chosen == name,
                      onTap: () => setSheet(() => chosen = name),
                    ),
                ],
              ),
              Expanded(
                child: ListView(
                  key: ValueKey(chosen),
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final (title, text) in sections[chosen]!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: bg,
                          shape: const PixelBorder(),
                          child: InkWell(
                            onTap: () => Navigator.pop(context, text),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(title, style: pixelText(19)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
