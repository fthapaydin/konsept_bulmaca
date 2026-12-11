import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'core/brand/brand_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const KonseptBulmacaApp());
}

class KonseptBulmacaApp extends StatefulWidget {
  const KonseptBulmacaApp({super.key, this.appState});

  final AppState? appState;

  @override
  State<KonseptBulmacaApp> createState() => _KonseptBulmacaAppState();
}

class _KonseptBulmacaAppState extends State<KonseptBulmacaApp>
    with WidgetsBindingObserver {
  late final AppState _appState;
  late final bool _ownsAppState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsAppState = widget.appState == null;
    _appState = widget.appState ?? AppState();
    if (_appState.isLoading) {
      _appState.initialize();
    }
    _lastDark = _appState.isDarkTheme;
    _appState.addListener(_onAppStateChanged);
  }

  bool _lastDark = false;

  /// Renkler AppPalette'ten doğrudan okunduğu için tema değişince bütün
  /// ağacı yeniden çizdiririz (sabit `const` alt ağaçlar dahil).
  void _onAppStateChanged() {
    final dark = _appState.isDarkTheme;
    if (dark == _lastDark) return;
    _lastDark = dark;
    if (!mounted) return;
    setState(() {});
    void markAll(Element element) {
      element.markNeedsBuild();
      element.visitChildren(markAll);
    }

    (context as Element).visitChildren(markAll);
  }

  @override
  void didChangePlatformBrightness() {
    _appState.updatePlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appState.handleAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appState.removeListener(_onAppStateChanged);
    if (_ownsAppState) {
      _appState.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: BrandConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppPalette.buildTheme(),
      builder: (context, child) => ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          final mq = MediaQuery.of(context);
          final factor = _appState.textScaleFactor;
          if (factor == 1.0) return child!;
          // Sistem yazı boyutunun üstüne oyuncunun seçtiği büyütme uygulanır.
          final systemScale = mq.textScaler.scale(14) / 14;
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(
                (systemScale * factor).clamp(1.0, 1.6),
              ),
            ),
            child: child!,
          );
        },
      ),
      home: ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          if (_appState.isLoading) {
            return const KareliSplashView();
          }
          if (_appState.error != null) {
            return _ErrorRetryView(
              message: _appState.error!,
              onRetry: _appState.initialize,
            );
          }
          return HomeScreen(appState: _appState);
        },
      ),
    );
  }
}

class KareliSplashView extends StatelessWidget {
  const KareliSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BrandConfig.newsprintPaper,
      body: Container(
        color: BrandConfig.newsprintPaper,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 116,
                  height: 116,
                  decoration: BoxDecoration(
                    color: BrandConfig.newsprintPaper,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: BrandConfig.newsprintInk,
                      width: 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.asset(
                      BrandConfig.iconAssetPath,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  BrandConfig.appName,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: BrandConfig.newsprintInk,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: 136,
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      backgroundColor: AppPalette.hairline,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        BrandConfig.newsprintInk,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Bulmacalar hazırlanıyor...',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorRetryView extends StatelessWidget {
  const _ErrorRetryView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F1),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF44403C),
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
