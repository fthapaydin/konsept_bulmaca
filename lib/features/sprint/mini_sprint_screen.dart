import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/share_card_formatter.dart';
import '../../models/puzzle_models.dart';
import '../../services/external_url_service.dart';
import '../../state/app_state.dart';
import '../../state/game_controller.dart';
import '../../utils/turkish_text.dart';
import '../../widgets/background_canvas.dart';
import '../../widgets/clue_banner.dart';
import '../../widgets/confetti_overlay.dart';
import '../../widgets/crossword_grid.dart';
import '../../widgets/game_keyboard.dart';

/// 90 Saniyede ardışık 5×5 mini bulmaca çözme hız modu (Mini Sprint).
class MiniSprintScreen extends StatefulWidget {
  const MiniSprintScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<MiniSprintScreen> createState() => _MiniSprintScreenState();
}

class _MiniSprintScreenState extends State<MiniSprintScreen>
    with WidgetsBindingObserver {
  static const int _initialSeconds = 90;
  static const int _wordBonusSeconds = 5;
  static const int _boardBonusSeconds = 15;
  static const int _skipPenaltySeconds = 5;

  late List<SprintPuzzleItem> _deck;
  int _deckIndex = 0;
  GameController? _boardController;
  Timer? _countdownTimer;

  int _remainingSeconds = _initialSeconds;
  int _sprintScore = 0;

  int _puzzlesSolved = 0;
  int _wordsSolved = 0;
  int _currentCombo = 0;
  int _maxCombo = 0;
  bool _isFinished = false;
  /// Çözülen tahtadan sonrakine geçiş (350 ms) sürerken pas/yazma engellenir.
  bool _transitioning = false;
  /// Uygulama arka plandayken veya çıkış onayı açıkken süre durur.
  bool _paused = false;

  /// Çıkış onayı açıkken uygulamaya dönülse de geri sayım başlamaz.
  bool _exitDialogOpen = false;
  String? _bonusFlashText;
  Timer? _bonusFlashTimer;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startNewRun();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _pauseCountdown();
    } else if (state == AppLifecycleState.resumed && !_exitDialogOpen) {
      _resumeCountdown();
    }
  }

  void _pauseCountdown() {
    if (_isFinished || _paused) return;
    _paused = true;
    _countdownTimer?.cancel();
  }

  void _resumeCountdown() {
    if (_isFinished || !_paused || _deck.isEmpty) return;
    _paused = false;
    _startCountdown();
  }

  bool get _hasRunProgress => _sprintScore > 0 || _wordsSolved > 0;

  /// Tur ortasında çıkarken kazanılanlar kaybolmasın diye onay ister.
  Future<void> _confirmExit() async {
    if (_isFinished || !_hasRunProgress) {
      Navigator.of(context).pop();
      return;
    }
    _pauseCountdown();
    _exitDialogOpen = true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sprintten çıkılsın mı?'),
        content: Text(
          'Bu turdaki $_sprintScore skoru ve varsa rekor ödülü kaydedilmeyecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Devam Et'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppPalette.inkFill),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (!mounted) return;
    if (leave == true) {
      _isFinished = true;
      Navigator.of(context).pop();
    } else {
      _resumeCountdown();
    }
  }

  void _startNewRun() {
    _countdownTimer?.cancel();
    _bonusFlashTimer?.cancel();
    _boardController?.dispose();

    final bankItems = List<SprintPuzzleItem>.from(
      widget.appState.sprintBank?.items ?? const [],
    );
    // Havuzu, oyuncunun ZATEN ÇÖZDÜĞÜ 5×5 paket bölümleriyle zenginleştir
    // (çözülmemiş/kilitli bölümlerin cevapları sprintte ele verilmesin).
    for (final pack in widget.appState.packs) {
      if (pack.moduleId == "anagram") continue;
      for (final lvl in pack.levels) {
        if (lvl.rows == 5 &&
            lvl.cols == 5 &&
            widget.appState.isLevelCompleted(lvl)) {
          bankItems.add(
            SprintPuzzleItem(
              language: pack.language,
              primaryColor: pack.primaryColor,
              secondaryColor: pack.secondaryColor,
              surfaceColor: pack.surfaceColor,
              puzzle: lvl,
            ),
          );
        }
      }
    }
    bankItems.shuffle(math.Random());

    _deck = bankItems;
    _deckIndex = 0;
    _remainingSeconds = _initialSeconds;
    _sprintScore = 0;
    _puzzlesSolved = 0;
    _wordsSolved = 0;
    _currentCombo = 0;
    _maxCombo = 0;
    _isFinished = false;
    _transitioning = false;
    _paused = false;
    _bonusFlashText = null;

    _loadCurrentBoard();
    if (_deck.isNotEmpty) _startCountdown();
  }


  void _loadCurrentBoard() {
    _boardController?.dispose();
    if (_deck.isEmpty) return;
    final item = _deck[_deckIndex % _deck.length];
    _boardController = GameController(
      puzzle: item.puzzle,
      storageKey: 'sprint_session_${_deckIndex}_${item.puzzle.id}',
      language: item.language,
      isDaily: false,
      appState: widget.appState,
      persistSession: false,
      enableInternalTimer: false,
      initialComboCount: _currentCombo,
      onWordSolved: (newCombo, coins, score, words) {
        if (!mounted || _isFinished) return;
        setState(() {
          _wordsSolved += words;
          _currentCombo = newCombo;
          if (newCombo > _maxCombo) _maxCombo = newCombo;
          _sprintScore += score;
          _remainingSeconds = (_remainingSeconds + words * _wordBonusSeconds).clamp(0, 180);
        });
        _showBonusFlash('+${words * _wordBonusSeconds} sn · $newCombo× kombo · +$score puan');
      },
      onPuzzleCompleted: (_) {
        if (!mounted || _isFinished) return;
        setState(() {
          _puzzlesSolved++;
          _sprintScore += 100;
          _remainingSeconds =
              (_remainingSeconds + _boardBonusSeconds).clamp(0, 180);
          _transitioning = true;
        });
        _showBonusFlash('Bulmaca bitti! +$_boardBonusSeconds sn, +100 puan');
        Future<void>.delayed(const Duration(milliseconds: 350), () {
          if (!mounted || _isFinished) return;
          setState(() {
            _transitioning = false;
            _deckIndex++;
            // Tahtada yanlış kelimeyle sıfırlanan kombo yeni tahtaya eski
            // değeriyle taşınmasın.
            _currentCombo = _boardController?.wordComboCount ?? _currentCombo;
            _loadCurrentBoard();
          });
        });
      },
    );
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isFinished || _paused) return;
      if (_remainingSeconds <= 1) {
        setState(() {
          _remainingSeconds = 0;
          _isFinished = true;
        });
        _countdownTimer?.cancel();
        _finishSprint();
      } else {
        setState(() {
          _remainingSeconds--;
        });
        if (_remainingSeconds <= 12) {
          widget.appState.feedback.sprintTick();
        }
      }
    });
  }

  Future<void> _finishSprint() async {
    widget.appState.feedback.puzzleSolved();
    final walletReward = widget.appState.sprintRewardFor(_sprintScore);
    final isNewRecord = await widget.appState.recordSprintResult(
      sprintScore: _sprintScore,
      puzzlesSolved: _puzzlesSolved,
      maxCombo: _maxCombo,
    );
    if (!mounted) return;
    final sprintRoute = ModalRoute.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      // Sistem geri tuşu sonuç penceresini kapatıp turu ölü bırakmasın
      builder: (dCtx) => PopScope(
        canPop: false,
        child: Dialog(
        backgroundColor: AppPalette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppPalette.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.brassSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppPalette.brassBorder),
                ),
                child: Text(
                  isNewRecord && _sprintScore > 0
                      ? 'Yeni rekor'
                      : 'Süre doldu',
                  style: TextStyle(
                    color: AppPalette.brass,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$_sprintScore Puan',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.ink,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _SprintStat(
                      value: '$_puzzlesSolved',
                      label: 'Bulmaca',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SprintStat(
                      value: '$_maxCombo×',
                      label: 'En İyi Kombo',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SprintStat(
                      value: '+${walletReward.coins}',
                      label: 'Altın',
                      highlight: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$_wordsSolved kelime · Rekor ${widget.appState.bestSprintScore} · +${walletReward.score} cüzdan puanı',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.inkMuted,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(dCtx).pop();
                    setState(_startNewRun);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.inkFill,
                    foregroundColor: AppPalette.brassBright,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Tekrar Oyna',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final shareText = ShareCardFormatter.formatSprintResult(
                      score: _sprintScore,
                      puzzlesSolved: _puzzlesSolved,
                      wordsSolved: _wordsSolved,
                      maxCombo: _maxCombo,
                      isNewRecord: isNewRecord && _sprintScore > 0,
                    );
                    final opened = await ExternalUrlService.shareText(
                      shareText,
                      subject: 'Kareli • Mini Sprint',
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
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppPalette.brass,
                    backgroundColor: AppPalette.brassSoft,
                    side: BorderSide(color: AppPalette.brassBorder),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Sonucu Paylaş',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    // Süre dolarken açık kalan Sorular sayfasını da kapatıp
                    // sprint ekranından çık.
                    final nav = Navigator.of(context);
                    nav.popUntil(
                      (route) => route == sprintRoute || route.isFirst,
                    );
                    if (sprintRoute != null && sprintRoute.isCurrent) {
                      nav.pop();
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Ana Menüye Dön',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  void _skipCurrentBoard() {
    if (_isFinished || _paused || _transitioning || _deck.isEmpty) return;
    widget.appState.feedback.errorPulse();
    if (_remainingSeconds <= _skipPenaltySeconds) {
      setState(() {
        _remainingSeconds = 0;
        _isFinished = true;
      });
      _countdownTimer?.cancel();
      unawaited(_finishSprint());
      return;
    }
    setState(() {
      _currentCombo = 0;
      _remainingSeconds -= _skipPenaltySeconds;
      _deckIndex++;
      _loadCurrentBoard();
    });
    _showBonusFlash('Pas geçildi (-$_skipPenaltySeconds sn)');
  }

  void _showBonusFlash(String text) {
    _bonusFlashTimer?.cancel();
    setState(() => _bonusFlashText = text);
    _bonusFlashTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() => _bonusFlashText = null);
    });
  }

  void _onPhysicalKey(KeyEvent event) {
    if (_isFinished || _paused || _transitioning) return;
    final ctrl = _boardController;
    if (ctrl == null) return;
    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        (event is KeyDownEvent || event is KeyRepeatEvent)) {
      ctrl.backspace();
      return;
    }
    if (event is! KeyDownEvent) return;
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      ctrl.moveSelection(-1, 0);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      ctrl.moveSelection(1, 0);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      ctrl.moveSelection(0, -1);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      ctrl.moveSelection(0, 1);
    } else if (event.logicalKey == LogicalKeyboardKey.space) {
      ctrl.toggleDirection();
    } else if (event.character != null && event.character!.isNotEmpty) {
      ctrl.inputLetter(event.character!);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _bonusFlashTimer?.cancel();
    _boardController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _boardController;
    if (ctrl == null || _deck.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mini Sprint')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Mini Sprint için önce paketlerden birkaç 5×5 bulmaca çöz.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final currentItem = _deck[_deckIndex % _deck.length];
    final activeBg = widget.appState.selectedBackground;
    final isDark = activeBg.isDark;
    final lowTime = _remainingSeconds <= 15;

    return PopScope(
      canPop: _isFinished || !_hasRunProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onPhysicalKey,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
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
                  child: ListenableBuilder(
                    listenable: Listenable.merge([ctrl, widget.appState]),
                    builder: (context, _) {
                      return Column(
                        children: [
                          // Sprint HUD Üst Barı
                          Container(
                            padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
                            color: isDark
                                ? AppPalette.inkFill.withValues(alpha: 0.90)
                                : AppPalette.card.withValues(alpha: 0.96),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: _confirmExit,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 21,
                                  ),
                                  color: isDark ? Colors.white : AppPalette.ink,
                                  tooltip: 'Çık',
                                  visualDensity: VisualDensity.compact,
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: lowTime
                                        ? AppPalette.error
                                        : AppPalette.inkFill,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Text(
                                    TurkishText.formatDuration(
                                      _remainingSeconds,
                                    ),
                                    style: TextStyle(
                                      color: lowTime
                                          ? Colors.white
                                          : AppPalette.brassBright,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13.5,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$_sprintScore P',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: isDark
                                              ? Colors.white
                                              : AppPalette.ink,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: ctrl.wordComboCount >= 2
                                              ? AppPalette.brassSoft
                                              : AppPalette.cardMuted,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: ctrl.wordComboCount >= 2
                                                ? AppPalette.brassBorder
                                                : AppPalette.hairline,
                                          ),
                                        ),
                                        child: Text(
                                          '${math.max(1, ctrl.wordComboCount)}×',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            color: ctrl.wordComboCount >= 2
                                                ? AppPalette.brass
                                                : AppPalette.inkSoft,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  ),
                                ),
                                ListenableBuilder(
                                  listenable: widget.appState,
                                  builder: (context, _) {
                                    final soundOn =
                                        widget.appState.soundEnabled;
                                    return IconButton(
                                      onPressed: () => widget.appState
                                          .toggleSound(!soundOn),
                                      icon: Icon(
                                        soundOn
                                            ? Icons.volume_up_rounded
                                            : Icons.volume_off_rounded,
                                        size: 18,
                                      ),
                                      color: isDark
                                          ? Colors.white70
                                          : AppPalette.inkSoft,
                                      tooltip:
                                          soundOn ? 'Sesi Kapat' : 'Sesi Aç',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 30,
                                        minHeight: 30,
                                      ),
                                    );
                                  },
                                ),
                                TextButton(
                                  onPressed: _skipCurrentBoard,
                                  style: TextButton.styleFrom(
                                    foregroundColor: isDark
                                        ? Colors.white70
                                        : AppPalette.inkSoft,
                                    backgroundColor: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : AppPalette.cardMuted,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                  ),
                                  child: const Text(
                                    'Pas (-$_skipPenaltySeconds sn)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Kalan süre çubuğu
                          LinearProgressIndicator(
                            value: (_remainingSeconds / _initialSeconds)
                                .clamp(0.0, 1.0),
                            minHeight: 3.5,
                            backgroundColor: isDark
                                ? Colors.white12
                                : AppPalette.hairline,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              lowTime ? AppPalette.error : AppPalette.brass,
                            ),
                          ),
                          Expanded(
                            child: Stack(
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 10, 12, 8),
                                  child: CrosswordGrid(
                                    controller: ctrl,
                                    primaryColor: AppPalette.gridAccent,
                                    secondaryColor: AppPalette.gridInk,
                                  ),
                                ),
                                if (_bonusFlashText != null)
                                  Positioned(
                                    top: 8,
                                    left: 0,
                                    right: 0,
                                    child: IgnorePointer(
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppPalette.correct,
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.2),
                                                blurRadius: 8,
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            _bonusFlashText!,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          ClueBanner(
                            entry: ctrl.activeEntry,
                            crossingEntry: ctrl.crossingEntry,
                            letterPattern: ctrl.activeEntryPattern,
                            solvedCount: ctrl.solvedWordsCount,
                            totalCount: currentItem.puzzle.entries.length,
                            primaryColor: AppPalette.brass,
                            onPrevious: ctrl.previousClue,
                            onNext: ctrl.nextClue,
                            onSelectCrossing: ctrl.toggleDirection,
                            onOpenAllClues: () => showAllCluesSheet(
                              context: context,
                              controller: ctrl,
                              primaryColor: AppPalette.brass,
                            ),
                          ),
                          const SizedBox(height: 6),
                          GameKeyboard(
                            language: currentItem.language,
                            primaryColor: AppPalette.brass,
                            activeDirection: ctrl.direction,
                            isDark: isDark,
                            useTurkishF: widget.appState.useTurkishFKeyboard,
                            onLetter: ctrl.inputLetter,
                            onBackspace: ctrl.backspace,
                            onClearWord: ctrl.clearActiveWordEditableCells,
                            onToggleDirection: ctrl.toggleDirection,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              ConfettiOverlay(active: _isFinished && _puzzlesSolved > 0),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _SprintStat extends StatelessWidget {
  const _SprintStat({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
      decoration: BoxDecoration(
        color: AppPalette.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? AppPalette.brassBorder : AppPalette.hairline,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: highlight ? AppPalette.brass : AppPalette.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
