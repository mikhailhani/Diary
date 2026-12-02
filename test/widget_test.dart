import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diary/app_settings.dart';
import 'package:diary/avatar.dart';
import 'package:diary/intro_scene.dart';
import 'package:diary/main.dart';
import 'package:diary/models.dart';
import 'package:diary/store.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 7500);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void useScreen(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  // الحركة المستمرة تمنع pumpAndSettle من الانتهاء.
  LivingLayer.animate = false;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appSettings.value = const AppSettings();
    // مشهد البداية له اختباراته الخاصة، وغيرها يبدأ من الصفحة الرئيسية.
    IntroGate.enabled = false;
  });

  testWidgets('The opening scene shows the character, then opens the diary', (
    tester,
  ) async {
    IntroGate.enabled = true;
    usePhoneScreen(tester);
    await tester.pumpWidget(DiaryApp(store: MemoryStore()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('intro-scene')), findsOneWidget);
    expect(find.byKey(const ValueKey('intro-title')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('intro-scene')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('intro-scene')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('مذكراتي.'), findsOneWidget);
  });

  for (final size in const [
    Size(360, 800),
    Size(320, 568),
    Size(800, 1280),
    Size(800, 360),
  ]) {
    testWidgets(
      'The opening scene fits a ${size.width.toInt()}x${size.height.toInt()} screen',
      (tester) async {
        IntroGate.enabled = true;
        useScreen(tester, size.width, size.height);
        await tester.pumpWidget(DiaryApp(store: MemoryStore()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('intro-scene')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('intro-scene')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('intro-scene')), findsNothing);
      },
    );
  }

  testWidgets('The character can be customized', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(DiaryApp(store: MemoryStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نظارة'));
    await tester.pumpAndSettle();
    expect(find.text('اجعلها تشبهك'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('bubble-field')),
      'يومي جميل',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('يومي جميل'), findsOneWidget);
  });

  testWidgets('A bullet can be inserted while writing', (tester) async {
    usePhoneScreen(tester);
    final store = MemoryStore();
    await tester.pumpWidget(DiaryApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مذكرة جديدة'));
    await tester.pumpAndSettle();
    // قد يكون الزر خارج الشاشة داخل الصف القابل للتمرير.
    await tester.ensureVisible(find.text('إدراج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدراج'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('نقطة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نقطة'));
    await tester.pump(const Duration(seconds: 1));
    expect((await store.list()).single.content, '• ');
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
  });

  testWidgets('The speech bubble shows its text', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: SpeechBubble(text: 'يوم جميل')),
      ),
    );
    expect(find.text('يوم جميل'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The face can be drawn for every mood', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          children: [
            for (final mood in <String?>[null, ...moods])
              MoodFace(look: const AvatarLook(), mood: mood),
          ],
        ),
      ),
    );
    expect(find.byType(MoodFace), findsNWidgets(moods.length + 1));
  });

  testWidgets('App settings, library and scene touch work', (tester) async {
    usePhoneScreen(tester);
    final store = MemoryStore();
    await tester.pumpWidget(DiaryApp(store: store));
    await tester.pumpAndSettle();

    await tester.tapAt(tester.getTopLeft(find.byType(LivingLayer)) +
        const Offset(30, 30));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('إعدادات التطبيق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ليل'));
    await tester.pumpAndSettle();
    expect(appSettings.value.scene, 4);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مذكرة جديدة'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إدراج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدراج'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('المكتبة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المكتبة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ملخص يومي'));
    await tester.pump(const Duration(seconds: 1));
    expect((await store.list()).single.content, startsWith('أفضل لحظة'));
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
  });

  test('Time uses AM and PM', () {
    expect(formatTime(DateTime(2026, 1, 1, 0, 5)), contains('12:05 AM'));
    expect(formatTime(DateTime(2026, 1, 1, 13, 30)), contains('1:30 PM'));
  });

  test('Character settings survive saving', () {
    const look = AvatarLook(hair: 2, glasses: true, shirt: 4);
    expect(AvatarLook.decode(look.encode()).encode(), look.encode());
    expect(AvatarLook.decode('bad').encode(), const AvatarLook().encode());
  });

  testWidgets('Diary home page displays correctly', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(DiaryApp(store: MemoryStore()));
    await tester.pumpAndSettle();

    expect(find.text('مذكراتي.'), findsOneWidget);
    expect(find.text('مساحة خاصة بك'), findsOneWidget);
    expect(find.text('ذكرياتك الأخيرة'), findsOneWidget);
    expect(find.text('مذكرة جديدة'), findsOneWidget);
  });

  testWidgets('A new entry is saved', (tester) async {
    usePhoneScreen(tester);
    final store = MemoryStore();
    await tester.pumpWidget(DiaryApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مذكرة جديدة'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('content-field')),
      'ذكرى للاختبار',
    );
    await tester.pump(const Duration(seconds: 1));
    expect((await store.list()).single.content, 'ذكرى للاختبار');

    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
    expect(
      find.text('ذكرى للاختبار', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('An empty new entry is not saved', (tester) async {
    usePhoneScreen(tester);
    final store = MemoryStore();
    await tester.pumpWidget(DiaryApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مذكرة جديدة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
    expect(await store.list(), isEmpty);
  });

  testWidgets('Several entries can be selected and deleted', (tester) async {
    usePhoneScreen(tester);
    final store = MemoryStore();
    for (final (id, text) in [('1', 'الأولى'), ('2', 'الثانية')]) {
      await store.save(
        DiaryEntry(id: id, content: text, createdAt: DateTime(2026, 1, 2)),
      );
    }
    await tester.pumpWidget(DiaryApp(store: store));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('الأولى'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الثانية'));
    await tester.pumpAndSettle();
    expect(find.text('محدد: 2'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('delete-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(await store.list(), isEmpty);
  });
}
