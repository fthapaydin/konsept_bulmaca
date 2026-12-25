import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/economy/hint_pricing.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/share_card_formatter.dart';
import '../models/puzzle_models.dart';
import '../services/external_url_service.dart';
import '../state/app_state.dart';
import '../state/game_controller.dart';
import '../utils/turkish_text.dart';
import '../widgets/background_canvas.dart';
import '../widgets/clue_banner.dart';
import '../widgets/completion_dialog.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/crossword_grid.dart';
import '../widgets/game_keyboard.dart';
import '../widgets/game_rules_sheet.dart';
import '../widgets/rewards_center_sheet.dart';
import 'background_gallery_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.puzzle,
    required this.storageKey,
    required this.language,
    required this.packTitle,
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceColor,
    required this.isDaily,
    required this.appState,
    this.dailyDateKey,
    this.rewardMultiplier = 1,
    this.isSunday = false,
    this.pack,
    this.levelIndex,
  });

  final CrosswordPuzzle puzzle;
  final String storageKey;
  final String language;
  final String packTitle;
  final Color primaryColor;
  final Color secondaryColor;
  final Color surfaceColor;
  final bool isDaily;
  final String? dailyDateKey;
  final int rewardMultiplier;

  /// Pazar Eki: tarihli özel bulmaca (seviye numarası gösterilmez).
  final bool isSunday;
  final AppState appState;
  final ConceptPack? pack;
  final int? levelIndex;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameController _controller;
  final FocusNode _focusNode = FocusNode();

  /// İpucu geri bildirimi: klavyeyi kapatan alt bildirim (SnackBar) yerine
  /// ızgaranın üstündeki kısa şeritte gösterilir.
  HintFeedback? _hintToast;
  Timer? _hintToastTimer;

  /// Açık olan bekleme pencerelerinin sayısı (mağaza, kurallar, onay...).
  /// Uygulama arka plandan dönse bile bu pencereler açıkken süre işlemez.
  int _pauseHolds = 0;
  late List<String> _poolTiles;
  final List<int> _pickedTiles = [];
  String _anagramMessage = '';
  bool _submittingAnagram = false;
  bool get _isAnagram => _controller.puzzle.isAnagram;

  bool get _hasNextLevel =>
      widget.pack != null &&
      widget.levelIndex != null &&
      widget.levelIndex! + 1 < widget.pack!.levels.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = GameController(
      puzzle: widget.puzzle,
      storageKey: widget.storageKey,
      language: widget.language,
      isDaily: widget.isDaily,
      dailyDateKey: widget.dailyDateKey,
      rewardMultiplier: widget.rewardMultiplier,
      appState: widget.appState,
      onPuzzleCompleted: _handlePuzzleCompleted,
    );
    _poolTiles = _controller.puzzle.letterPool.split('');
  }

  void _pickAnagramTile(int index) {
    if (_submittingAnagram ||
        _controller.isCompleted ||
        _pickedTiles.contains(index)) {
      return;
    }
    widget.appState.feedback.keyTap();
    setState(() {
      _pickedTiles.add(index);
      _anagramMessage = '';
    });
  }

  void _removeAnagramTile() {
    if (_submittingAnagram || _pickedTiles.isEmpty) return;
    widget.appState.feedback.backspaceTap();
    setState(() => _pickedTiles.removeLast());
  }

  void _clearAnagramWord() {
    if (_submittingAnagram) return;
    setState(() {
      _pickedTiles.clear();
      _anagramMessage = '';
    });
  }

  void _shuffleAnagramPool() {
    if (_submittingAnagram) return;
    widget.appState.feedback.cellSelect();
    setState(() {
      _pickedTiles.clear();
      _poolTiles.shuffle();
      _anagramMessage = '';
    });
  }

  Future<void> _submitAnagram() async {
    if (_submittingAnagram || _pickedTiles.length < 3) return;
    final word = _pickedTiles.map((index) => _poolTiles[index]).join();
    setState(() => _submittingAnagram = true);
    try {
      final result = await _controller.submitAnagramWord(word);
      // İşlenemeyen gönderimde oyuncunun dizdiği harfler silinmesin.
      if (!mounted || result == AnagramWordResult.ignored) return;
      if (result == AnagramWordResult.notOnBoard) {
        widget.appState.feedback.errorPulse();
      } else if (result != AnagramWordResult.solved) {
        widget.appState.feedback.cellSelect();
      }
      setState(() {
        _pickedTiles.clear();
        _anagramMessage = switch (result) {
          AnagramWordResult.solved => '$word bulundu!',
          AnagramWordResult.alreadySolved => 'Bu kelime zaten bulundu.',
          AnagramWordResult.bonus => 'Ek kelime! Tahtada yer almıyor.',
          AnagramWordResult.notOnBoard => 'Bu kelime bu tahtada yer almıyor.',
          AnagramWordResult.ignored => '',
        };
      });
    } finally {
      if (mounted) setState(() => _submittingAnagram = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _controller.pauseTimer();
    } else if (state == AppLifecycleState.resumed && _pauseHolds == 0) {
      _controller.resumeTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.pauseTimer(silent: true);
    _controller.dispose();
    _hintToastTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _handlePuzzleCompleted(CompletionReward reward) {
    if (!mounted) return;
    unawaited(widget.appState.prepareStoreReview(reward));
    Future<void>.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dCtx) => CompletionDialog(
          title: widget.isDaily
              ? 'Günün Bulmacası'
              : widget.isSunday
                  ? 'Pazar Eki'
                  : '${widget.packTitle} · Seviye ${widget.puzzle.level}',
          wordCount: _controller.puzzle.entries.length,
          reward: reward,
          primaryColor: widget.primaryColor,
          hasNextLevel: _hasNextLevel,
          hasMistakeCheck: !_isAnagram,
          onNextLevel: () {
            unawaited(widget.appState.requestStoreReviewIfReady());
            Navigator.of(dCtx).pop();
            final nextIdx = widget.levelIndex! + 1;
            final nextPuzzle = widget.pack!.levels[nextIdx];
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => GameScreen(
                  puzzle: nextPuzzle,
                  storageKey: nextPuzzle.id,
                  language: widget.language,
                  packTitle: widget.packTitle,
                  primaryColor: widget.primaryColor,
                  secondaryColor: widget.secondaryColor,
                  surfaceColor: widget.surfaceColor,
                  isDaily: false,
                  appState: widget.appState,
                  pack: widget.pack,
                  levelIndex: nextIdx,
                ),
              ),
            );
          },
          onBackToMap: () {
            unawaited(widget.appState.requestStoreReviewIfReady());
            Navigator.of(dCtx).pop();
            Navigator.of(context).pop();
          },
          onShare: () async {
            final datedTitle = widget.isSunday ? 'Pazar Eki' : 'Günün Bulmacası';
            final header = widget.isDaily || widget.isSunday
                ? (widget.dailyDateKey != null
                    ? '$datedTitle (${widget.dailyDateKey})'
                    : datedTitle)
                : '${widget.packTitle} • Sv. ${widget.puzzle.level}';
            final shareText = ShareCardFormatter.formatPuzzleResult(
              headerLabel: header,
              puzzle: _controller.puzzle,
              hintOrLockedCells: _controller.lockedCellsSnapshot,
              elapsedSeconds: reward.elapsedSeconds,
              stars: reward.stars,
              maxCombo: reward.maxCombo,
              hintsUsed: _controller.hintsUsed,
              dailyStreak: widget.isDaily ? widget.appState.dailyStreak : null,
            );
            final opened = await ExternalUrlService.shareText(
              shareText,
              subject: 'Kareli • $header',
            );
            if (!opened && mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      'Sonuç panoya kopyalandı.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    backgroundColor: AppPalette.inkFill,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            }
          },
          onApplyBackground: (bg) async {
            await widget.appState.selectBackground(bg.id);
            if (mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text('${bg.name} seçildi.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            }
          },
        ),
      );
    });
  }

  void _showHintFeedback(HintFeedback fb) {
    if (!mounted) return;
    _hintToastTimer?.cancel();
    setState(() => _hintToast = fb);
    _hintToastTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => _hintToast = null);
    });
  }

  /// Izgara üstündeki tek bildirim şeridi. Öncelik: hata > ipucu > doğru kelime.
  Widget _buildFloatingBanner() {
    final error = _controller.activeErrorBanner;
    final toast = _hintToast;
    final solved = _controller.recentSolvedBanner;

    String? text;
    Color color = AppPalette.ink;
    if (error != null) {
      text = error;
      color = AppPalette.error;
    } else if (toast != null) {
      text = toast.message;
      color = toast.status == HintStatus.insufficientCoins
          ? AppPalette.error
          : AppPalette.ink;
    } else if (solved != null) {
      text = solved;
      color = AppPalette.correct;
    }
    if (text == null) return const SizedBox.shrink();

    return Container(
      key: ValueKey<String>('banner_$text'),
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        maxLines: 2,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
  }

  void _onPhysicalKey(KeyEvent event) {
    final key = event.logicalKey;
    if (_isAnagram) {
      if (event is! KeyDownEvent) return;
      if (key == LogicalKeyboardKey.backspace) {
        _removeAnagramTile();
      } else if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        unawaited(_submitAnagram());
      } else {
        final letter = TurkishText.normalizeLetter(
          event.character ?? '', language: 'tr',
        );
        for (var i = 0; i < _poolTiles.length; i++) {
          if (_poolTiles[i] == letter && !_pickedTiles.contains(i)) {
            _pickAnagramTile(i);
            break;
          }
        }
      }
      return;
    }
    // Silme basılı tutulunca tekrarlasın (KeyRepeatEvent)
    if (key == LogicalKeyboardKey.backspace &&
        (event is KeyDownEvent || event is KeyRepeatEvent)) {
      _controller.backspace();
      return;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    final arrow = switch (key) {
      LogicalKeyboardKey.arrowUp => (-1, 0),
      LogicalKeyboardKey.arrowDown => (1, 0),
      LogicalKeyboardKey.arrowLeft => (0, -1),
      LogicalKeyboardKey.arrowRight => (0, 1),
      _ => null,
    };
    if (arrow != null) {
      _controller.moveSelection(arrow.$1, arrow.$2);
      return;
    }
    if (event is! KeyDownEvent) return;
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      _controller.nextClue();
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      _controller.toggleDirection();
      return;
    }
    final char = event.character;
    if (char != null && char.isNotEmpty) {
      _controller.inputLetter(char);
    }
  }

  /// Oyuncu tahtadan uzaklaşan bir pencere (mağaza, tema, onay) açtığında
  /// kronometreyi durdurur; en iyi süreler bu bekleme ile bozulmaz.
  Future<T?> _withTimerPaused<T>(Future<T?> Function() open) async {
    _pauseHolds++;
    _controller.pauseTimer(silent: true);
    try {
      return await open();
    } finally {
      _pauseHolds--;
      if (mounted && _pauseHolds == 0) {
        _controller.resumeTimer();
        // Pencere kapanınca fiziksel klavye odağı oyuna geri dönsün
        _focusNode.requestFocus();
      }
    }
  }

  Future<void> _confirmReset() async {
    final yes = await _withTimerPaused(() => showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulmacayı Temizle?'),
        content: Text(
          widget.isDaily && !_controller.isReplay
              ? 'Harfler silinecek. Süre, ipuçları ve hatalar korunacak.'
              : 'Yazdığın harfler ve süre silinecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.primaryColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Temizle'),
          ),
        ],
      ),
    ));
    if (yes == true) {
      if (_isAnagram) _clearAnagramWord();
      await _controller.resetBoard();
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onPhysicalKey,
      child: ListenableBuilder(
        listenable: Listenable.merge([_controller, widget.appState]),
        builder: (context, _) {
          final activeBg = widget.appState.selectedBackground;
          final isDark = activeBg.isDark;

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  BackgroundCanvas(
                    background: activeBg,
                    conceptSurfaceColor: AppPalette.paper,
                    conceptPrimaryColor: AppPalette.brass,
                    child: SafeArea(
                      child: Column(
                        children: [
                          _buildTopBar(isDark: isDark),
                          LinearProgressIndicator(
                            value: _controller.completionProgress,
                            minHeight: 3.0,
                            backgroundColor: isDark
                                ? Colors.white12
                                : AppPalette.hairline,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isDark ? AppPalette.brassBright : AppPalette.brass,
                            ),
                          ),
                          Expanded(
                            child: Stack(
                              children: [
                                Padding(
                                  // Üstte kombo şeridi için sabit boşluk bırakılır;
                                  // kombo açılıp kapandığında tahta yüksekliği değişmez.
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 28, 12, 8),
                                  child: CrosswordGrid(
                                    controller: _controller,
                                    primaryColor: AppPalette.gridAccent,
                                    secondaryColor: AppPalette.gridInk,
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: IgnorePointer(
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      child: _controller.wordComboCount >= 1
                                          ? _buildComboStrip(isDark: isDark)
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: _controller.wordComboCount >= 1
                                      ? 30
                                      : 6,
                                  left: 0,
                                  right: 0,
                                  child: IgnorePointer(
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        transitionBuilder: (child, anim) =>
                                            ScaleTransition(
                                          scale: CurvedAnimation(
                                            parent: anim,
                                            curve: Curves.easeOutBack,
                                          ),
                                          child: FadeTransition(
                                            opacity: anim,
                                            child: child,
                                          ),
                                        ),
                                        child: _buildFloatingBanner(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!_isAnagram)
                            ClueBanner(
                              entry: _controller.activeEntry,
                              crossingEntry: _controller.crossingEntry,
                              letterPattern: _controller.activeEntryPattern,
                              solvedCount: _controller.solvedWordsCount,
                              totalCount: _controller.puzzle.entries.length,
                              primaryColor: AppPalette.brass,
                              onPrevious: _controller.previousClue,
                              onNext: _controller.nextClue,
                              onSelectCrossing: _controller.toggleDirection,
                              onOpenAllClues: () => showAllCluesSheet(
                                context: context,
                                controller: _controller,
                                primaryColor: AppPalette.brass,
                              ),
                            ),
                          const SizedBox(height: 8),
                          _buildJokerBar(),
                          const SizedBox(height: 6),
                          if (_isAnagram)
                            _buildAnagramInput()
                          else
                            GameKeyboard(
                              language: widget.language,
                              primaryColor: AppPalette.brass,
                              activeDirection: _controller.direction,
                              isDark: isDark,
                              useTurkishF: widget.appState.useTurkishFKeyboard,
                              onLetter: _controller.inputLetter,
                              onBackspace: _controller.backspace,
                              onClearWord: _controller.clearActiveWordEditableCells,
                              onToggleDirection: _controller.toggleDirection,
                            ),
                        ],
                      ),
                    ),
                  ),
                  ConfettiOverlay(active: _controller.isCompleted),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar({required bool isDark}) {
    final subtitle = widget.isDaily || widget.isSunday
        ? widget.puzzle.gridSizeLabel
        : widget.pack == null
            ? widget.puzzle.gridSizeLabel
            : 'Seviye ${widget.puzzle.level} · ${widget.puzzle.title}';

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 6, 6),
      color: isDark
          ? AppPalette.inkFill.withValues(alpha: 0.90)
          : AppPalette.card.withValues(alpha: 0.96),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            color: isDark ? Colors.white : AppPalette.ink,
            tooltip: 'Geri',
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.packTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppPalette.ink,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppPalette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          if (widget.appState.showTimerEnabled) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : AppPalette.cardMuted,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: isDark ? Colors.white12 : AppPalette.hairline,
                ),
              ),
              child: Text(
                TurkishText.formatDuration(_controller.elapsedSeconds),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: isDark ? Colors.white : AppPalette.ink,
                ),
              ),
            ),
            const SizedBox(width: 5),
          ],
          ListenableBuilder(
            listenable: widget.appState,
            builder: (context, _) {
              final soundOn = widget.appState.soundEnabled;
              return IconButton(
                onPressed: () => widget.appState.toggleSound(!soundOn),
                icon: Icon(
                  soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  size: 19,
                ),
                color: isDark ? Colors.white70 : AppPalette.inkSoft,
                tooltip: soundOn ? 'Sesi Kapat' : 'Sesi Aç',
                visualDensity: VisualDensity.compact,
              );
            },
          ),
          // Anagramda bulunan kelime kalıcıdır; geri alınacak harf yoktur.
          if (!_isAnagram)
            IconButton(
              onPressed: _controller.canUndo ? _controller.undo : null,
              icon: const Icon(Icons.undo_rounded, size: 19),
              color: isDark ? Colors.white70 : AppPalette.inkSoft,
              disabledColor: isDark
                  ? Colors.white24
                  : AppPalette.inkMuted.withValues(alpha: 0.4),
              tooltip: 'Geri Al',
              visualDensity: VisualDensity.compact,
            ),
          // Sık kullanılmayan işlemler tek menüde: üst çubuk sade kalsın
          PopupMenuButton<_GameMenuAction>(
            tooltip: 'Diğer',
            icon: Icon(
              Icons.more_vert_rounded,
              size: 20,
              color: isDark ? Colors.white70 : AppPalette.inkSoft,
            ),
            color: AppPalette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: AppPalette.hairline),
            ),
            onSelected: (action) {
              switch (action) {
                case _GameMenuAction.shop:
                  _withTimerPaused(
                    () => showRewardsCenterSheet(
                      context,
                      widget.appState,
                      initialTab: 1,
                    ),
                  );
                case _GameMenuAction.background:
                  _withTimerPaused(
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            BackgroundGalleryScreen(appState: widget.appState),
                      ),
                    ),
                  );
                case _GameMenuAction.rules:
                  _withTimerPaused(() => showGameRulesSheet(context));
                case _GameMenuAction.reset:
                  _confirmReset();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _GameMenuAction.shop,
                child: Text('Mağaza • ${widget.appState.coins} Altın'),
              ),
              const PopupMenuItem(
                value: _GameMenuAction.background,
                child: Text('Arka Plan'),
              ),
              const PopupMenuItem(
                value: _GameMenuAction.rules,
                child: Text('Oyun Kuralları'),
              ),
              const PopupMenuItem(
                value: _GameMenuAction.reset,
                child: Text('Bulmacayı Temizle'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComboStrip({required bool isDark}) {
    final combo = _controller.wordComboCount;
    final next = _controller.nextComboReward;

    return Container(
      key: const ValueKey('combo_strip'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: AppPalette.inkFill,
      child: Text(
        _controller.isReplay
            ? '$combo× kombo (ödülsüz tekrar)'
            : combo >= 2
                ? '$combo× kombo · sıradaki +${next.coins} altın'
                : 'Kombo başladı · sıradaki +${next.coins} altın',
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppPalette.brassBright,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
        ),
      ),
    );
  }

  Widget _buildJokerBar() {
    final letterTickets = widget.appState.letterHintTickets;
    final wordTickets = widget.appState.wordHintTickets;
    final checkTickets = widget.appState.checkHintTickets;
    final hasWrong = _controller.hasWrongCompletedWord;

    String price(int coins) {
      final points = coins * HintPricingCurve.scorePerCoin;
      return widget.appState.coins < coins && widget.appState.score >= points
          ? '$points P'
          : '$coins';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: _JokerButton(
              label: 'Harf',
              cost: letterTickets > 0
                  ? '×$letterTickets'
                  : price(_controller.nextLetterHintCoins),
              isTicketBadge: letterTickets > 0,
              color: AppPalette.ink,
              onTap: () async {
                final fb = await _controller.revealSelectedCell();
                _showHintFeedback(fb);
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _JokerButton(
              label: 'Kelime',
              cost: wordTickets > 0
                  ? '×$wordTickets'
                  : price(_controller.nextWordHintCoins),
              isTicketBadge: wordTickets > 0,
              color: AppPalette.ink,
              onTap: () async {
                final fb = await _controller.revealActiveWord();
                _showHintFeedback(fb);
              },
            ),
          ),
          if (!_isAnagram) ...[
            const SizedBox(width: 6),
            Expanded(
              child: _JokerButton(
                label: 'Kontrol',
                cost: checkTickets > 0
                    ? '×$checkTickets'
                    : price(_controller.nextCheckHintCoins),
                isTicketBadge: checkTickets > 0,
                color: hasWrong ? AppPalette.error : AppPalette.ink,
                highlightBorder: hasWrong,
                onTap: () async {
                  final fb = await _controller.checkMistakes();
                  _showHintFeedback(fb);
                },
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _JokerButton(
                label: 'Sorular',
                cost: '${_controller.solvedWordsCount}/${_controller.puzzle.entries.length}',
                isTicketBadge: false,
                isNeutralBadge: true,
                color: AppPalette.inkSoft,
                onTap: () => showAllCluesSheet(
                  context: context,
                  controller: _controller,
                  primaryColor: AppPalette.brass,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnagramTile(int index, {required bool enabled}) {
    final usable =
        enabled && !_submittingAnagram && !_pickedTiles.contains(index);
    return FilledButton(
      key: ValueKey('anagram_tile_$index'),
      onPressed: usable ? () => _pickAnagramTile(index) : null,
      style: FilledButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: AppPalette.inkFill,
        foregroundColor: AppPalette.brassBright,
        // Kullanılan harf koyu temada da belirgin sönsün.
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: AppPalette.inkMuted.withValues(alpha: 0.45),
        side: BorderSide(color: AppPalette.hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Text(
        _poolTiles[index],
        textScaler: TextScaler.noScaling,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _buildAnagramInput() {
    final word = _pickedTiles.map((index) => _poolTiles[index]).join();
    final found =
        '${_controller.solvedWordsCount}/${_controller.puzzle.entries.length}';
    final done = _controller.isCompleted;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sayaç ve son gönderimin sonucu tek satırda: tahtaya yer kalır.
          Text(
            _anagramMessage.isEmpty ? '$found kelime bulundu' : '$found · $_anagramMessage',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppPalette.inkMuted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            word.isEmpty ? 'Harflerden kelime oluştur' : word,
            key: const ValueKey('anagram_word'),
            style: TextStyle(
              color: AppPalette.ink,
              fontWeight: FontWeight.w900,
              fontSize: 21,
              letterSpacing: word.isEmpty ? 0 : 3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          // Harfler her ekranda tek satıra sığar.
          LayoutBuilder(
            builder: (context, constraints) {
              final count = _poolTiles.length;
              final width = ((constraints.maxWidth - 4 * (count - 1)) / count)
                  .clamp(0.0, 44.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  for (var i = 0; i < count; i++)
                    SizedBox(
                      width: width,
                      height: 44,
                      child: _buildAnagramTile(i, enabled: !done),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              IconButton(
                tooltip: 'Harfleri karıştır',
                onPressed: done || _submittingAnagram ? null : _shuffleAnagramPool,
                icon: const Icon(Icons.shuffle),
              ),
              IconButton(
                tooltip: 'Son harfi sil',
                onPressed: _pickedTiles.isEmpty ? null : _removeAnagramTile,
                icon: const Icon(Icons.backspace_outlined),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: _pickedTiles.length < 3 || _submittingAnagram
                      ? null : _submitAnagram,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Kelimeyi gönder'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JokerButton extends StatelessWidget {
  const _JokerButton({
    required this.label,
    required this.cost,
    required this.isTicketBadge,
    required this.color,
    required this.onTap,
    this.highlightBorder = false,
    this.isNeutralBadge = false,
  });

  final String label;
  final String? cost;
  final bool isTicketBadge;
  final Color color;
  final VoidCallback onTap;
  final bool highlightBorder;
  final bool isNeutralBadge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlightBorder ? AppPalette.errorSoft : AppPalette.card,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlightBorder
                  ? AppPalette.errorBorder
                  : AppPalette.hairline,
              width: 1.2,
            ),
          ),
          // Büyük yazı ayarında etiket kesilmek yerine sığacak kadar küçülür.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              if (cost != null) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: isNeutralBadge
                        ? AppPalette.cardMuted
                        : isTicketBadge
                            ? AppPalette.correctSoft
                            : AppPalette.brassSoft,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    cost!,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: isNeutralBadge
                          ? AppPalette.inkSoft
                          : isTicketBadge
                              ? AppPalette.correct
                              : AppPalette.brass,
                    ),
                  ),
                ),
              ],
            ],
          ),
          ),
        ),
      ),
    );
  }
}

enum _GameMenuAction { shop, background, rules, reset }
