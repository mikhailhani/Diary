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
    // تثبيت حجم الخط حتى لا يتغير موضع النص بتغير إعدادات الهاتف.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Stack(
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
      ),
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
