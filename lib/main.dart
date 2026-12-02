import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'db/database_helper.dart';
import 'models/app_settings.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HomeExpensesApp());
}

Future<void> applyOrientationPreference(ScreenOrientationMode mode) async {
  switch (mode) {
    case ScreenOrientationMode.auto:
      await SystemChrome.setPreferredOrientations([]);
    case ScreenOrientationMode.landscape:
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    case ScreenOrientationMode.portrait:
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
  }
}

class HomeExpensesApp extends StatefulWidget {
  const HomeExpensesApp({super.key});

  @override
  State<HomeExpensesApp> createState() => _HomeExpensesAppState();
}

class _HomeExpensesAppState extends State<HomeExpensesApp> {
  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _initSettings();
  }

  Future<void> _initSettings() async {
    final s = await DatabaseHelper.instance.loadSettings();
    await applyOrientationPreference(s.orientationMode);
    if (!mounted) return;
    setState(() {
      _settings = s;
      _loaded = true;
    });
  }

  Future<void> _updateSettings(AppSettings next) async {
    if (next.orientationMode != _settings.orientationMode) {
      await applyOrientationPreference(next.orientationMode);
    }
    setState(() => _settings = next);
    await DatabaseHelper.instance.saveSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    final themeCfg = themeById(_settings.themeId);

    return MaterialApp(
      title: 'مشترياتي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: themeCfg.primary,
          brightness: themeCfg.isDark ? Brightness.dark : Brightness.light,
          surface: themeCfg.surface,
        ),
        scaffoldBackgroundColor: themeCfg.bg,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: _loaded
            ? HomeScreen(
                settings: _settings,
                onSettingsChanged: _updateSettings,
              )
            : Scaffold(
                backgroundColor: themeCfg.bg,
                body: Center(
                  child: CircularProgressIndicator(color: themeCfg.primary),
                ),
              ),
      ),
    );
  }
}
