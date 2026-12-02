import 'package:material_ui/material_ui.dart';

import 'home_page.dart';
import 'intro_scene.dart';
import 'store.dart';
import 'theme.dart';

void main() {
  runApp(DiaryApp(store: SqliteStore()));
}

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key, required this.store});

  final DiaryStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      title: 'مذكراتي',
      theme: buildTheme(),
      home: IntroGate(child: HomePage(store: store)),
    );
  }
}
