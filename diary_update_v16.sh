#!/usr/bin/env bash
# Diary update v16: سلاسة الكتابة وتحسين الحفظ والرسائل اليومية
set -o pipefail

VERSION=16
PROJECT="$HOME/Learning/Diary/diary"
REPORT="../update-v${VERSION}-report.txt"
BACKUP="../diary-before-v${VERSION}-$(date +%F-%H%M%S).tar.gz"

cd "$PROJECT" || { echo "Project not found: $PROJECT"; exit 1; }
grep -q '^name: diary' pubspec.yaml || { echo "This is not the diary project"; exit 1; }
[ -f "../update-v15-report.txt" ] || {
  echo "Previous-version check failed: ../update-v15-report.txt is missing."
  echo "Run diary_update_v15.sh successfully before this update."
  exit 1
}

restore() {
  local failed_at="$1"
  echo "Restoring the previous code..."
  rm -rf lib test android/app/src/main
  if tar -xzf "$BACKUP"; then
    flutter pub get --offline || echo "Offline dependency restore failed."
    echo "FAILED at: $failed_at (previous code restored). Send $REPORT"
  else
    echo "CRITICAL: automatic restore failed. Keep the backup: $BACKUP"
    echo "FAILED at: $failed_at. Send $REPORT"
  fi
}

write_files() {
  mkdir -p lib test
  mkdir -p 'android/app/src/main/res/drawable'
  cat > 'android/app/src/main/res/drawable/launch_background.xml' <<'DIARY_EOF'
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item>
        <shape android:shape="rectangle">
            <solid android:color="#0B130E" />
        </shape>
    </item>
    <item
        android:drawable="@drawable/launch_book"
        android:gravity="center" />
</layer-list>

DIARY_EOF
  mkdir -p 'android/app/src/main/res/drawable'
  cat > 'android/app/src/main/res/drawable/launch_book.xml' <<'DIARY_EOF'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="96dp"
    android:height="96dp"
    android:viewportWidth="64"
    android:viewportHeight="64">
    <path android:fillColor="#3F6B40" android:pathData="M7,8h24v48H7z" />
    <path android:fillColor="#9CCB6B" android:pathData="M31,8h26v48H31z" />
    <path android:fillColor="#EEF3E2" android:pathData="M11,12h16v39H11z" />
    <path android:fillColor="#EEF3E2" android:pathData="M35,12h18v39H35z" />
    <path android:fillColor="#F2D675" android:pathData="M28,8h5v48h-5z" />
    <path android:fillColor="#95AC98" android:pathData="M14,18h10v2H14zM14,24h10v2H14zM14,30h8v2h-8zM38,18h12v2H38zM38,24h12v2H38zM38,30h9v2h-9z" />
    <path android:fillColor="#3F6B40" android:pathData="M7,52h24v4H7zM31,52h26v4H31z" />
</vector>

DIARY_EOF
  mkdir -p 'android/app/src/main/res/values'
  cat > 'android/app/src/main/res/values/styles.xml' <<'DIARY_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Keep the forest-book splash visible until Flutter paints its first frame. -->
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
</resources>

DIARY_EOF
  mkdir -p 'android/app/src/main/res/values-night'
  cat > 'android/app/src/main/res/values-night/styles.xml' <<'DIARY_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Keep the forest-book splash visible until Flutter paints its first frame. -->
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
</resources>

DIARY_EOF
  cat > 'lib/app_settings.dart' <<'DIARY_EOF'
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

DIARY_EOF
  cat > 'lib/pixel_ui.dart' <<'DIARY_EOF'

import 'package:material_ui/material_ui.dart';

import 'daily.dart';
import 'theme.dart';

const pixelFont = 'PixelArabic';

/// نمط خط البيكسل الموحد في التطبيق.
TextStyle pixelText(double size, {Color color = ink}) => TextStyle(
  fontFamily: pixelFont,
  fontSize: size,
  height: 1.3,
  color: color,
  fontVariations: const [FontVariation('wght', 600)],
);

/// إطار بزوايا مدرّجة على طراز Pixel Art، يوحّد شكل التطبيق.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({
    super.side = const BorderSide(color: moss, width: 2),
    this.step = 4,
  });

  final double step;

  static final Paint _light = Paint()..color = const Color(0x22FFFFFF);
  static final Paint _shade = Paint()..color = const Color(0x55000000);

  Path _path(Rect r) {
    final s = step;
    return Path()
      ..moveTo(r.left + 2 * s, r.top)
      ..lineTo(r.right - 2 * s, r.top)
      ..lineTo(r.right - 2 * s, r.top + s)
      ..lineTo(r.right - s, r.top + s)
      ..lineTo(r.right - s, r.top + 2 * s)
      ..lineTo(r.right, r.top + 2 * s)
      ..lineTo(r.right, r.bottom - 2 * s)
      ..lineTo(r.right - s, r.bottom - 2 * s)
      ..lineTo(r.right - s, r.bottom - s)
      ..lineTo(r.right - 2 * s, r.bottom - s)
      ..lineTo(r.right - 2 * s, r.bottom)
      ..lineTo(r.left + 2 * s, r.bottom)
      ..lineTo(r.left + 2 * s, r.bottom - s)
      ..lineTo(r.left + s, r.bottom - s)
      ..lineTo(r.left + s, r.bottom - 2 * s)
      ..lineTo(r.left, r.bottom - 2 * s)
      ..lineTo(r.left, r.top + 2 * s)
      ..lineTo(r.left + s, r.top + 2 * s)
      ..lineTo(r.left + s, r.top + s)
      ..lineTo(r.left + 2 * s, r.top + s)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    // حافة مضيئة وظل سفلي يعطيان شكل المكعب.
    final box = rect.deflate(side.width);
    final s = 2 * step;
    if (box.width > 3 * s && box.height > 3 * s) {
      final light = _light;
      final shade = _shade;
      canvas
        ..drawRect(
          Rect.fromLTRB(box.left + s, box.top, box.right - s, box.top + 3),
          light,
        )
        ..drawRect(
          Rect.fromLTRB(box.left, box.top + s, box.left + 3, box.bottom - s),
          light,
        )
        ..drawRect(
          Rect.fromLTRB(
            box.left + s,
            box.bottom - 4,
            box.right - s,
            box.bottom,
          ),
          shade,
        )
        ..drawRect(
          Rect.fromLTRB(box.right - 3, box.top + s, box.right, box.bottom - s),
          shade,
        );
    }
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  PixelBorder copyWith({BorderSide? side}) =>
      PixelBorder(side: side ?? this.side, step: step);

  @override
  ShapeBorder scale(double t) =>
      PixelBorder(side: side.scale(t), step: step * t);

  @override
  bool operator ==(Object other) =>
      other is PixelBorder && other.side == side && other.step == step;

  @override
  int get hashCode => Object.hash(side, step);
}

ShapeDecoration pixelBox({
  Color color = surface,
  Color border = moss,
  double width = 2,
}) => ShapeDecoration(
  color: color,
  shape: PixelBorder(
    side: BorderSide(color: border, width: width),
  ),
);

/// خط فاصل من مربعات صغيرة.
class PixelDivider extends StatelessWidget {
  const PixelDivider({super.key, this.height = 24});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const RepaintBoundary(child: CustomPaint(painter: _DashPainter())),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = moss;
    for (var x = 0.0; x < size.width - 4; x += 10) {
      canvas.drawRect(Rect.fromLTWH(x, size.height / 2 - 2, 6, 4), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}

/// رسالة اليوم داخل بطاقة التحية.
class DailyMessageBox extends StatelessWidget {
  const DailyMessageBox({super.key, required this.date, this.mode = 0});

  final int mode;

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final message = messageOf(date, mode);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: pixelBox(
        color: bg.withValues(alpha: 0.78),
        border: firefly.withValues(alpha: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            showsQuestion(date, mode) ? 'سؤال اليوم' : 'فكرة اليوم',
            style: pixelText(18, color: firefly),
          ),
          Text(
            message.text,
            textAlign: TextAlign.center,
            style: pixelText(20).copyWith(height: 1.6),
          ),
          Text(
            message.source,
            textAlign: TextAlign.end,
            style: pixelText(15, color: muted),
          ),
        ],
      ),
    );
  }
}

DIARY_EOF
  cat > 'lib/theme.dart' <<'DIARY_EOF'
import 'package:material_ui/material_ui.dart';

import 'pixel_ui.dart';

// ألوان غابة ليلية.
const bg = Color(0xFF0B130E);
const surface = Color(0xFF15241B);
const paper = Color(0xFF101D15);
const accent = Color(0xFF9CCB6B); // ورق الشجر
const moss = Color(0xFF3F6B40);
const firefly = Color(0xFFF2D675);
const muted = Color(0xFF95AC98);
const ink = Color(0xFFEEF3E2);

/// ألوان القلم والنص.
const palette = <Color>[
  ink,
  accent,
  Color(0xFF4FBF8B), // سرخس
  firefly,
  Color(0xFFE8995A), // أوراق الخريف
  Color(0xFFE0657A), // توت بري
  Color(0xFFD993C7), // زهرة
  Color(0xFFB69AE8), // بنفسجي
  Color(0xFF78C6E0), // جدول ماء
  Color(0xFFB58A62), // لحاء
  Color(0xFF000000),
];

ThemeData buildTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    // النصوص الأساسية تستخدم خط النظام لتشكيل عربي أوضح؛ البيكسل للعناوين والزخرفة.
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: 19),
      bodyMedium: TextStyle(fontSize: 18),
      bodySmall: TextStyle(fontSize: 15),
      labelLarge: TextStyle(fontSize: 17),
    ),
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(
      primary: accent,
      secondary: firefly,
      surface: surface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      elevation: 0,
      titleTextStyle: pixelText(24),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: const PixelBorder(),
      titleTextStyle: pixelText(24, color: firefly),
      contentTextStyle: pixelText(19),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      shape: const PixelBorder(),
      labelTextStyle: WidgetStatePropertyAll(pixelText(19)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: surface,
      contentTextStyle: pixelText(18),
      behavior: SnackBarBehavior.floating,
      shape: const PixelBorder(),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: surface,
      selectedColor: moss,
      shape: PixelBorder(step: 3),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: bg,
      shape: const PixelBorder(side: BorderSide(color: firefly, width: 2)),
      extendedTextStyle: pixelText(20, color: bg),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: const PixelBorder(side: BorderSide.none, step: 3),
        textStyle: pixelText(18),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

DIARY_EOF
  cat > 'lib/store.dart' <<'DIARY_EOF'
import 'dart:io';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// واجهة التخزين، لتستخدم الاختبارات نسخة في الذاكرة.
abstract class DiaryStore {
  /// يعيد رسالة تحذير إن وُجدت.
  Future<String?> init();

  /// قائمة المذكرات الأحدث أولًا، دون الصور والرسومات.
  Future<List<DiaryEntry>> list();
  Future<DiaryEntry?> load(String id);
  Future<void> save(DiaryEntry entry);
  Future<void> delete(String id);
  Future<DiaryImage> importImage(String sourcePath);
  Future<void> setPendingPick(String? entryId);
  String imagePath(String file);
}

class MemoryStore implements DiaryStore {
  final Map<String, DiaryEntry> _entries = {};

  @override
  Future<String?> init() async => null;

  @override
  Future<List<DiaryEntry>> list() async {
    final result = [for (final e in _entries.values) e.copy()];
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  @override
  Future<DiaryEntry?> load(String id) async => _entries[id]?.copy();

  @override
  Future<void> save(DiaryEntry entry) async {
    _entries[entry.id] = entry.copy();
  }

  @override
  Future<void> delete(String id) async {
    _entries.remove(id);
  }

  @override
  Future<DiaryImage> importImage(String sourcePath) async =>
      DiaryImage(id: newId(), file: sourcePath, aspect: 1);

  @override
  Future<void> setPendingPick(String? entryId) async {}

  @override
  String imagePath(String file) => file;
}

class SqliteStore implements DiaryStore {
  static const _legacyKey = 'diary_entries';
  static const _migratedKey = 'migrated_to_db_v1';
  static const _pendingKey = 'pending_image_entry';

  Database? _database;
  String _imageDir = '';
  Future<String?>? _ready;

  Database get _db => _database!;

  @override
  Future<String?> init() {
    return _ready ??= _openSafely();
  }

  Future<String?> _openSafely() async {
    try {
      return await _open();
    } catch (_) {
      _ready = null; // للسماح بإعادة المحاولة
      rethrow;
    }
  }

  Future<String?> _open() async {
    final support = await getApplicationSupportDirectory();
    _imageDir = '${support.path}/images';
    await Directory(_imageDir).create(recursive: true);

    _database ??= await openDatabase(
      '${await getDatabasesPath()}/diary.db',
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        // الإصدار 2: تنسيق أجزاء النص. المذكرات القديمة تبقى كما هي.
        final columns = await db.rawQuery('PRAGMA table_info(entries)');
        if (!columns.any((c) => c['name'] == 'spans')) {
          await db.execute('ALTER TABLE entries ADD COLUMN spans TEXT');
        }
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            mood TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            font_size REAL NOT NULL,
            bold INTEGER NOT NULL,
            align INTEGER NOT NULL,
            text_color INTEGER,
            page_height REAL NOT NULL,
            spans TEXT
          )''');
        await db.execute('''
          CREATE TABLE images (
            id TEXT PRIMARY KEY,
            entry_id TEXT NOT NULL REFERENCES entries(id) ON DELETE CASCADE,
            position INTEGER NOT NULL,
            file TEXT NOT NULL,
            aspect REAL NOT NULL,
            x REAL NOT NULL,
            y REAL NOT NULL,
            width REAL NOT NULL,
            angle REAL NOT NULL,
            front INTEGER NOT NULL,
            crop_l REAL NOT NULL,
            crop_t REAL NOT NULL,
            crop_r REAL NOT NULL,
            crop_b REAL NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE strokes (
            entry_id TEXT NOT NULL REFERENCES entries(id) ON DELETE CASCADE,
            position INTEGER NOT NULL,
            tool TEXT NOT NULL,
            color INTEGER NOT NULL,
            size REAL NOT NULL,
            points TEXT NOT NULL,
            PRIMARY KEY (entry_id, position)
          )''');
      },
    );

    final warning = await _migrateLegacy();
    try {
      await _recoverLostImages();
    } catch (_) {
      // استرجاع الصورة المفقودة اختياري ولا يمنع فتح التطبيق.
    }
    return warning;
  }

  /// ينقل مذكرات النسخة القديمة مرة واحدة، ولا يحذف الأصل.
  Future<String?> _migrateLegacy() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_migratedKey) ?? false) return null;
    final raw = prefs.getString(_legacyKey);
    if (raw == null) {
      await prefs.setBool(_migratedKey, true);
      return null;
    }
    try {
      final legacy = parseLegacyEntries(raw);
      await _db.transaction((txn) async {
        for (final entry in legacy.entries) {
          await txn.insert(
            'entries',
            entry.toRow(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      });
      await prefs.setBool(_migratedKey, true);
      if (legacy.skipped > 0) {
        return 'تعذرت قراءة ${legacy.skipped} من المذكرات القديمة، '
            'وبياناتها الأصلية ما زالت محفوظة.';
      }
      return null;
    } catch (_) {
      return 'تعذر نقل المذكرات القديمة. بياناتها محفوظة ولم تُمسح.';
    }
  }

  /// قد يغلق أندرويد التطبيق أثناء فتح المعرض، فنستعيد الصور المختارة.
  Future<void> _recoverLostImages() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getString(_pendingKey);
    if (pending == null) return;
    final lost = await ImagePicker().retrieveLostData();
    final files = lost.files;
    if (files != null) {
      final entry = await load(pending);
      if (entry != null) {
        for (final file in files) {
          entry.images.add(await importImage(file.path));
        }
        await save(entry);
      }
    }
    await prefs.remove(_pendingKey);
  }

  @override
  Future<List<DiaryEntry>> list() async {
    final rows = await _db.query('entries', orderBy: 'created_at DESC');
    return [for (final row in rows) DiaryEntry.fromRow(row)];
  }

  @override
  Future<DiaryEntry?> load(String id) async {
    final rows = await _db.query('entries', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final images = await _db.query(
      'images',
      where: 'entry_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
    final strokes = await _db.query(
      'strokes',
      where: 'entry_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
    return DiaryEntry.fromRow(
      rows.first,
      images: [for (final row in images) DiaryImage.fromRow(row)],
      strokes: [for (final row in strokes) Stroke.fromRow(row)],
    );
  }

  Future<Set<String>> _filesOf(String entryId) async {
    final rows = await _db.query(
      'images',
      columns: ['file'],
      where: 'entry_id = ?',
      whereArgs: [entryId],
    );
    return {for (final row in rows) row['file'] as String};
  }

  bool _sameRows(
    List<Map<String, Object?>> left,
    List<Map<String, Object?>> right,
  ) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i].length != right[i].length) return false;
      for (final key in left[i].keys) {
        if (left[i][key] != right[i][key]) return false;
      }
    }
    return true;
  }

  @override
  Future<void> save(DiaryEntry entry) async {
    final oldFiles = await _filesOf(entry.id);
    final oldImages = await _db.query(
      'images',
      where: 'entry_id = ?',
      whereArgs: [entry.id],
      orderBy: 'position',
    );
    final oldStrokes = await _db.query(
      'strokes',
      where: 'entry_id = ?',
      whereArgs: [entry.id],
      orderBy: 'position',
    );
    final nextImages = [
      for (var i = 0; i < entry.images.length; i++)
        entry.images[i].toRow(entry.id, i),
    ];
    final nextStrokes = [
      for (var i = 0; i < entry.strokes.length; i++)
        entry.strokes[i].toRow(entry.id, i),
    ];
    final imagesChanged = !_sameRows(oldImages, nextImages);
    final strokesChanged = !_sameRows(oldStrokes, nextStrokes);

    // حفظ النص وحده لا يعيد كتابة الصور والرسومات بلا داعٍ.
    await _db.transaction((txn) async {
      final changed = await txn.update(
        'entries',
        entry.toRow(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      if (changed == 0) await txn.insert('entries', entry.toRow());

      if (imagesChanged) {
        await txn.delete('images', where: 'entry_id = ?', whereArgs: [entry.id]);
        final batch = txn.batch();
        for (final row in nextImages) {
          batch.insert('images', row);
        }
        await batch.commit(noResult: true);
      }
      if (strokesChanged) {
        await txn.delete('strokes', where: 'entry_id = ?', whereArgs: [entry.id]);
        final batch = txn.batch();
        for (final row in nextStrokes) {
          batch.insert('strokes', row);
        }
        await batch.commit(noResult: true);
      }
    });
    final kept = {for (final image in entry.images) image.file};
    await _deleteFiles(oldFiles.difference(kept));
  }

  @override
  Future<void> delete(String id) async {
    final files = await _filesOf(id);
    await _db.delete('entries', where: 'id = ?', whereArgs: [id]);
    await _deleteFiles(files);
  }

  Future<void> _deleteFiles(Set<String> files) async {
    for (final name in files) {
      try {
        await File(imagePath(name)).delete();
      } on FileSystemException {
        // الملف غير موجود أصلًا.
      }
    }
  }

  /// ينسخ الصورة الأصلية كما هي (دون ضغط) إلى مساحة التطبيق.
  @override
  Future<DiaryImage> importImage(String sourcePath) async {
    final source = File(sourcePath);
    // نفك نسخة صغيرة فقط لمعرفة نسبة الأبعاد.
    final codec = await ui.instantiateImageCodec(
      await source.readAsBytes(),
      targetWidth: 120,
    );
    final frame = await codec.getNextFrame();
    final aspect = frame.image.width / frame.image.height;
    frame.image.dispose();
    codec.dispose();

    final name = sourcePath.split('/').last;
    final dot = name.lastIndexOf('.');
    final extension = dot < 0 ? '.jpg' : name.substring(dot);
    final id = newId();
    final file = '$id$extension';
    await source.copy(imagePath(file));
    return DiaryImage(
      id: id,
      file: file,
      aspect: aspect,
      width: aspect < 1 ? 180 : 240,
    );
  }

  @override
  Future<void> setPendingPick(String? entryId) async {
    final prefs = await SharedPreferences.getInstance();
    if (entryId == null) {
      await prefs.remove(_pendingKey);
    } else {
      await prefs.setString(_pendingKey, entryId);
    }
  }

  @override
  String imagePath(String file) => '$_imageDir/$file';
}

DIARY_EOF
  cat > 'lib/editor_page.dart' <<'DIARY_EOF'
import 'dart:async';
import 'dart:math' as math;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';
import 'avatar.dart';
import 'canvas_widgets.dart';
import 'daily.dart';
import 'crop_page.dart';
import 'forest.dart';
import 'library.dart';
import 'models.dart';
import 'pixel_ui.dart';
import 'store.dart';
import 'text_marks.dart';
import 'theme.dart';
import 'toolbars.dart';
import 'writing.dart';

enum _Handle { resize, rotate }

class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    required this.store,
    required this.entry,
    required this.isNew,
  });

  final DiaryStore store;
  final DiaryEntry entry;
  final bool isNew;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final DiaryEntry draft = widget.entry.copy();
  late final TextEditingController titleController = TextEditingController(
    text: draft.title,
  );
  late final RichDiaryController contentController = RichDiaryController(
    text: draft.content,
    styles: draft.spans,
  );
  bool highlighting = false;
  final undoController = UndoHistoryController();

  /// القسم المفتوح في شريط الكتابة: تنسيق، ألوان، إدراج.
  int panel = 0;
  AvatarLook look = const AvatarLook();
  final contentFocus = FocusNode();
  final pageKey = GlobalKey();
  final areaKey = GlobalKey();

  // الحفظ التلقائي
  late bool persisted = !widget.isNew;
  bool dirty = false;
  bool closing = false;
  Timer? saveTimer;
  Future<void> queue = Future.value();
  final status = ValueNotifier<String>('');
  late final AppLifecycleListener lifecycle;

  EditorMode mode = EditorMode.write;

  // الصور
  String? selectedId;
  bool picking = false;
  final Map<int, Offset> imagePointers = {};
  String? movingId;
  DiaryImage? moveStart;
  List<Offset> moveStartPoints = [];
  int? handlePointer;
  DiaryImage? handleStart;
  Offset handleStartPoint = Offset.zero;

  // الرسم
  DrawTool tool = DrawTool.pen;
  Color penColor = accent;
  final Map<DrawTool, double> sizes = {
    DrawTool.pen: 3,
    DrawTool.marker: 16,
    DrawTool.eraser: 20,
  };
  final List<List<Stroke>> undoStack = [];
  final List<List<Stroke>> redoStack = [];
  final inkTick = ValueNotifier<int>(0);
  int? drawPointer;
  List<Offset> activePoints = [];

  double get toolSize => sizes[tool] ?? sizes[DrawTool.pen]!;

  @override
  void initState() {
    super.initState();
    AvatarLook.load().then((value) {
      if (mounted) setState(() => look = value);
    });
    lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed && !closing) {
          flush();
        }
      },
    );
  }

  @override
  void dispose() {
    saveTimer?.cancel();
    lifecycle.dispose();
    titleController.dispose();
    contentController.dispose();
    contentFocus.dispose();
    undoController.dispose();
    status.dispose();
    inkTick.dispose();
    super.dispose();
  }

  // ---------------- الحفظ ----------------

  void changed() {
    dirty = true;
    // يحفظ كل أقل من ثانية حتى أثناء الكتابة المتواصلة.
    saveTimer?.cancel();
    saveTimer = Timer(const Duration(milliseconds: 800), () {
      saveTimer = null;
      flush();
    });
  }

  /// عمليات الحفظ تتم بالترتيب، واحدة بعد الأخرى.
  Future<bool> flush({bool force = false}) {
    final result = queue.then((_) => write(force));
    queue = result.then((_) {});
    return result;
  }

  Future<bool> write(bool force) async {
    if (!dirty && !force) return true;
    if (!force && !persisted && draft.isEmpty) return true;
    if (dirty) draft.updatedAt = DateTime.now();
    dirty = false;
    draft.spans = contentController.styles;
    try {
      await widget.store.save(draft.copy());
      persisted = true;
      if (mounted) status.value = 'تم الحفظ';
      return true;
    } catch (error) {
      debugPrint('Diary save failed: $error');
      dirty = true;
      if (mounted) status.value = 'تعذر الحفظ!';
      return false;
    }
  }

  Future<void> close() async {
    if (closing || picking) return;
    closing = true;
    FocusScope.of(context).unfocus();
    finishStroke();
    saveTimer?.cancel();
    saveTimer = null;
    var ok = true;
    if (widget.isNew && draft.isEmpty) {
      await queue;
      if (persisted) {
        try {
          await widget.store.delete(draft.id);
        } catch (error) {
          debugPrint('Diary cleanup failed: $error');
        }
      }
    } else {
      ok = await flush();
    }
    if (!mounted) return;
    if (!ok) {
      final leave = await confirm(
        'تعذر حفظ المذكرة',
        'إذا خرجت الآن ستفقد آخر التغييرات.',
        'الخروج دون حفظ',
      );
      if (!leave || !mounted) {
        closing = false;
        return;
      }
    }
    Navigator.pop(context);
  }

  Future<bool> confirm(String title, String message, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surface,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              action,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------------- مساعدات الصفحة ----------------

  Offset toPage(Offset global) {
    final box = pageKey.currentContext!.findRenderObject() as RenderBox;
    return box.globalToLocal(global);
  }

  double get neededHeight {
    var height = math.max(minimumPageHeight, draft.pageHeight);
    for (final image in draft.images) {
      height = math.max(height, image.y + image.boundsHeight / 2 + 120);
    }
    for (final stroke in draft.strokes) {
      if (stroke.tool != DrawTool.eraser) {
        height = math.max(height, stroke.bottom + 120);
      }
    }
    return height;
  }

  void extendPage() {
    final box = pageKey.currentContext!.findRenderObject() as RenderBox;
    setState(() => draft.pageHeight = box.size.height + 320);
    changed();
    showMessage('تمت إطالة الصفحة، مرّر لأسفل.');
  }

  void setMode(EditorMode value) {
    finishStroke();
    if (value != EditorMode.write) FocusScope.of(context).unfocus();
    setState(() {
      mode = value;
      selectedId = null;
    });
  }

  // ---------------- الصور ----------------

  DiaryImage? get selected {
    for (final image in draft.images) {
      if (image.id == selectedId) return image;
    }
    return null;
  }

  Future<void> addImages({DiaryImage? replace}) async {
    if (picking) return;
    picking = true;
    FocusScope.of(context).unfocus();
    try {
      if (!await flush(force: true)) return;
      await widget.store.setPendingPick(draft.id);
      final picker = ImagePicker();
      // دون maxWidth أو imageQuality حتى لا تُضغط الصورة.
      final List<XFile> files;
      if (replace == null) {
        files = await picker.pickMultiImage();
      } else {
        final file = await picker.pickImage(source: ImageSource.gallery);
        files = [?file];
      }
      var count = 0;
      for (final file in files) {
        try {
          final image = await widget.store.importImage(file.path);
          if (!mounted) return;
          setState(() {
            if (replace != null) {
              replace
                ..file = image.file
                ..aspect = image.aspect
                ..cropLeft = 0
                ..cropTop = 0
                ..cropRight = 1
                ..cropBottom = 1;
              selectedId = replace.id;
            } else {
              final area =
                  areaKey.currentContext!.findRenderObject() as RenderBox;
              final center = toPage(
                area.localToGlobal(area.size.center(Offset.zero)),
              );
              image.y = math.max(
                center.dy + count * 30,
                image.height / 2 + 12,
              );
              draft.images.add(image);
              selectedId = image.id;
            }
            mode = EditorMode.arrange;
          });
          count++;
          changed();
        } catch (error) {
          debugPrint('Image import failed: $error');
          if (mounted) showMessage('تعذرت إضافة إحدى الصور.');
        }
      }
      await flush();
    } catch (error) {
      debugPrint('Image pick failed: $error');
      if (mounted) showMessage('تعذر فتح المعرض.');
    } finally {
      try {
        await widget.store.setPendingPick(null);
      } finally {
        picking = false;
      }
    }
  }

  void imageDown(DiaryImage image, PointerDownEvent event) {
    if (movingId != null && movingId != image.id) return;
    movingId = image.id;
    imagePointers[event.pointer] = toPage(event.position);
    rebaseline(image);
    setState(() => selectedId = image.id);
  }

  void rebaseline(DiaryImage image) {
    moveStart = image.copy();
    moveStartPoints = imagePointers.values.toList();
  }

  /// إصبع واحد للتحريك، وإصبعان للتكبير والتدوير.
  void imageMove(DiaryImage image, PointerMoveEvent event) {
    if (!imagePointers.containsKey(event.pointer) || moveStart == null) return;
    imagePointers[event.pointer] = toPage(event.position);
    final now = imagePointers.values.toList();
    final start = moveStart!;
    final before = moveStartPoints;
    var delta = now[0] - before[0];
    var width = start.width;
    var angle = start.angle;
    if (now.length >= 2 && before.length >= 2) {
      final oldLine = before[1] - before[0];
      final newLine = now[1] - now[0];
      delta = (now[0] + now[1]) / 2 - (before[0] + before[1]) / 2;
      if (oldLine.distance > 1) {
        width = start.width * newLine.distance / oldLine.distance;
        angle = start.angle + newLine.direction - oldLine.direction;
      }
    }
    setState(() {
      image.x = (start.x + delta.dx).clamp(0.0, pageWidth);
      image.y = math.max(0.0, start.y + delta.dy);
      image.width = width.clamp(40.0, 720.0);
      image.angle = angle;
    });
    changed();
  }

  void imageUp(DiaryImage image, PointerEvent event) {
    if (imagePointers.remove(event.pointer) == null) return;
    if (imagePointers.isEmpty) {
      movingId = null;
      moveStart = null;
    } else {
      rebaseline(image);
    }
  }

  void handleMove(DiaryImage image, _Handle handle, PointerMoveEvent event) {
    final start = handleStart;
    if (event.pointer != handlePointer || start == null) return;
    final center = Offset(start.x, start.y);
    final before = handleStartPoint - center;
    final now = toPage(event.position) - center;
    if (before.distance < 1) return;
    setState(() {
      if (handle == _Handle.resize) {
        image.width = (start.width * now.distance / before.distance).clamp(
          40.0,
          720.0,
        );
      } else {
        image.angle = start.angle + now.direction - before.direction;
      }
    });
    changed();
  }

  void editImage(VoidCallback edit) {
    setState(edit);
    changed();
  }

  /// يبدّل ترتيب الصورة مع التالية لها في الطبقة نفسها.
  void moveLayer(DiaryImage image, int step) {
    final from = draft.images.indexOf(image);
    var to = from + step;
    while (to >= 0 &&
        to < draft.images.length &&
        draft.images[to].front != image.front) {
      to += step;
    }
    if (from < 0 || to < 0 || to >= draft.images.length) return;
    editImage(() {
      draft.images[from] = draft.images[to];
      draft.images[to] = image;
    });
  }

  Future<void> cropImage(DiaryImage image) async {
    final result = await Navigator.push<Rect>(
      context,
      MaterialPageRoute(
        builder: (_) => CropPage(
          path: widget.store.imagePath(image.file),
          aspect: image.aspect,
          initial: image.crop,
        ),
      ),
    );
    if (result == null || !mounted) return;
    editImage(() {
      image
        ..cropLeft = result.left
        ..cropTop = result.top
        ..cropRight = result.right
        ..cropBottom = result.bottom;
    });
  }

  Future<void> removeImage(DiaryImage image) async {
    if (!await confirm('حذف الصورة؟', 'ستُحذف من هذه المذكرة.', 'حذف')) return;
    if (!mounted) return;
    editImage(() {
      draft.images.remove(image);
      selectedId = null;
    });
  }

  // ---------------- الرسم ----------------

  Stroke? activeStroke() {
    if (activePoints.isEmpty) return null;
    return Stroke(
      tool: tool,
      color: penColor.toARGB32(),
      size: toolSize,
      points: activePoints,
    );
  }

  void drawDown(PointerDownEvent event) {
    if (drawPointer != null) return;
    drawPointer = event.pointer;
    activePoints = [event.localPosition];
    inkTick.value++;
  }

  void drawMove(PointerMoveEvent event) {
    if (event.pointer != drawPointer || activePoints.isEmpty) return;
    final point = event.localPosition;
    if (tool.isShape) {
      activePoints = [activePoints.first, point];
    } else if ((point - activePoints.last).distance >= 1.2) {
      activePoints.add(point);
    }
    inkTick.value++;
  }

  void drawUp(PointerEvent event) {
    if (event.pointer == drawPointer) finishStroke();
  }

  void finishStroke() {
    final stroke = activeStroke();
    drawPointer = null;
    activePoints = [];
    if (stroke == null || (tool.isShape && stroke.points.length < 2)) {
      inkTick.value++;
      return;
    }
    applyStrokes([...draft.strokes, stroke]);
  }

  void applyStrokes(List<Stroke> next) {
    setState(() {
      undoStack.add(draft.strokes);
      if (undoStack.length > 100) undoStack.removeAt(0);
      redoStack.clear();
      draft.strokes = next;
    });
    changed();
  }

  void undo() {
    if (undoStack.isEmpty) return;
    setState(() {
      redoStack.add(draft.strokes);
      draft.strokes = undoStack.removeLast();
    });
    changed();
  }

  void redo() {
    if (redoStack.isEmpty) return;
    setState(() {
      undoStack.add(draft.strokes);
      draft.strokes = redoStack.removeLast();
    });
    changed();
  }

  Future<void> clearDrawing() async {
    if (draft.strokes.isEmpty) return;
    if (!await confirm(
      'مسح كل الرسم؟',
      'يبقى النص والصور، ويمكنك التراجع.',
      'مسح',
    )) {
      return;
    }
    if (mounted) applyStrokes([]);
  }

  // ---------------- الواجهة ----------------

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${formatDate(draft.createdAt)}  •  '
                '${formatTime(draft.createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: pixelText(19, color: firefly),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([status, contentController]),
                builder: (context, child) => Text(
                  '${status.value.isEmpty ? 'حفظ تلقائي' : status.value}'
                  '  •  الكلمات: ${wordCount(contentController.text)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: muted),
                ),
              ),
            ],
          ),
          actions: [
            moodButton(),
            IconButton(
              key: const ValueKey('done'),
              tooltip: 'حفظ وإغلاق',
              onPressed: close,
              icon: const Icon(Icons.check, color: accent),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SizedBox(
                  key: areaKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        pageBanner(),
                        const SizedBox(height: 8),
                        // الإطار خارج الصفحة، فلا تتحرك عناصر المذكرة.
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: pixelBox(color: paper, width: 3),
                          child: FittedBox(
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                            child: SizedBox(width: pageWidth, child: page()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const PixelDivider(height: 8),
              Material(
                color: surface,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    toolbar(),
                    ModeBar(mode: mode, onChanged: setMode),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// رأس الصفحة: المشهد وشخصيتك بملامح مزاجك.
  Widget pageBanner() {
    final period = sceneFor(DateTime.now(), appSettings.value.scene);
    return Container(
      height: 130,
      foregroundDecoration: pixelBox(color: Colors.transparent, width: 3),
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: PixelBorder()),
        child: Stack(
          children: [
            Positioned.fill(child: ForestScene(period: period)),
            Positioned.fill(
              child: LivingLayer(
                period: period,
                look: look,
                mood: draft.mood,
                moving: appSettings.value.animate,
              ),
            ),
            Positioned(
              left: 96,
              right: 10,
              top: 8,
              child: Align(
                alignment: Alignment.topRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: pixelBox(color: bg.withValues(alpha: 0.72)),
                  child: Text(
                    draft.mood == null
                        ? 'صفحة من ذكرياتي'
                        : 'أشعر الآن: ${moodName(draft.mood!)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: pixelText(19),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget moodButton() {
    return PopupMenuButton<String>(
      tooltip: 'المزاج (اختياري)',
      color: surface,
      onSelected: (value) {
        setState(() => draft.mood = value.isEmpty ? null : value);
        changed();
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: '', child: Text('بدون تحديد')),
        for (final item in moods)
          PopupMenuItem(
            value: item,
            child: Row(
              children: [
                MoodFace(look: look, mood: item, pixel: 2.5),
                const SizedBox(width: 10),
                Text(moodName(item)),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: draft.mood == null
            ? const Icon(Icons.mood_outlined, color: accent)
            : MoodFace(look: look, mood: draft.mood, pixel: 2.5),
      ),
    );
  }

  Widget page() {
    final drawing = mode == EditorMode.draw && tool != DrawTool.hand;
    final image = selected;
    // أبعاد الصفحة الداخلية ثابتة، مع احترام تكبير النص الذي يختاره المستخدم.
    return Stack(
        key: pageKey,
        children: [
          Positioned.fill(
            key: const ValueKey('paper'),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (mode == EditorMode.write) {
                  contentFocus.requestFocus();
                } else if (mode == EditorMode.arrange) {
                  setState(() => selectedId = null);
                }
              },
              child: const CustomPaint(painter: PaperPainter()),
            ),
          ),
          for (final item in draft.images)
            if (!item.front) imageLayer(item),
          IgnorePointer(
            key: const ValueKey('text'),
            ignoring: mode != EditorMode.write,
            child: textLayer(),
          ),
          for (final item in draft.images)
            if (item.front) imageLayer(item),
          Positioned.fill(
            key: const ValueKey('ink'),
            child: IgnorePointer(
              ignoring: !drawing,
              child: claimTouches(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: drawDown,
                  onPointerMove: drawMove,
                  onPointerUp: drawUp,
                  onPointerCancel: drawUp,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: InkPainter(
                        strokes: draft.strokes,
                        activeStroke: activeStroke,
                        repaint: inkTick,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (mode == EditorMode.arrange && image != null) ...[
            handleWidget(image, _Handle.resize),
            handleWidget(image, _Handle.rotate),
          ],
        ],
    );
  }

  Widget textLayer() {
    final color = draft.textColor == null ? ink : Color(draft.textColor!);
    final align = const [
      TextAlign.start,
      TextAlign.center,
      TextAlign.end,
    ][draft.align.clamp(0, 2)];
    const plain = InputDecoration(
      filled: false,
      border: InputBorder.none,
      contentPadding: EdgeInsets.zero,
      isDense: true,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: pageWidth,
        minHeight: neededHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('title-field'),
              controller: titleController,
              maxLines: null,
              textAlign: align,
              textInputAction: TextInputAction.next,
              onChanged: (value) {
                draft.title = value;
                changed();
              },
              style: const TextStyle(
                fontSize: 22 * userFontScale,
                height: 1.25,
                fontWeight: FontWeight.bold,
                fontVariations: [FontVariation('wght', 800)],
                color: firefly,
              ),
              decoration: plain.copyWith(hintText: 'عنوان (اختياري)'),
            ),
            const PixelDivider(),
            TextField(
              key: const ValueKey('content-field'),
              controller: contentController,
              focusNode: contentFocus,
              undoController: undoController,
              minLines: 12,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              scrollPhysics: const NeverScrollableScrollPhysics(),
              scrollPadding: const EdgeInsets.all(60),
              // يسمح للسطر بأن يرتفع مع الخط الكبير.
              strutStyle: StrutStyle.disabled,
              textAlign: align,
              onChanged: (value) {
                draft.content = value;
                changed();
              },
              style: TextStyle(
                fontSize: draft.fontSize * userFontScale,
                // نفس تباعد الأسطر السابق تقريبًا حتى تبقى الرسومات بمكانها.
                height: 1.5,
                fontVariations: userWeight(draft.bold),
                color: color,
                fontWeight: draft.bold ? FontWeight.bold : FontWeight.normal,
              ),
              decoration: plain.copyWith(hintText: 'ماذا يدور في ذهنك اليوم؟'),
            ),
          ],
        ),
      ),
    );
  }

  Widget imageLayer(DiaryImage image) {
    final isSelected = mode == EditorMode.arrange && image.id == selectedId;
    final width = image.width;
    final height = image.height;
    return Positioned(
      key: ValueKey(image.id),
      left: image.x - image.boundsWidth / 2,
      top: image.y - image.boundsHeight / 2,
      width: image.boundsWidth,
      height: image.boundsHeight,
      child: IgnorePointer(
        ignoring: mode != EditorMode.arrange,
        child: OverflowBox(
          minWidth: width,
          maxWidth: width,
          minHeight: height,
          maxHeight: height,
          child: Transform.rotate(
            angle: image.angle,
            child: claimTouches(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => imageDown(image, e),
                onPointerMove: (e) => imageMove(image, e),
                onPointerUp: (e) => imageUp(image, e),
                onPointerCancel: (e) => imageUp(image, e),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: isSelected
                        ? Border.all(color: accent, width: 2)
                        : null,
                  ),
                  child: CroppedImage(
                    path: widget.store.imagePath(image.file),
                    image: image,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// مقبضا تغيير الحجم (الركن) والتدوير (أعلى الصورة).
  Widget handleWidget(DiaryImage image, _Handle handle) {
    final local = handle == _Handle.resize
        ? Offset(image.width / 2, image.height / 2)
        : Offset(0, -image.height / 2 - 28);
    final c = math.cos(image.angle);
    final s = math.sin(image.angle);
    final x =
        (image.x + local.dx * c - local.dy * s).clamp(18.0, pageWidth - 18);
    final y = math.max(18.0, image.y + local.dx * s + local.dy * c);
    return Positioned(
      key: ValueKey(handle),
      left: x - 18,
      top: y - 18,
      width: 36,
      height: 36,
      child: claimTouches(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            handlePointer = e.pointer;
            handleStart = image.copy();
            handleStartPoint = toPage(e.position);
          },
          onPointerMove: (e) => handleMove(image, handle, e),
          onPointerUp: (e) => handlePointer = null,
          onPointerCancel: (e) => handlePointer = null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
              border: Border.all(color: bg, width: 2),
            ),
            child: Icon(
              handle == _Handle.resize
                  ? Icons.open_in_full
                  : Icons.rotate_right,
              size: 18,
              color: bg,
            ),
          ),
        ),
      ),
    );
  }

  Widget toolbar() {
    switch (mode) {
      case EditorMode.write:
        return textToolbar();
      case EditorMode.arrange:
        return imageToolbar();
      case EditorMode.draw:
        return DrawToolbar(
          tool: tool,
          color: penColor,
          size: toolSize,
          canUndo: undoStack.isNotEmpty,
          canRedo: redoStack.isNotEmpty,
          onTool: (value) {
            finishStroke();
            setState(() => tool = value);
          },
          onColor: (value) => setState(() => penColor = value),
          onSize: (value) => setState(() {
            final key = sizes.containsKey(tool) ? tool : DrawTool.pen;
            sizes[key] = value;
          }),
          onUndo: undo,
          onRedo: redo,
          onClear: clearDrawing,
          onExtend: extendPage,
        );
    }
  }

  /// ينسّق الجزء المحدد فقط.
  void formatText(TextMark Function(TextMark mark) change) {
    final selecting = contentController.hasSelection;
    contentController.format(change);
    if (selecting) {
      draft.spans = contentController.styles;
      changed();
    }
  }

  void resizeText(double step) {
    formatText(
      (m) => m.withSize(
        ((m.size ?? draft.fontSize) + step).clamp(10.0, 40.0),
      ),
    );
  }

  /// يدرج نصًا بعد موضع المؤشر دون حذف أي كتابة.
  void insertText(String piece, {bool newLine = true}) {
    final text = contentController.text;
    final selection = contentController.selection;
    final at = selection.isValid ? selection.end : text.length;
    final before = text.substring(0, at);
    final add = newLine && before.isNotEmpty && !before.endsWith('\n')
        ? '\n$piece'
        : piece;
    contentController.value = TextEditingValue(
      text: '$before$add${text.substring(at)}',
      selection: TextSelection.collapsed(offset: at + add.length),
    );
    draft.content = contentController.text;
    draft.spans = contentController.styles;
    changed();
    contentFocus.requestFocus();
  }

  Future<void> openLibrary() async {
    final text = await showLibrary(context);
    if (text != null && mounted) insertText(text);
  }

  Widget textToolbar() {
    // TextFieldTapRegion يبقي التحديد عند الضغط على الأدوات.
    return TextFieldTapRegion(
      child: ListenableBuilder(
        listenable: contentController,
        builder: (context, child) {
          final mark = contentController.current;
          final isBold = mark.bold ?? draft.bold;
          final color = mark.color ?? draft.textColor ?? ink.toARGB32();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ToolRow(
                children: [
                  ToolButton(
                    icon: Icons.add_photo_alternate_outlined,
                    label: 'إضافة صورة',
                    onPressed: addImages,
                  ),
                  ValueListenableBuilder<UndoHistoryValue>(
                    valueListenable: undoController,
                    builder: (context, history, child) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ToolButton(
                          icon: Icons.undo,
                          label: 'تراجع عن الكتابة',
                          onPressed: history.canUndo
                              ? undoController.undo
                              : null,
                        ),
                        ToolButton(
                          icon: Icons.redo,
                          label: 'إعادة الكتابة',
                          onPressed: history.canRedo
                              ? undoController.redo
                              : null,
                        ),
                      ],
                    ),
                  ),
                  for (final (i, name) in const [
                    'تنسيق',
                    'ألوان',
                    'إدراج',
                  ].indexed)
                    ToolPill(
                      label: name,
                      selected: panel == i,
                      onTap: () => setState(() => panel = i),
                    ),
                ],
              ),
              ToolRow(
                key: ValueKey('panel-$panel'),
                children: [
                  if (panel == 0) ...[
                  ToolButton(
                    icon: Icons.text_decrease,
                    label: 'تصغير المحدد',
                    onPressed: () => resizeText(-2),
                  ),
                  Text('${(mark.size ?? draft.fontSize).round()}'),
                  ToolButton(
                    icon: Icons.text_increase,
                    label: 'تكبير المحدد',
                    onPressed: () => resizeText(2),
                  ),
                  ToolButton(
                    icon: Icons.format_bold,
                    label: 'خط عريض',
                    selected: isBold,
                    onPressed: () => formatText((m) => m.withBold(!isBold)),
                  ),
                  ToolButton(
                    icon: Icons.format_italic,
                    label: 'خط مائل',
                    selected: mark.italic,
                    onPressed: () =>
                        formatText((m) => m.withItalic(!mark.italic)),
                  ),
                  ToolButton(
                    icon: Icons.format_underlined,
                    label: 'تسطير',
                    selected: mark.underline,
                    onPressed: () =>
                        formatText((m) => m.withUnderline(!mark.underline)),
                  ),
                  ToolButton(
                    icon: Icons.border_color,
                    label: 'تظليل النص',
                    selected: highlighting,
                    onPressed: () =>
                        setState(() => highlighting = !highlighting),
                  ),
                  ToolButton(
                    icon: Icons.format_clear,
                    label: 'إزالة التنسيق',
                    onPressed: () => formatText((m) => TextMark.plain),
                  ),
                  ToolButton(
                    icon: const [
                      Icons.format_align_right,
                      Icons.format_align_center,
                      Icons.format_align_left,
                    ][draft.align.clamp(0, 2)],
                    label: 'محاذاة المذكرة كلها',
                    onPressed: () => editImage(
                      () => draft.align = (draft.align + 1) % 3,
                    ),
                  ),
                  ] else if (panel == 1) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      highlighting ? 'تظليل:' : 'اللون:',
                      style: const TextStyle(color: muted),
                    ),
                  ),
                  if (highlighting)
                    ToolButton(
                      icon: Icons.format_color_reset,
                      label: 'إزالة التظليل',
                      onPressed: () =>
                          formatText((m) => m.withHighlight(null)),
                    ),
                  for (final c in palette)
                    ColorDot(
                      color: c,
                      selected: highlighting
                          ? mark.highlight == c.toARGB32()
                          : color == c.toARGB32(),
                      onTap: () => formatText(
                        (m) => highlighting
                            ? m.withHighlight(c.toARGB32())
                            : m.withColor(c.toARGB32()),
                      ),
                    ),
                  ] else ...[
                    ToolPill(
                      icon: Icons.auto_stories,
                      label: 'المكتبة',
                      onTap: openLibrary,
                    ),
                    ToolPill(
                      icon: Icons.casino_outlined,
                      label: 'فاجئني',
                      onTap: () => insertText(
                        '✦ ${writingPrompts[math.Random().nextInt(writingPrompts.length)]}\n',
                      ),
                    ),
                    ToolPill(
                      icon: Icons.format_quote,
                      label: 'رسالة اليوم',
                      onTap: () {
                        final message = messageOf(
                          DateTime.now(),
                          appSettings.value.daily,
                        );
                        insertText(
                          '«${message.text}»\n— ${message.source}\n',
                        );
                      },
                    ),
                    ToolPill(
                      icon: Icons.check_box_outline_blank,
                      label: 'مهمة',
                      onTap: () => insertText('☐ '),
                    ),
                    ToolPill(
                      icon: Icons.calendar_today,
                      label: 'التاريخ',
                      onTap: () => insertText(
                        '${formatDate(DateTime.now())} — ',
                      ),
                    ),
                    ToolPill(
                      icon: Icons.circle,
                      label: 'نقطة',
                      onTap: () => insertText('• '),
                    ),
                    ToolPill(
                      icon: Icons.schedule,
                      label: 'الوقت',
                      onTap: () => insertText(
                        'الساعة ${formatTime(DateTime.now())} — ',
                      ),
                    ),
                    ToolPill(
                      icon: Icons.more_horiz,
                      label: 'فاصل',
                      onTap: () => insertText('✦ ✦ ✦\n'),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget imageToolbar() {
    final image = selected;
    return ToolRow(
      children: [
        ToolButton(
          icon: Icons.add_photo_alternate_outlined,
          label: 'إضافة صورة',
          onPressed: addImages,
        ),
        ToolButton(
          icon: Icons.expand,
          label: 'إطالة الصفحة',
          onPressed: extendPage,
        ),
        if (image == null)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('اضغط على صورة لتعديلها', style: TextStyle(color: muted)),
          )
        else ...[
          ToolButton(
            icon: Icons.crop,
            label: 'قص',
            onPressed: () => cropImage(image),
          ),
          ToolButton(
            icon: Icons.rotate_right,
            label: 'تدوير ربع دورة',
            onPressed: () => editImage(() => image.angle += math.pi / 2),
          ),
          ToolButton(
            icon: image.front ? Icons.flip_to_back : Icons.flip_to_front,
            label: image.front ? 'خلف النص' : 'أمام النص',
            onPressed: () => editImage(() => image.front = !image.front),
          ),
          ToolButton(
            icon: Icons.arrow_upward,
            label: 'طبقة للأعلى',
            onPressed: () => moveLayer(image, 1),
          ),
          ToolButton(
            icon: Icons.arrow_downward,
            label: 'طبقة للأسفل',
            onPressed: () => moveLayer(image, -1),
          ),
          ToolButton(
            icon: Icons.swap_horiz,
            label: 'استبدال',
            onPressed: () => addImages(replace: image),
          ),
          ToolButton(
            icon: Icons.delete_outline,
            label: 'حذف الصورة',
            onPressed: () => removeImage(image),
          ),
        ],
      ],
    );
  }
}

DIARY_EOF
  cat > 'test/text_marks_test.dart' <<'DIARY_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diary/text_marks.dart';

void main() {
  RichDiaryController redWorld() {
    final c = RichDiaryController(text: 'hello world');
    c.selection = const TextSelection(baseOffset: 6, extentOffset: 11);
    c.format((m) => m.withColor(0xFFFF0000));
    return c;
  }

  test('Formatting changes only the selected part and is saved', () {
    final c = redWorld();
    final marks = decodeMarks(c.styles, c.text.length);
    expect(marks[0], TextMark.plain);
    expect(marks[5], TextMark.plain);
    expect(marks[6].color, 0xFFFF0000);
    expect(marks[10].color, 0xFFFF0000);
  });

  test('Formatting moves with the text', () {
    final c = redWorld();
    c.value = const TextEditingValue(
      text: 'oh hello world',
      selection: TextSelection.collapsed(offset: 3),
    );
    var marks = decodeMarks(c.styles, c.text.length);
    expect(marks[8], TextMark.plain);
    expect(marks[9].color, 0xFFFF0000);

    c.value = const TextEditingValue(
      text: 'hello world',
      selection: TextSelection.collapsed(offset: 0),
    );
    marks = decodeMarks(c.styles, c.text.length);
    expect(marks[5], TextMark.plain);
    expect(marks[6].color, 0xFFFF0000);
  });

  test('Highlight survives serialization and can be removed without losing color', () {
    final c = RichDiaryController(text: 'hello');
    c.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
    c.format((m) => m.withColor(0xFFFF0000).withHighlight(0xFFFFFF00));
    var marks = decodeMarks(c.styles, c.text.length);
    expect(marks.every((m) => m.highlight == 0xFFFFFF00), isTrue);
    expect(marks.every((m) => m.color == 0xFFFF0000), isTrue);

    c.format((m) => m.withHighlight(null));
    marks = decodeMarks(c.styles, c.text.length);
    expect(marks.every((m) => m.highlight == null), isTrue);
    expect(marks.every((m) => m.color == 0xFFFF0000), isTrue);
  });

  test('Highlight selected without selection applies to subsequent typing', () {
    final c = RichDiaryController(text: 'ab');
    c.selection = const TextSelection.collapsed(offset: 2);
    c.format((m) => m.withHighlight(0xFFFFFF00));
    c.value = const TextEditingValue(
      text: 'abc',
      selection: TextSelection.collapsed(offset: 3),
    );
    final marks = decodeMarks(c.styles, 3);
    expect(marks[1].highlight, isNull);
    expect(marks[2].highlight, 0xFFFFFF00);
  });

  test('A style chosen without selection applies to new text only', () {
    final c = RichDiaryController(text: 'ab');
    c.selection = const TextSelection.collapsed(offset: 2);
    c.format((m) => m.withBold(true));
    c.value = const TextEditingValue(
      text: 'abc',
      selection: TextSelection.collapsed(offset: 3),
    );
    final marks = decodeMarks(c.styles, 3);
    expect(marks[1], TextMark.plain);
    expect(marks[2].bold, isTrue);
  });
}

DIARY_EOF
  cat > 'lib/library.dart' <<'DIARY_EOF'
import 'package:material_ui/material_ui.dart';

import 'daily.dart';
import 'pixel_ui.dart';
import 'theme.dart';
import 'toolbars.dart';
import 'writing.dart';

/// مكتبة الإدراج: تعيد النص المختار أو null.
Future<String?> showLibrary(BuildContext context) {
  String quote(DailyMessage m) => '«${m.text}»\n— ${m.source}\n';

  // لكل قسم: دالة تبني قائمة من (العنوان الظاهر، النص المُدرج)
  // عند أول فتح للقسم فقط، ثم تُحفظ.
  final builders = <String, List<(String, String)> Function()>{
    'قوالب': () => [for (final e in writingTemplates.entries) (e.key, e.value)],
    for (final group in promptGroups.entries)
      group.key: () => [for (final q in group.value) (q, '✦ $q\n')],
    'أفكار': () => [for (final m in thoughts) ('${m.text}\n${m.source}', quote(m))],
    'أسئلة': () => [for (final m in questions) ('${m.text}\n${m.source}', quote(m))],
    'زخارف': () => [
      for (final e in writingDecorations.entries)
        ('${e.key} ${e.value.trim()}', e.value),
    ],
  };
  final cache = <String, List<(String, String)>>{};
  List<(String, String)> itemsOf(String name) =>
      cache[name] ??= builders[name]!();

  var chosen = builders.keys.first;
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: surface,
    isScrollControlled: true,
    shape: const PixelBorder(),
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) {
        final items = itemsOf(chosen);
        return SafeArea(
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
                    for (final name in builders.keys)
                      ToolPill(
                        label: name,
                        selected: chosen == name,
                        onTap: () => setSheet(() => chosen = name),
                      ),
                  ],
                ),
                Expanded(
                  child: ListView.builder(
                    key: ValueKey(chosen),
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final (title, text) = items[index];
                      return Padding(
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
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

DIARY_EOF
  cat > 'lib/daily.dart' <<'DIARY_EOF'
/// رسائل يومية قصيرة: أفكار أصلية وأسئلة للتأمل، لا اقتباسات منسوبة.
class DailyMessage {
  const DailyMessage(this.text, this.source);
  final String text;
  final String source;
}

const thoughts = <DailyMessage>[
  DailyMessage('ليس مطلوبًا أن تفهم حياتك كلها كي تعيش يومك بصدق.', 'تأمل مستقل'),
  DailyMessage('أحيانًا يكون التقدم أن ترى الشيء بوضوح، لا أن تغيّره فورًا.', 'تأمل مستقل'),
  DailyMessage('ما لا تستطيع قوله اليوم قد يصبح أوضح حين تمنحه وقتًا.', 'تأمل مستقل'),
  DailyMessage('لا تجعل لحظة واحدة تختصر حكاية أطول منها.', 'تأمل مستقل'),
  DailyMessage('الانتباه شكل هادئ من أشكال العناية.', 'تأمل مستقل'),
  DailyMessage('يمكنك أن تغيّر رأيك دون أن تنكر الشخص الذي كنت عليه.', 'تأمل مستقل'),
  DailyMessage('ليست كل الأسئلة أبوابًا إلى إجابة؛ بعضها نوافذ للرؤية.', 'تأمل مستقل'),
  DailyMessage('افهم حدودك كي تعرف أين تبدأ حريتك.', 'تأمل مستقل'),
  DailyMessage('الهدوء ليس غياب الأفكار، بل مساحة لا تتصارع فيها كلها.', 'تأمل مستقل'),
  DailyMessage('ما تمنحه من وقتك يكشف أحيانًا ما تعجز الكلمات عن قوله.', 'تأمل مستقل'),
  DailyMessage('لا تقِس عمق التجربة بسرعة قدرتك على شرحها.', 'تأمل مستقل'),
  DailyMessage('التغيير الصغير الذي تستطيع الاستمرار فيه أثمن من وعد كبير.', 'تأمل مستقل'),
  DailyMessage('قد يكون الإصغاء أفضل ما تضيفه إلى لحظة لا تملك حلها.', 'تأمل مستقل'),
  DailyMessage('لا يلزم أن تكون كاملًا كي تكون صادقًا.', 'تأمل مستقل'),
  DailyMessage('ذاكرتك جزء من قصتك، لكنها ليست القصة كلها.', 'تأمل مستقل'),
  DailyMessage('اترك لنفسك حق البداية من جديد دون ضجيج.', 'تأمل مستقل'),
  DailyMessage('الفكرة الجيدة لا تخاف من السؤال؛ بل تصبح أدق به.', 'تأمل مستقل'),
  DailyMessage('أحيانًا نحتاج إلى ترتيب ما نراه، لا إلى مزيد مما نراه.', 'تأمل مستقل'),
  DailyMessage('لا تخلط بين ما تشعر به الآن وبين ما سيكون دائمًا.', 'تأمل مستقل'),
  DailyMessage('كل عادة صغيرة تصنع شكلًا من أشكال المستقبل.', 'تأمل مستقل'),
];

const questions = <DailyMessage>[
  DailyMessage('ما الشيء الذي تراه اليوم بطريقة مختلفة عن الأمس؟', 'سؤال للتفكير'),
  DailyMessage('أي فكرة تتمسك بها لأنها صحيحة، وأيها تتمسك بها لأنها مألوفة؟', 'سؤال للتفكير'),
  DailyMessage('متى يكون الصمت اختيارًا، ومتى يصبح هروبًا؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي يستحق انتباهك فعلًا في هذه اللحظة؟', 'سؤال للتفكير'),
  DailyMessage('هل تحكم على نفسك بالمعيار نفسه الذي تستخدمه مع الآخرين؟', 'سؤال للتفكير'),
  DailyMessage('ما الفرق بين أن تكون وحدك وأن تشعر بالوحدة؟', 'سؤال للتفكير'),
  DailyMessage('أي جزء من يومك فعلته باختيارك، وأي جزء فعلته بالعادة؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي تخشى خسارته، وهل تعرف لماذا؟', 'سؤال للتفكير'),
  DailyMessage('هل تبحث عن الحقيقة أم عن راحة الوصول إلى نتيجة؟', 'سؤال للتفكير'),
  DailyMessage('ما الشيء الذي تؤجله رغم أنك تعرف قيمته؟', 'سؤال للتفكير'),
  DailyMessage('كيف تعرف أن رأيًا ما أصبح رأيك فعلًا؟', 'سؤال للتفكير'),
  DailyMessage('متى غيّرت تجربة بسيطة فهمك لشيء كبير؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي يمكنك تركه اليوم دون أن تخسر نفسك؟', 'سؤال للتفكير'),
  DailyMessage('هل تسمح للآخرين بأن يكونوا مختلفين دون أن تجعل اختلافهم تهديدًا؟', 'سؤال للتفكير'),
  DailyMessage('أي ذكرى تعود إليها، وما الذي تبحث عنه فيها؟', 'سؤال للتفكير'),
  DailyMessage('ما معنى أن تعيش يومًا يشبهك؟', 'سؤال للتفكير'),
  DailyMessage('هل تحتاج إلى إجابة الآن، أم إلى سؤال أفضل؟', 'سؤال للتفكير'),
  DailyMessage('ما الشيء الذي تفعله بدافع الخوف لا بدافع الرغبة؟', 'سؤال للتفكير'),
  DailyMessage('كيف يبدو النجاح إذا نزعت عنه توقعات الآخرين؟', 'سؤال للتفكير'),
  DailyMessage('ما الذي تريد أن تتذكره عن هذا اليوم بعد عام؟', 'سؤال للتفكير'),
];

int dayNumber(DateTime date) => DateTime.utc(
  date.year, date.month, date.day,
).difference(DateTime.utc(2026)).inDays;

bool isQuestionDay(DateTime date) => dayNumber(date).isOdd;

DailyMessage messageFor(DateTime date) {
  final list = isQuestionDay(date) ? questions : thoughts;
  final index = (dayNumber(date).abs() ~/ 2) % list.length;
  return list[index];
}

/// 0 بالتناوب، 1 أفكار فقط، 2 أسئلة فقط.
bool showsQuestion(DateTime date, int mode) =>
    mode == 2 || (mode != 1 && isQuestionDay(date));

DailyMessage messageOf(DateTime date, int mode) {
  if (mode == 1) return thoughts[dayNumber(date).abs() % thoughts.length];
  if (mode == 2) return questions[dayNumber(date).abs() % questions.length];
  return messageFor(date);
}

DIARY_EOF
  cat > 'test/daily_test.dart' <<'DIARY_EOF'
import 'package:flutter_test/flutter_test.dart';
import 'package:diary/daily.dart';

void main() {
  test('Daily content alternates between original thoughts and questions', () {
    final today = DateTime(2026, 11, 30, 23, 59);
    final tomorrow = DateTime(2026, 12, 1, 0, 1);
    expect(dayNumber(tomorrow), dayNumber(today) + 1);
    expect(isQuestionDay(tomorrow), isNot(isQuestionDay(today)));
    for (final date in [today, tomorrow, DateTime(2025)]) {
      final list = isQuestionDay(date) ? questions : thoughts;
      expect(list, contains(messageFor(date)));
    }
    expect(messageFor(today).text, isNot(messageFor(today.add(const Duration(days: 2))).text));
  });

  test('Daily modes select thoughts, questions, or alternating content', () {
    final date = DateTime(2026, 12, 2);
    expect(messageOf(date, 1), thoughts[dayNumber(date).abs() % thoughts.length]);
    expect(messageOf(date, 2), questions[dayNumber(date).abs() % questions.length]);
    expect(showsQuestion(date, 2), isTrue);
    expect(showsQuestion(date, 1), isFalse);
  });

  test('Daily messages are original reflections, not attributed quotations', () {
    for (final message in [...thoughts, ...questions]) {
      expect(message.source, anyOf('تأمل مستقل', 'سؤال للتفكير'));
      expect(message.text.trim(), isNotEmpty);
    }
  });
}

DIARY_EOF
}

main() {
  echo "[1/7] Backup"
  tar -czf "$BACKUP" lib test pubspec.yaml pubspec.lock android/app/src/main \
    || { echo "FAILED at: backup (nothing changed)"; return 1; }

  echo "[2/7] Writing files"
  ( set -e; write_files )
  [ $? -eq 0 ] || { restore "writing files"; return 1; }

  echo "[3/7] Analyze"
  flutter analyze --no-fatal-infos --no-fatal-warnings || {
    restore "analyze"; return 1;
  }

  echo "[4/7] Tests"
  flutter test || { restore "test"; return 1; }

  echo "[5/7] Build ARM64 debug APK"
  flutter build apk --debug --target-platform android-arm64 || {
    echo "FAILED at: build. Code was kept; send $REPORT"
    return 1
  }

  echo "[6/7] Install without uninstalling"
  adb install -r build/app/outputs/flutter-apk/app-debug.apk || {
    echo "FAILED at: install. Do NOT uninstall the app. Send $REPORT"
    return 1
  }

  echo "[7/7] Push to GitHub"
  git add -A && git commit -m "update v${VERSION}: smooth writing and safer saves" && git push || {
    echo "Push failed. The app is installed; push manually later:"
    echo 'git add -A && git commit -m "update v16: smooth writing and safer saves" && git push'
  }

  echo "SUCCESS: v${VERSION} installed."
}

main 2>&1 | tee "$REPORT"
