import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'core/brand/brand_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'screens/intro_tour_screen.dart';
import 'screens/whats_new_screen.dart';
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
  const KonseptBulmacaApp({
    super.key,
    this.appState,
    this.minimumSplashDuration,
  });

  /// Gerçek uygulama açılışında landing/açılış ekranının bekleme süresi (7,5 sn).
  static const Duration defaultSplashDuration = Duration(milliseconds: 7500);

  final AppState? appState;

  /// Dışarıdan belirtilmezse gerçek açılışta [defaultSplashDuration] (7,5 sn),
  /// önceden hazırlanmış [appState] ile çalıştırılan testlerde 0 kullanılır.
  final Duration? minimumSplashDuration;

  @override
  State<KonseptBulmacaApp> createState() => _KonseptBulmacaAppState();
}

class _KonseptBulmacaAppState extends State<KonseptBulmacaApp>
    with WidgetsBindingObserver {
  late final AppState _appState;
  late final bool _ownsAppState;
  late final Duration _splashDuration;
  Timer? _splashTimer;
  bool _splashDone = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsAppState = widget.appState == null;
    _appState = widget.appState ?? AppState();
    _splashDuration = widget.minimumSplashDuration ??
        (_ownsAppState
            ? KonseptBulmacaApp.defaultSplashDuration
            : Duration.zero);
    if (_splashDuration > Duration.zero) {
      _splashDone = false;
      _splashTimer = Timer(_splashDuration, () {
        if (!mounted) return;
        setState(() => _splashDone = true);
      });
    }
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
    _splashTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _appState.removeListener(_onAppStateChanged);
    if (_ownsAppState) {
      _appState.dispose();
    }
    super.dispose();
  }

  /// Turun son butonu: ilk paketin 1. bölümü. Geri tuşu ana ekrana döner.
  void _openFirstPuzzle(BuildContext context) {
    final pack = _appState.packs.firstOrNull;
    final puzzle = pack?.levels.firstOrNull;
    if (pack == null || puzzle == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          puzzle: puzzle,
          storageKey: puzzle.id,
          language: pack.language,
          packTitle: pack.name,
          primaryColor: AppPalette.brass,
          secondaryColor: AppPalette.ink,
          surfaceColor: AppPalette.paper,
          isDaily: false,
          appState: _appState,
          pack: pack,
          levelIndex: 0,
        ),
      ),
    );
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
          final Widget view;
          if (!_appState.isLoading && _appState.error != null) {
            view = _ErrorRetryView(
              key: const ValueKey('error_view'),
              message: _appState.error!,
              onRetry: _appState.initialize,
            );
          } else if (_appState.isLoading || !_splashDone) {
            view = KareliSplashView(
              key: const ValueKey('splash_view'),
              onSkip: _appState.isLoading
                  ? null
                  : () {
                      _splashTimer?.cancel();
                      setState(() => _splashDone = true);
                    },
              duration: _splashDuration > Duration.zero
                  ? _splashDuration
                  : KonseptBulmacaApp.defaultSplashDuration,
            );
          } else if (_appState.shouldShowIntro) {
            view = IntroTourScreen(
              key: const ValueKey('intro_view'),
              appState: _appState,
              onDone: _appState.markLaunchScreensSeen,
              onStartFirstPuzzle: () {
                _appState.markLaunchScreensSeen();
                _openFirstPuzzle(context);
              },
            );
          } else if (_appState.pendingReleaseNotes case final notes
              when notes.isNotEmpty) {
            view = WhatsNewScreen(
              key: const ValueKey('whats_new_view'),
              notes: notes,
              onDone: _appState.markLaunchScreensSeen,
            );
          } else {
            view = HomeScreen(
              key: const ValueKey('home_view'),
              appState: _appState,
            );
          }
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: view,
          );
        },
      ),
    );
  }
}

class _SplashHighlight {
  const _SplashHighlight({
    required this.tag,
    required this.title,
    required this.body,
  });

  final String tag;
  final String title;
  final String body;
}

class KareliSplashView extends StatefulWidget {
  const KareliSplashView({
    super.key,
    this.duration = KonseptBulmacaApp.defaultSplashDuration,
    this.onSkip,
  });

  final Duration duration;
  final VoidCallback? onSkip;

  @override
  State<KareliSplashView> createState() => _KareliSplashViewState();
}

class _KareliSplashViewState extends State<KareliSplashView>
    with SingleTickerProviderStateMixin {
  static const List<String> _brandTiles = ['K', 'A', 'R', 'E', 'L', 'İ'];

  static const List<_SplashHighlight> _highlights = [
    _SplashHighlight(
      tag: 'KONSEPT DÜNYALARI',
      title: '5 Paket · 173 Bulmaca',
      body: 'Yeşilçam, İngilizce ve Türkçe anagram bulmacaları.',
    ),
    _SplashHighlight(
      tag: 'GÜNÜN BASKISI',
      title: 'Günün Bulmacası & Pazar Eki',
      body: 'Her gün taze bir bulmaca, pazar günleri 10×10 özel baskı.',
    ),
    _SplashHighlight(
      tag: 'ÖDÜL & SÖZLÜK',
      title: 'Kombo Altınları & Kelime Defteri',
      body: 'Art arda doğru cevaplarla altın kazan, İngilizce kelimeleri biriktir.',
    ),
  ];

  static const List<String> _monthsUpperTr = [
    'OCAK',
    'ŞUBAT',
    'MART',
    'NİSAN',
    'MAYIS',
    'HAZİRAN',
    'TEMMUZ',
    'AĞUSTOS',
    'EYLÜL',
    'EKİM',
    'KASIM',
    'ARALIK',
  ];

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _todayEditionDate() {
    final now = DateTime.now();
    return '${now.day} ${_monthsUpperTr[now.month - 1]} ${now.year}';
  }

  String _stageMessage(double t) {
    if (t < 0.34) return 'Bulmacalar hazırlanıyor...';
    if (t < 0.68) return 'Günün baskısı düzenleniyor...';
    return 'Kareler hazır, açılıyor...';
  }

  int _highlightIndex(double t) {
    if (t < 0.34) return 0;
    if (t < 0.68) return 1;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    const paper = BrandConfig.newsprintPaper;
    const ink = BrandConfig.newsprintInk;
    const brass = BrandConfig.primaryAmber;
    const brassBright = Color(0xFFE5A93B);
    const hairline = Color(0xFFD9CFBC);
    const inkSoft = Color(0xFF5C5349);
    const inkMuted = Color(0xFF8C8174);
    const cardBg = Color(0xFFFFFDF9);

    return Scaffold(
      backgroundColor: paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _NewsprintGridPainter()),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final t = _controller.value.clamp(0.0, 1.0);
                          final activeCard = _highlightIndex(t);
                          final highlight = _highlights[activeCard];
                          final litTiles = (1 + (t * _brandTiles.length).floor())
                              .clamp(1, _brandTiles.length);
                          final percent = (t * 100).round().clamp(0, 100);
                          final heroScale = 0.96 +
                              0.04 *
                                  Curves.easeOutCubic.transform(
                                    (t * 5).clamp(0.0, 1.0),
                                  );

                          return Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Üst gazete başlık şeridi (Masthead)
                              Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: ink, width: 2.0),
                                    bottom: BorderSide(color: ink, width: 0.9),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        'GÜNLÜK KARE BULMACA',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.4,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _todayEditionDate(),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                        color: brass,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Orta ana vitrin: Logo, başlık, K·A·R·E·L·İ kareleri ve öne çıkan kart
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 18),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Transform.scale(
                                      scale: heroScale,
                                      child: Container(
                                        width: 112,
                                        height: 112,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: cardBg,
                                          borderRadius:
                                              BorderRadius.circular(26),
                                          border: Border.all(
                                            color: ink,
                                            width: 1.8,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: ink.withValues(alpha: 0.12),
                                              blurRadius: 22,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(21),
                                          child: Image.asset(
                                            BrandConfig.iconAssetPath,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    const Text(
                                      BrandConfig.appName,
                                      style: TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.w900,
                                        color: ink,
                                        letterSpacing: -1.0,
                                        height: 1.0,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 26,
                                            height: 1.4,
                                            color: brass.withValues(alpha: 0.55),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            child: Text(
                                              'KLASİK GAZETE BULMACASI',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.5,
                                                color: inkSoft,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 26,
                                            height: 1.4,
                                            color: brass.withValues(alpha: 0.55),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    // Sırayla dolan K·A·R·E·L·İ bulmaca kareleri
                                    MediaQuery.withNoTextScaling(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(
                                          _brandTiles.length,
                                          (i) {
                                            final isLit = i < litTiles;
                                            final isLead = i == litTiles - 1;
                                            return Padding(
                                              padding: EdgeInsets.only(
                                                right:
                                                    i == _brandTiles.length - 1
                                                        ? 0
                                                        : 6,
                                              ),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 320,
                                                ),
                                                curve: Curves.easeOutCubic,
                                                width: 38,
                                                height: 38,
                                                decoration: BoxDecoration(
                                                  color: isLead
                                                      ? ink
                                                      : isLit
                                                          ? cardBg
                                                          : const Color(
                                                              0xFFE8E0D0,
                                                            ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: isLead
                                                        ? brassBright
                                                        : isLit
                                                            ? ink
                                                            : hairline,
                                                    width: isLead ? 1.8 : 1.3,
                                                  ),
                                                  boxShadow: isLit
                                                      ? [
                                                          BoxShadow(
                                                            color: ink
                                                                .withValues(
                                                              alpha: 0.08,
                                                            ),
                                                            blurRadius: 6,
                                                            offset:
                                                                const Offset(
                                                              0,
                                                              2,
                                                            ),
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                                child: Stack(
                                                  children: [
                                                    Positioned(
                                                      top: 2,
                                                      left: 4,
                                                      child: Text(
                                                        '${i + 1}',
                                                        style: TextStyle(
                                                          fontSize: 8.5,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          color: isLead
                                                              ? brassBright
                                                              : inkMuted,
                                                        ),
                                                      ),
                                                    ),
                                                    Center(
                                                      child: Text(
                                                        _brandTiles[i],
                                                        style: TextStyle(
                                                          fontSize: 17,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          color: isLead
                                                              ? brassBright
                                                              : isLit
                                                                  ? ink
                                                                  : inkMuted
                                                                      .withValues(
                                                                      alpha:
                                                                          0.45,
                                                                    ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // 7,5 sn boyunca dönüşümlü gazete bilgi kartı
                                    Container(
                                      width: double.infinity,
                                      constraints: const BoxConstraints(
                                        maxWidth: 360,
                                      ),
                                      padding: const EdgeInsets.fromLTRB(
                                        18,
                                        15,
                                        18,
                                        14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cardBg,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: hairline,
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: ink.withValues(alpha: 0.05),
                                            blurRadius: 16,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 350,
                                            ),
                                            switchInCurve: Curves.easeOut,
                                            switchOutCurve: Curves.easeIn,
                                            child: Column(
                                              key: ValueKey(activeCard),
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFFBF2E2,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    border: Border.all(
                                                      color: const Color(
                                                        0xFFE9D0A3,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    highlight.tag,
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      letterSpacing: 1.0,
                                                      color: brass,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 9),
                                                Text(
                                                  highlight.title,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w900,
                                                    color: ink,
                                                    letterSpacing: -0.2,
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  highlight.body,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: inkSoft,
                                                    height: 1.4,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: List.generate(
                                              _highlights.length,
                                              (i) {
                                                final selected =
                                                    i == activeCard;
                                                return AnimatedContainer(
                                                  duration: const Duration(
                                                    milliseconds: 240,
                                                  ),
                                                  margin: const EdgeInsets
                                                      .symmetric(horizontal: 3),
                                                  width: selected ? 18 : 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? ink
                                                        : hairline,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      99,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Alt ilerleme çubuğu & yayıncı künyesi
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 360),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            widget.onSkip == null
                                                ? _stageMessage(t)
                                                : 'Bulmacalar hazır.',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: inkSoft,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (widget.onSkip != null)
                                          TextButton(
                                            onPressed: widget.onSkip,
                                            style: TextButton.styleFrom(
                                              foregroundColor: ink,
                                              textStyle: Theme.of(context)
                                                  .textTheme
                                                  .labelLarge
                                                  ?.copyWith(fontWeight: FontWeight.w800),
                                            ),
                                            child: const Text('Oyuna geç'),
                                          )
                                        else
                                          Text(
                                            '%$percent',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: brass,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: LinearProgressIndicator(
                                        value: t,
                                        minHeight: 5.5,
                                        backgroundColor: hairline,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                          ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      '${BrandConfig.developerName} · ${BrandConfig.versionLabel}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                        color: inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Gazete bulmaca kâğıdı dokusunu çok hafif kare ızgarayla çizer.
class _NewsprintGridPainter extends CustomPainter {
  const _NewsprintGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = BrandConfig.newsprintInk.withValues(alpha: 0.038)
      ..strokeWidth = 1.0;
    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    // Köşelerde gazete kare bulmacasını çağrıştıran iki soluk siyah kare
    final blockPaint = Paint()
      ..color = BrandConfig.newsprintInk.withValues(alpha: 0.04);
    canvas.drawRect(const Rect.fromLTWH(step, step * 2, step, step), blockPaint);
    canvas.drawRect(
      Rect.fromLTWH(size.width - step * 2, size.height - step * 3, step, step),
      blockPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ErrorRetryView extends StatelessWidget {
  const _ErrorRetryView({
    super.key,
    required this.message,
    required this.onRetry,
  });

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
