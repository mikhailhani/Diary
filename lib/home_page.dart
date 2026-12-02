import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';
import 'avatar.dart';
import 'editor_page.dart';
import 'forest.dart';
import 'models.dart';
import 'pixel_book.dart';
import 'pixel_ui.dart';
import 'settings_page.dart';
import 'store.dart';
import 'theme.dart';

typedef _HomeView = ({
  List<String> usedMoods,
  String? activeMood,
  List<DiaryEntry> filtered,
});

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store});

  final DiaryStore store;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<DiaryEntry> entries = [];
  bool loading = true;
  bool failed = false;
  bool opening = false;
  String search = '';
  final searchController = TextEditingController();
  String? moodFilter;

  /// المذكرات المحددة. وجود أي منها يعني وضع التحديد.
  final Set<String> selected = {};

  AvatarLook look = const AvatarLook();
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    // يحدّث وقت المشهد والتحية عند العودة للتطبيق.
    lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
    AvatarLook.load().then((value) {
      if (mounted) setState(() => look = value);
    });
    appSettings.addListener(refresh);
    AppSettings.load();
    start();
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    searchController.dispose();
    lifecycle.dispose();
    appSettings.removeListener(refresh);
    super.dispose();
  }

  Future<void> start() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final warning = await widget.store.init();
      final result = await widget.store.list();
      if (!mounted) return;
      setState(() {
        entries = result;
        loading = false;
      });
      if (warning != null) showMessage(warning);
    } catch (error) {
      debugPrint('Diary load failed: $error');
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = true;
      });
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> openEditor([DiaryEntry? summary]) async {
    if (opening || loading || failed) return;
    opening = true;
    try {
      final entry = summary == null
          ? (DiaryEntry.create()
              ..fontSize = appSettings.value.fontSize.toDouble())
          : await widget.store.load(summary.id);
      if (entry == null || !mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => EditorPage(
            store: widget.store,
            entry: entry,
            isNew: summary == null,
          ),
        ),
      );
      final result = await widget.store.list();
      if (mounted) setState(() => entries = result);
    } catch (error) {
      debugPrint('Diary open failed: $error');
      if (mounted) showMessage('تعذر فتح المذكرة.');
    } finally {
      opening = false;
    }
  }

  bool get selecting => selected.isNotEmpty;

  void toggle(String id) {
    setState(() {
      if (!selected.remove(id)) selected.add(id);
    });
  }

  Future<void> deleteSelected() async {
    final ids = selected.toList();
    if (ids.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surface,
        title: const Text('حذف المذكرات المحددة؟'),
        content: Text('عددها: ${ids.length}. لن تتمكن من استعادتها.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      for (final id in ids) {
        await widget.store.delete(id);
      }
    } catch (error) {
      debugPrint('Diary delete failed: $error');
      if (mounted) showMessage('تعذر حذف بعض المذكرات.');
    }
    try {
      final result = await widget.store.list();
      if (!mounted) return;
      setState(() {
        entries = result;
        selected.clear();
      });
    } catch (error) {
      debugPrint('Diary load failed: $error');
    }
  }

  Future<void> deleteEntry(DiaryEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surface,
        title: const Text('حذف المذكرة؟'),
        content: const Text('لن تتمكن من استعادتها بعد الحذف.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await widget.store.delete(entry.id);
      final result = await widget.store.list();
      if (mounted) setState(() => entries = result);
    } catch (error) {
      debugPrint('Diary delete failed: $error');
      if (mounted) showMessage('تعذر حذف المذكرة.');
    }
  }

  final _titleKeys = Expando<String>('title');
  final _contentKeys = Expando<String>('content');
  List<DiaryEntry>? _cachedFor;
  String? _cachedSearch;
  String? _cachedMood;
  late _HomeView _cached;

  _HomeView _view() {
    if (!identical(_cachedFor, entries) ||
        _cachedSearch != search ||
        _cachedMood != moodFilter) {
      _cachedFor = entries;
      _cachedSearch = search;
      _cachedMood = moodFilter;
      final query = searchNormalize(search);
      final usedMoods = [
        for (final mood in moods)
          if (entries.any((e) => e.mood == mood)) mood,
      ];
      final activeMood = usedMoods.contains(moodFilter) ? moodFilter : null;
      final filtered = [
        for (final e in entries)
          if ((activeMood == null || e.mood == activeMood) &&
              (query.isEmpty ||
                  (_titleKeys[e] ??= searchNormalize(e.title)).contains(
                    query,
                  ) ||
                  (_contentKeys[e] ??= searchNormalize(e.content)).contains(
                    query,
                  )))
            e,
      ];
      _cached = (
        usedMoods: usedMoods,
        activeMood: activeMood,
        filtered: filtered,
      );
    }
    return _cached;
  }

  @override
  Widget build(BuildContext context) {
    final view = _view();
    final usedMoods = view.usedMoods;
    final activeMood = view.activeMood;
    final filtered = view.filtered;

    final rows = filtered.isEmpty ? 1 : filtered.length;

    return PopScope<Object?>(
      // زر الرجوع يلغي التحديد أولًا.
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) setState(selected.clear);
      },
      child: Scaffold(
        appBar: selecting ? selectionBar(filtered) : mainBar(),
        floatingActionButton: selecting
            ? null
            : FloatingActionButton.extended(
                onPressed: openEditor,
                backgroundColor: accent,
                foregroundColor: bg,
                icon: const Icon(Icons.edit),
                label: const Text('مذكرة جديدة'),
              ),
        body: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          itemCount: rows + 2,
          itemBuilder: (context, index) {
            if (index == 0) return header(usedMoods, activeMood);
            if (index == rows + 1) return signature();
            if (filtered.isEmpty) return emptyState();
            return entryCard(filtered[index - 1]);
          },
        ),
      ),
    );
  }

  AppBar mainBar() {
    return AppBar(
      toolbarHeight: 70,
      actions: [
        IconButton(
          tooltip: 'إعدادات التطبيق',
          onPressed: openAppSettings,
          icon: const Icon(Icons.settings, color: accent),
        ),
      ],
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PixelBook(width: 40),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مذكراتي.', style: pixelText(28, color: firefly)),
                Text(
                  'من صنع ميخائيل هاني؟',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pixelText(15, color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  AppBar selectionBar(List<DiaryEntry> visible) {
    return AppBar(
      toolbarHeight: 70,
      leading: IconButton(
        tooltip: 'إلغاء التحديد',
        onPressed: () => setState(selected.clear),
        icon: const Icon(Icons.close),
      ),
      title: Text('محدد: ${selected.length}'),
      actions: [
        IconButton(
          tooltip: 'تحديد الكل',
          onPressed: () =>
              setState(() => selected.addAll(visible.map((e) => e.id))),
          icon: const Icon(Icons.select_all),
        ),
        IconButton(
          key: const ValueKey('delete-selected'),
          tooltip: 'حذف المحدد',
          onPressed: deleteSelected,
          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
        ),
      ],
    );
  }

  /// توقيع صانع التطبيق أسفل القائمة.
  Widget signature() {
    return Column(
      children: [
        const SizedBox(height: 18),
        const BlockStrip(),
        const SizedBox(height: 14),
        const PixelBook(width: 56),
        const SizedBox(height: 8),
        Text(
          '✦ صُنع هذا التطبيق بكل حب ✦',
          textAlign: TextAlign.center,
          style: pixelText(18, color: muted),
        ),
        Text(
          'ميخائيل هاني؟',
          textAlign: TextAlign.center,
          style: pixelText(23, color: firefly),
        ),
      ],
    );
  }

  void openSettings() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          look: look,
          onChanged: (value) {
            if (mounted) setState(() => look = value);
          },
        ),
      ),
    );
  }

  void openAppSettings() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => AppSettingsPage(onCharacter: openSettings),
      ),
    );
  }

  Widget welcomeCard() {
    final now = DateTime.now();
    final settings = appSettings.value;
    final period = sceneFor(now, settings.scene);
    final name = settings.name.trim();
    // وجه الشخصية يتبع مزاج آخر مذكرة كُتبت اليوم.
    final latest = entries.isEmpty ? null : entries.first;
    final todayMood =
        latest != null && formatDate(latest.createdAt) == formatDate(now)
        ? latest.mood
        : null;
    return Container(
      foregroundDecoration: pixelBox(color: Colors.transparent, width: 3),
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: PixelBorder()),
        child: ColoredBox(
          color: surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 215,
                child: Stack(
                  children: [
                    Positioned.fill(child: ForestScene(period: period)),
                    Positioned.fill(
                      child: LivingLayer(
                        period: period,
                        look: look,
                        mood: todayMood,
                        moving: settings.animate,
                      ),
                    ),
                    Positioned(
                      left: 96,
                      right: 10,
                      top: 10,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: pixelBox(
                            color: bg.withValues(alpha: 0.72),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name.isEmpty
                                    ? greetingFor(period)
                                    : '${greetingFor(period)} يا $name',
                                style: pixelText(25, color: firefly),
                              ),
                              Text('مساحة خاصة بك', style: pixelText(19)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (look.bubble.trim().isNotEmpty)
                      Positioned(
                        left: 82,
                        right: 62,
                        top: 90,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: SpeechBubble(text: look.bubble.trim()),
                        ),
                      ),
                    // لمس الشخصية يفتح الإعدادات.
                    Positioned(
                      left: 16,
                      bottom: 20,
                      width: 70,
                      height: 106,
                      child: Semantics(
                        button: true,
                        label: 'عدّل شكل الشخصية',
                        child: GestureDetector(
                          key: const ValueKey('avatar'),
                          behavior: HitTestBehavior.opaque,
                          onTap: openSettings,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 6,
                      bottom: 24,
                      child: IconButton(
                        tooltip: 'عدّل شكل الشخصية',
                        onPressed: openSettings,
                        style: IconButton.styleFrom(
                          backgroundColor: bg.withValues(alpha: 0.72),
                          shape: const PixelBorder(),
                        ),
                        icon: const Icon(Icons.face, color: firefly),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (settings.daily != 3) ...[
                      DailyMessageBox(date: now, mode: settings.daily),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      entries.isEmpty
                          ? 'اكتب ما يدور بداخلك، دون قيود.'
                          : 'عدد ذكرياتك: ${entries.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: ink, fontSize: 17),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget header(List<String> usedMoods, String? activeMood) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        welcomeCard(),
        const SizedBox(height: 14),
        Container(
          decoration: pixelBox(),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextField(
            controller: searchController,
            onChanged: (value) => setState(() {
              search = value;
              selected.clear();
            }),
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              hintText: 'ابحث في مذكراتك...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        if (usedMoods.isNotEmpty) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final mood in <String?>[null, ...usedMoods])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: mood == null
                          ? const Text('الكل')
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MoodFace(look: look, mood: mood, pixel: 2),
                                const SizedBox(width: 6),
                                Text(moodName(mood)),
                              ],
                            ),
                      selected: activeMood == mood,
                      onSelected: (_) => setState(() {
                        moodFilter = mood;
                        selected.clear();
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        Text('ذكرياتك الأخيرة', style: pixelText(25, color: accent)),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget emptyState() {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (failed) {
      return Column(
        children: [
          const Text('تعذر فتح قاعدة البيانات.'),
          TextButton(onPressed: start, child: const Text('إعادة المحاولة')),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          if (entries.isEmpty)
            const PixelBook(width: 120)
          else
            const Icon(Icons.search_off, size: 55, color: muted),
          const SizedBox(height: 15),
          Text(
            entries.isEmpty
                ? 'لم تكتب أي مذكرة بعد.'
                : 'لم نعثر على مذكرة بهذا البحث.',
            style: const TextStyle(color: muted),
          ),
        ],
      ),
    );
  }

  static const _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  Widget dateBadge(DateTime date) {
    return Container(
      width: 64,
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
      decoration: const ShapeDecoration(
        // عشب في الأعلى وتراب في الأسفل.
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF4F8534),
            Color(0xFF4F8534),
            Color(0xFF5A3E2A),
            Color(0xFF47301F),
          ],
          stops: [0, 0.12, 0.12, 1],
        ),
        shape: PixelBorder(),
      ),
      child: Column(
        children: [
          Text(
            '${date.day}',
            style: pixelText(28, color: firefly),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _months[date.month - 1],
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            '${date.year}',
            style: const TextStyle(fontSize: 14, color: ink),
          ),
        ],
      ),
    );
  }

  Widget entryCard(DiaryEntry entry) {
    final chosen = selected.contains(entry.id);
    return Card(
      key: ValueKey(entry.id),
      color: surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: PixelBorder(
        side: chosen
            ? const BorderSide(color: firefly, width: 4)
            : const BorderSide(color: moss, width: 2),
      ),
      child: InkWell(
        customBorder: const PixelBorder(),
        onTap: () => selecting ? toggle(entry.id) : openEditor(entry),
        // ضغطة مطولة تبدأ تحديد عدة مذكرات.
        onLongPress: () => toggle(entry.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  dateBadge(entry.createdAt),
                  const SizedBox(height: 6),
                  MoodFace(look: look, mood: entry.mood),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title.trim().isEmpty ? 'بدون عنوان' : entry.title,
                      style: pixelText(22),
                    ),
                    if (entry.content.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        entry.content.trim(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, height: 1.6),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        Text(
                          formatTime(entry.createdAt),
                          style: const TextStyle(fontSize: 15, color: muted),
                        ),
                        if (entry.mood != null)
                          Text(
                            moodName(entry.mood!),
                            style: const TextStyle(color: accent, fontSize: 15),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (selecting)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    chosen ? Icons.check_box : Icons.check_box_outline_blank,
                    color: chosen ? firefly : muted,
                  ),
                )
              else
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      openEditor(entry);
                    } else if (value == 'select') {
                      toggle(entry.id);
                    } else {
                      deleteEntry(entry);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('تعديل')),
                    PopupMenuItem(value: 'select', child: Text('تحديد')),
                    PopupMenuItem(value: 'delete', child: Text('حذف')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
