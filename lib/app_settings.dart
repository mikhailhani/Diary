import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pixel_ui.dart';
import 'theme.dart';

/// إعدادات التطبيق نفسه.
class AppSettings {
  static Future<void> _saveQueue = Future<void>.value();

  const AppSettings({
    this.scene = 0,
    this.animate = true,
    this.daily = 0,
    this.fontSize = 16,
    this.name = '',
  });

  /// 0 تلقائي، ثم صباح وظهر وغروب وليل.
  final int scene;
  final bool animate;

  /// 0 بالتناوب، 1 أفكار، 2 أسئلة، 3 إخفاء.
  final int daily;

  /// حجم خط المذكرات الجديدة.
  final int fontSize;

  /// الاسم في التحية.
  final String name;

  AppSettings copyWith({
    int? scene,
    bool? animate,
    int? daily,
    int? fontSize,
    String? name,
  }) => AppSettings(
    scene: scene ?? this.scene,
    animate: animate ?? this.animate,
    daily: daily ?? this.daily,
    fontSize: fontSize ?? this.fontSize,
    name: name ?? this.name,
  );

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      appSettings.value = AppSettings(
        scene: (p.getInt('app_scene') ?? 0).clamp(0, 4),
        animate: p.getBool('app_animate') ?? true,
        daily: (p.getInt('app_daily') ?? 0).clamp(0, 3),
        fontSize: (p.getInt('app_font_size') ?? 16).clamp(10, 40),
        name: p.getString('app_name') ?? '',
      );
    } catch (error) {
      debugPrint('Settings load failed: $error');
    }
  }

  Future<void> save() async {
    appSettings.value = this;
    _saveQueue = _saveQueue.then((_) async {
      try {
        final p = await SharedPreferences.getInstance();
        await Future.wait([
          p.setInt('app_scene', scene),
          p.setBool('app_animate', animate),
          p.setInt('app_daily', daily),
          p.setInt('app_font_size', fontSize),
          p.setString('app_name', name),
        ]);
      } catch (error) {
        debugPrint('Settings save failed: $error');
      }
    });
    await _saveQueue;
  }
}

/// القيمة الحالية، وتتابعها الشاشات.
final appSettings = ValueNotifier<AppSettings>(const AppSettings());

class AppSettingsPage extends StatefulWidget {
  const AppSettingsPage({super.key, required this.onCharacter});

  final VoidCallback onCharacter;

  @override
  State<AppSettingsPage> createState() => _AppSettingsPageState();
}

class _AppSettingsPageState extends State<AppSettingsPage> {
  late final name = TextEditingController(text: appSettings.value.name);

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void update(AppSettings next) {
    next.save();
    setState(() {});
  }

  Widget title(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: Text(text, style: pixelText(22, color: accent)),
  );

  Widget choices(List<(int, String)> items, int chosen, ValueChanged<int> pick) {
    return Wrap(
      spacing: 8,
      children: [
        for (final (value, label) in items)
          ChoiceChip(
            label: Text(label),
            selected: chosen == value,
            onSelected: (_) => pick(value),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = appSettings.value;
    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات التطبيق')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title('اسمك في التحية'),
            TextField(
              controller: name,
              maxLength: 20,
              onChanged: (v) => update(appSettings.value.copyWith(name: v)),
              decoration: const InputDecoration(hintText: 'اختياري'),
            ),
            title('مشهد الواجهة'),
            choices(
              const [
                (0, 'حسب الوقت'),
                (1, 'صباح'),
                (2, 'ظهر'),
                (3, 'غروب'),
                (4, 'ليل'),
              ],
              s.scene,
              (v) => update(s.copyWith(scene: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('الحركة والرسوم المتحركة'),
              value: s.animate,
              onChanged: (v) => update(s.copyWith(animate: v)),
            ),
            title('رسالة اليوم'),
            choices(
              const [
                (0, 'أفكار وأسئلة'),
                (1, 'أفكار'),
                (2, 'أسئلة'),
                (3, 'إخفاء'),
              ],
              s.daily,
              (v) => update(s.copyWith(daily: v)),
            ),
            title('حجم خط المذكرات الجديدة'),
            choices(
              const [(14, 'صغير'), (16, 'عادي'), (20, 'كبير'), (24, 'كبير جدًا')],
              s.fontSize,
              (v) => update(s.copyWith(fontSize: v)),
            ),
            title('الشخصية'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.face, color: firefly),
              title: const Text('شكل الشخصية وكلام الفقاعة'),
              onTap: widget.onCharacter,
            ),
            title('حفظ مذكراتك'),
            const Text(
              'مذكراتك محفوظة داخل الهاتف فقط. لنسخها إلى الحاسوب شغّل:\n'
              'bash diary_backup.sh\n'
              'ولا تحذف التطبيق قبل أخذ نسخة.',
            ),
            const PixelDivider(height: 40),
            Text(
              'مذكراتي — صنع ميخائيل هاني؟',
              textAlign: TextAlign.center,
              style: pixelText(20, color: firefly),
            ),
          ],
        ),
      ),
    );
  }
}

