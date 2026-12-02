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

