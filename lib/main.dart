import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models/grade_level.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final progress = PlayerProgress();
  await progress.load();

  runApp(MathLeftRightApp(progress: progress));
}

/// ダークモード×ネオンカラーのハイコントラスト数学バトルゲーム
class MathLeftRightApp extends StatelessWidget {
  const MathLeftRightApp({super.key, this.progress});

  final PlayerProgress? progress;

  @override
  Widget build(BuildContext context) {
    final activeProgress = progress ?? PlayerProgress();

    return MaterialApp(
      title: '右左どっち？MATH RUSH',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF070913),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00F5D4),
          secondary: Color(0xFFFF2E93),
          surface: Color(0xFF10152B),
        ),
        useMaterial3: true,
      ),
      home: HomeScreen(progress: activeProgress),
    );
  }
}
