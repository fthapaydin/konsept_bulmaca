import 'dart:async';
import 'package:flutter/widgets.dart';
import '../core/economy/hint_pricing.dart';
import '../models/puzzle_models.dart';
import '../models/retention_models.dart';
import '../utils/turkish_text.dart';
import 'app_state.dart';

enum HintStatus { ok, insufficientCoins, nothingToDo }

/// [ignored]: gönderim o an işlenemedi (ipucu sürüyor ya da bulmaca bitti).
enum AnagramWordResult { solved, alreadySolved, bonus, notOnBoard, ignored }

class HintFeedback {
  const HintFeedback(this.status, this.message);

  final HintStatus status;
  final String message;
}

class _UndoSnapshot {
  const _UndoSnapshot({
    required this.letters,
    required this.selectedCell,
    required this.direction,
  });

  final Map<String, String> letters;
  final CellCoord selectedCell;
  final WordDirection direction;
}

class GameController extends ChangeNotifier {
  GameController({
    required CrosswordPuzzle puzzle,
    required this.storageKey,
    required this.language,
    required this.isDaily,
    required this.appState,
    this.dailyDateKey,
    this.rewardMultiplier = 1,
    this.persistSession = true,
    this.enableInternalTimer = true,
    this.initialComboCount = 0,
    this.onWordSolved,
    this.onPuzzleCompleted,
  }) : puzzle = persistSession
            ? appState.boardForSave(puzzle, storageKey)
            : puzzle {
    _wordComboCount = initialComboCount;
    _maxComboInSession = initialComboCount;
    _loadInitialState();
    _selectInitialCell();
    if (persistSession && !_isReplay && _isBoardCompletelyCorrect()) {
      // Uygulama son harf ile ödül kaydı arasında kapanmış: tahta dolu ama
      // bitmemiş görünür ve oyuncu hiçbir kareye dokunamaz. Şimdi bitir.
      scheduleMicrotask(_finishPuzzle);
    } else if (enableInternalTimer) {
      _startTimer();
    }
  }

  final CrosswordPuzzle puzzle;
  final String storageKey;
  final String language;
  final bool isDaily;
  final String? dailyDateKey;
  final int rewardMultiplier;
  final bool persistSession;
  final bool enableInternalTimer;
  final int initialComboCount;
  final AppState appState;
  final void Function(int newCombo, int coinsEarned, int scoreEarned, int words)?
      onWordSolved;
  final void Function(CompletionReward reward)? onPuzzleCompleted;

  final Map<String, String> _letters = {};
  final Set<String> _lockedCells = {};
  final Set<String> _wrongCells = {};
  final Set<String> _wrongEntryIds = {};
  final Set<String> _solvedEntryIds = {};
  final Set<String> _awardedEntryIds = {};
  final List<_UndoSnapshot> _undoStack = [];
  static const int _maxUndoSteps = 30;

  late CellCoord _selectedCell;
  WordDirection _direction = WordDirection.across;
  int _elapsedSeconds = 0;
  int _hintsUsed = 0;
  int _letterPaidHints = 0;
  int _wordPaidHints = 0;
  int _checkPaidHints = 0;
  int _mistakesCount = 0;
  bool _isCompleted = false;
  String? _recentSolvedEntryId;
  String? _recentSolvedBanner;
  String? _activeErrorBanner;
  int _wordComboCount = 0;
  int _maxComboInSession = 0;
  int _sessionComboCoins = 0;
  int _sessionComboScore = 0;
  Timer? _timer;
  Timer? _flashTimer;
  Timer? _errorBannerTimer;
  bool _disposed = false;

  /// Daha önce tamamlanmış bir bulmaca tekrar oynanıyorsa kelime kombosu
  /// altın/puan vermez (sınırsız tekrar ile ekonomi sömürüsünü engeller).
  bool _isReplay = false;

  /// İpucu ödemesi sürerken ikinci dokunuşu reddeder (çift ücret engeli).
  bool _hintInFlight = false;
  static const HintFeedback _hintBusyFeedback =
      HintFeedback(HintStatus.nothingToDo, 'İpucu işleniyor...');

  Future<HintFeedback> _guardHint(Future<HintFeedback> Function() action) async {
    if (_hintInFlight) return _hintBusyFeedback;
    _hintInFlight = true;
    try {
      return await action();
    } finally {
      _hintInFlight = false;
    }
  }
  bool get isReplay => _isReplay;

  CellCoord get selectedCell => _selectedCell;
  WordDirection get direction => _direction;
  int get elapsedSeconds => _elapsedSeconds;
  int get hintsUsed => _hintsUsed;
  int get mistakesCount => _mistakesCount;
  bool get isCompleted => _isCompleted;
  String? get recentSolvedEntryId => _recentSolvedEntryId;
  String? get recentSolvedBanner => _recentSolvedBanner;
  String? get activeErrorBanner => _activeErrorBanner;
  int get wrongMarkedCellCount => _wrongCells.length;
  bool get hasWrongCompletedWord => _wrongEntryIds.isNotEmpty;
  int get wordComboCount => _wordComboCount;
  int get maxComboInSession => _maxComboInSession;
  int get sessionComboCoins => _sessionComboCoins;
  int get sessionComboScore => _sessionComboScore;
  ComboReward get nextComboReward => ComboEconomy.rewardFor(_wordComboCount + 1);

  /// Artan dinamik ipucu bedelleri (10 -> 15 -> 25 -> 40 -> 60...)
  int get nextLetterHintCoins =>
      HintPricingCurve.coinCostFor(HintTicketType.letter, _letterPaidHints);
  int get nextWordHintCoins =>
      HintPricingCurve.coinCostFor(HintTicketType.word, _wordPaidHints);
  int get nextCheckHintCoins =>
      HintPricingCurve.coinCostFor(HintTicketType.check, _checkPaidHints);

  String? letterAt(int r, int c) => _letters['$r,$c'];
  bool isLocked(int r, int c) => _lockedCells.contains('$r,$c');
  bool isWrong(int r, int c) => _wrongCells.contains('$r,$c');
  bool get canUndo => !_isCompleted && _undoStack.isNotEmpty;
  Set<String> get lockedCellsSnapshot => Set<String>.unmodifiable(_lockedCells);

  void _pushUndoSnapshot() {
    _undoStack.add(
      _UndoSnapshot(
        letters: Map<String, String>.from(_letters),
        selectedCell: _selectedCell,
        direction: _direction,
      ),
    );
    if (_undoStack.length > _maxUndoSteps) {
      _undoStack.removeAt(0);
    }
  }

  /// Son harf yazma veya silme hamlesini geri alır; kilitli ve çözülmüş kareleri korur.
  void undo() {
    if (!canUndo) return;
    final snap = _undoStack.removeLast();
    final protectedKeys = <String>{
      ..._lockedCells,
      for (final entry in puzzle.entries)
        if (_solvedEntryIds.contains(entry.id))
          for (final c in entry.cells) c.key,
    };
    final preserved = <String, String>{
      for (final k in protectedKeys)
        if (_letters.containsKey(k)) k: _letters[k]!,
    };
    final before = Map<String, String>.from(_letters);
    _letters
      ..clear()
      ..addAll(snap.letters)
      ..addAll(preserved);
    // Kontrol ile (ücretli) işaretlenen hatalar, harfi değişmeyen karelerde
    // korunur; yalnızca geri alınan karelerin işareti kalkar.
    _wrongCells.removeWhere((k) => before[k] != _letters[k]);
    _selectedCell = snap.selectedCell;
    _direction = snap.direction;
    _recomputeSolvedEntries();
    _recomputeWrongEntries();
    _clearErrorBanner();
    appState.feedback.backspaceTap();
    notifyListeners();
    if (persistSession) unawaited(_persistProgress());
  }

  /// Başlangıç/ipucu ile açılan kareler VEYA zaten doğru çözülmüş (yeşil)
  /// kesişen bir kelimeye ait kareler korunur; başka kelimede silme/yazma
  /// yapılırken bu doğru harfler asla silinmez veya bozulmaz.
  bool isCellProtected(int r, int c) =>
      _lockedCells.contains('$r,$c') || isCellInSolvedEntry(r, c);

  PuzzleEntry? get activeEntry =>
      puzzle.entryAt(_selectedCell.row, _selectedCell.col, _direction) ??
      puzzle.entryAt(_selectedCell.row, _selectedCell.col, _direction.opposite);

  /// Seçili karede aktif kelimenin dik kesiştiği diğer ipucu (varsa).
  PuzzleEntry? get crossingEntry {
    final active = activeEntry;
    if (active == null) return null;
    final other = puzzle.entryAt(
      _selectedCell.row,
      _selectedCell.col,
      active.direction.opposite,
    );
    if (other == null || other.id == active.id) return null;
    return other;
  }

  /// Aktif kelimedeki mevcut dolu/boş harf deseni (ör. "S · H N E").
  String? get activeEntryPattern {
    final entry = activeEntry;
    if (entry == null) return null;
    final buf = StringBuffer();
    for (var i = 0; i < entry.cells.length; i++) {
      final ch = _letters[entry.cells[i].key];
      buf.write((ch != null && ch.isNotEmpty) ? ch : '·');
      if (i < entry.cells.length - 1) buf.write(' ');
    }
    return buf.toString();
  }

  bool isInActiveEntry(int r, int c) {
    final entry = activeEntry;
    return entry != null && entry.containsCell(r, c);
  }

  bool isEntrySolved(PuzzleEntry entry) {
    final answerChars = entry.answer.characters.toList();
    final cells = entry.cells;
    for (var i = 0; i < cells.length; i++) {
      if (_letters[cells[i].key] != answerChars[i]) return false;
    }
    return true;
  }

  bool isCellInSolvedEntry(int r, int c) {
    final across = puzzle.entryAt(r, c, WordDirection.across);
    if (across != null && _solvedEntryIds.contains(across.id)) return true;
    final down = puzzle.entryAt(r, c, WordDirection.down);
    if (down != null && _solvedEntryIds.contains(down.id)) return true;
    return false;
  }

  /// Kelimenin tüm kareleri dolmuş ama en az bir harf yanlışsa anında uyarır
  /// (Klasik Gazete Modunda yalnızca Kontrol butonuna basıldığında hatalar görünür).
  bool isCellInWrongEntry(int r, int c) {
    if (!appState.instantWrongAlertEnabled) return false;
    final across = puzzle.entryAt(r, c, WordDirection.across);
    if (across != null && _wrongEntryIds.contains(across.id)) return true;
    final down = puzzle.entryAt(r, c, WordDirection.down);
    if (down != null && _wrongEntryIds.contains(down.id)) return true;
    return false;
  }

  bool isEntryCompletelyFilled(PuzzleEntry entry) {
    for (final cell in entry.cells) {
      if ((_letters[cell.key] ?? '').isEmpty) return false;
    }
    return true;
  }

  double get completionProgress {
    if (puzzle.activeCellCount == 0) return 0;
    var filled = 0;
    for (var r = 0; r < puzzle.rows; r++) {
      for (var c = 0; c < puzzle.cols; c++) {
        if (puzzle.isActiveCell(r, c) &&
            (_letters['$r,$c']?.isNotEmpty ?? false)) {
          filled++;
        }
      }
    }
    return filled / puzzle.activeCellCount;
  }

  int get solvedWordsCount => _solvedEntryIds.length;

  void _loadInitialState() {
    for (final coord in puzzle.revealed) {
      final sol = puzzle.solutionAt(coord.row, coord.col);
      if (sol != null) {
        _letters[coord.key] = sol;
        _lockedCells.add(coord.key);
      }
    }

    if (persistSession) {
      final saved = appState.stateFor(storageKey);
      _isReplay = saved?.completed ?? false;
      // Çözülmüş bölümde kayıtlı tahta tam çözüm değilse yarım bırakılmış bir
      // tekrar oyunudur: kaldığı yerden devam eder. Harfsiz ya da tam
      // çözümlü kayıt bitmiş bulmacadır, tekrar boş tahtayla başlar.
      final resumeReplay = saved != null &&
          saved.completed &&
          saved.letters.isNotEmpty &&
          !puzzle.isSolvedBy(saved.letters);
      if (saved != null &&
          saved.puzzleId == puzzle.id &&
          (!saved.completed || resumeReplay)) {
        _letters.addAll(saved.letters);
        _lockedCells.addAll(saved.lockedCells);
        _elapsedSeconds = saved.elapsedSeconds;
        _hintsUsed = saved.hintsUsed;
        _mistakesCount = saved.mistakesCount;
        _awardedEntryIds.addAll(saved.awardedEntryIds);
        _letterPaidHints = saved.letterPaidHints;
        _wordPaidHints = saved.wordPaidHints;
        _checkPaidHints = saved.checkPaidHints;
        // Kilitli kareye yazılamaz; eski kayıttaki yanlış harf burada kalırsa
        // bulmaca çözülemez olur.
        for (final key in _lockedCells) {
          final cell = CellCoord.fromKey(key);
          final sol = puzzle.solutionAt(cell.row, cell.col);
          if (sol != null) _letters[key] = sol;
        }
      }
    }

    _recomputeSolvedEntries();
    _recomputeWrongEntries();
    _awardedEntryIds.addAll(_solvedEntryIds);
  }

  void _selectInitialCell() {
    final ordered = puzzle.orderedEntries;
    if (ordered.isEmpty) {
      _selectedCell = const CellCoord(0, 0);
      return;
    }
    for (final entry in ordered) {
      for (final cell in entry.cells) {
        if ((_letters[cell.key] ?? '').isEmpty) {
          _selectedCell = cell;
          _direction = entry.direction;
          return;
        }
      }
    }
    _selectedCell = CellCoord(ordered.first.row, ordered.first.col);
    _direction = ordered.first.direction;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed || _isCompleted) return;
      _elapsedSeconds++;
      if (persistSession && _elapsedSeconds % 10 == 0) {
        _persistProgress();
      }
      notifyListeners();
    });
  }

  void pauseTimer({bool silent = false}) {
    _timer?.cancel();
    if (persistSession) {
      _persistProgress(notify: !silent);
    }
  }

  void resumeTimer() {
    if (enableInternalTimer &&
        !_isCompleted &&
        (_timer == null || !_timer!.isActive)) {
      _startTimer();
    }
  }

  void selectCell(int r, int c) {
    if (!puzzle.isActiveCell(r, c)) return;
    appState.feedback.cellSelect();

    final coord = CellCoord(r, c);
    if (coord == _selectedCell) {
      final opp = puzzle.entryAt(r, c, _direction.opposite);
      if (opp != null) {
        _direction = _direction.opposite;
      }
    } else {
      _selectedCell = coord;
      if (puzzle.entryAt(r, c, _direction) == null) {
        final opp = puzzle.entryAt(r, c, _direction.opposite);
        if (opp != null) {
          _direction = _direction.opposite;
        }
      }
    }
    notifyListeners();
  }

  /// Ok tuşlarıyla seçimi bir sonraki aktif kareye taşır (siyah kareleri
  /// atlar). Hareket ekseninde kelime varsa yön de o eksene döner.
  void moveSelection(int dRow, int dCol) {
    if (dRow == 0 && dCol == 0) return;
    final axis = dRow != 0 ? WordDirection.down : WordDirection.across;
    var r = _selectedCell.row + dRow;
    var c = _selectedCell.col + dCol;
    while (r >= 0 && r < puzzle.rows && c >= 0 && c < puzzle.cols) {
      if (puzzle.isActiveCell(r, c)) {
        _selectedCell = CellCoord(r, c);
        if (puzzle.entryAt(r, c, axis) != null) {
          _direction = axis;
        } else if (puzzle.entryAt(r, c, _direction) == null) {
          _direction = _direction.opposite;
        }
        appState.feedback.cellSelect();
        notifyListeners();
        return;
      }
      r += dRow;
      c += dCol;
    }
  }

  void toggleDirection() {
    final opp =
        puzzle.entryAt(_selectedCell.row, _selectedCell.col, _direction.opposite);
    if (opp != null) {
      _direction = _direction.opposite;
      appState.feedback.cellSelect();
      notifyListeners();
    } else {
      nextClue();
    }
  }

  void selectEntry(PuzzleEntry entry) {
    _direction = entry.direction;
    CellCoord? target;
    for (final cell in entry.cells) {
      if (!isCellProtected(cell.row, cell.col) &&
          (_letters[cell.key] ?? '').isEmpty) {
        target = cell;
        break;
      }
    }
    target ??= entry.cells.firstWhere(
      (cell) => !isCellProtected(cell.row, cell.col),
      orElse: () => entry.cells.first,
    );
    _selectedCell = target;
    appState.feedback.cellSelect();
    notifyListeners();
  }

  void nextClue() => _stepClue(1);

  void previousClue() => _stepClue(-1);

  /// İpucu oklarıyla gezinirken çözülmüş soruları atlar; yalnızca henüz
  /// çözülmemiş sorular arasında döner. Başka çözülmemiş soru yoksa yerinde
  /// kalır (tümü çözülmüşse sıradakine geçer).
  void _stepClue(int step) {
    final ordered = puzzle.orderedEntries;
    if (ordered.isEmpty) return;
    final n = ordered.length;
    final current = activeEntry;
    var idx =
        current == null ? -1 : ordered.indexWhere((e) => e.id == current.id);
    if (idx < 0) idx = step > 0 ? -1 : 0;

    for (var offset = 1; offset <= n; offset++) {
      final candidate = ordered[((idx + step * offset) % n + n) % n];
      if (candidate.id == current?.id) break;
      if (!isEntrySolved(candidate)) {
        selectEntry(candidate);
        return;
      }
    }
    final anyUnsolved = ordered.any((e) => !isEntrySolved(e));
    if (anyUnsolved) {
      // Tek çözülmemiş soru zaten seçili.
      if (current != null) selectEntry(current);
      return;
    }
    selectEntry(ordered[((idx + step) % n + n) % n]);
  }

  Future<void> inputLetter(String raw) async {
    if (_isCompleted || puzzle.isAnagram) return;
    final letter = TurkishText.normalizeLetter(raw, language: language);
    if (letter.isEmpty) return;

    appState.feedback.keyTap();

    var target = _selectedCell;
    if (isCellProtected(target.row, target.col)) {
      final entry = activeEntry;
      if (entry != null) {
        final idx = entry.indexOfCell(target.row, target.col);
        CellCoord? editable;
        // 1) İleri yönde boş ve korunmayan kare
        for (var i = idx + 1; i < entry.cells.length; i++) {
          final c = entry.cells[i];
          if (!isCellProtected(c.row, c.col) &&
              (_letters[c.key] ?? '').isEmpty) {
            editable = c;
            break;
          }
        }
        // 2) Kelime başından itibaren boş ve korunmayan kare
        if (editable == null) {
          for (var i = 0; i < idx; i++) {
            final c = entry.cells[i];
            if (!isCellProtected(c.row, c.col) &&
                (_letters[c.key] ?? '').isEmpty) {
              editable = c;
              break;
            }
          }
        }
        // 3) İleri veya baştan herhangi bir düzenlenebilir (korunmayan) kare
        if (editable == null) {
          for (var i = idx + 1; i < entry.cells.length; i++) {
            final c = entry.cells[i];
            if (!isCellProtected(c.row, c.col)) {
              editable = c;
              break;
            }
          }
        }
        if (editable == null) {
          for (var i = 0; i < idx; i++) {
            final c = entry.cells[i];
            if (!isCellProtected(c.row, c.col)) {
              editable = c;
              break;
            }
          }
        }
        if (editable == null) {
          _advanceAfterEdit(target);
          notifyListeners();
          return;
        }
        target = editable;
        _selectedCell = editable;
      } else {
        return;
      }
    }

    _pushUndoSnapshot();
    _letters[target.key] = letter;
    _wrongCells.remove(target.key);

    final newlySolvedList = _checkNewlySolvedEntries(target);
    _checkCompletedWrongEntries(target);

    final boardDone = _isBoardCompletelyCorrect();
    if (!boardDone) {
      // İmleç ödül kaydı beklenmeden ilerler; aksi halde hızlı yazılan bir
      // sonraki harf, az önce çözülen (korunan) kareye düşüp kaybolur.
      _advanceAfterEdit(target);
    }

    if (newlySolvedList.isNotEmpty) {
      _clearErrorBanner();
      if (!boardDone) notifyListeners();
      await _grantComboForSolvedEntries(newlySolvedList);
    }

    // Bekleme sırasında başka bir tuş bulmacayı bitirmiş olabilir.
    if (_isCompleted || (_disposed && !persistSession)) return;

    // Oyuncu son harfin ardından ekranı kapattıysa da bitiş kaydedilir.
    if (_isBoardCompletelyCorrect()) {
      await _finishPuzzle();
      return;
    }
    if (_disposed) return;

    notifyListeners();
    if (persistSession) {
      unawaited(_persistProgress());
    }
  }

  int _sprintComboScore(int combo) => switch (combo) {
    1 => 15,
    2 => 30,
    3 => 50,
    4 => 75,
    _ => (75 + (combo - 4) * 20).clamp(75, 140),
  };

  Future<void> _grantComboForSolvedEntries(List<PuzzleEntry> solvedList) async {
    var totalCoins = 0;
    var totalScore = 0;
    var rewardedWords = 0;
    PuzzleEntry? lastFlash;
    final freshEnglish = <PuzzleEntry>[];

    for (final entry in solvedList) {
      lastFlash = entry;
      if (language == 'en') {
        freshEnglish.add(entry);
      }
      if (_awardedEntryIds.contains(entry.id)) continue;
      _awardedEntryIds.add(entry.id);
      _wordComboCount++;
      if (_wordComboCount > _maxComboInSession) {
        _maxComboInSession = _wordComboCount;
      }
      if (_isReplay) continue;
      rewardedWords++;
      final reward = ComboEconomy.rewardFor(_wordComboCount);
      totalCoins += reward.coins;
      totalScore += persistSession ? reward.score : _sprintComboScore(_wordComboCount);
    }

    // Sprintte son harf ile süre bonusu arasına depolama gecikmesi girmesin.
    if (freshEnglish.isNotEmpty) {
      final saveWords = appState.recordLearnedEnglishWords(freshEnglish);
      if (persistSession) {
        await saveWords;
      } else {
        unawaited(saveWords);
      }
    }

    if (totalCoins > 0 || totalScore > 0) {
      _sessionComboCoins += totalCoins;
      _sessionComboScore += totalScore;
      if (persistSession) {
        await appState.awardComboWord(
          comboCount: _wordComboCount,
          coinsEarned: totalCoins,
          scoreEarned: totalScore,
          storageKey: storageKey,
          progress: _buildSaveState(completed: false),
        );
      }
      onWordSolved?.call(
        _wordComboCount, totalCoins, totalScore, rewardedWords,
      );

      if (lastFlash != null) {
        final label = _wordComboCount >= 2
            ? '$_wordComboCount× kombo · +$totalCoins altın'
            : 'Doğru · +$totalCoins altın';
        _triggerWordSolvedFlash(lastFlash.id, banner: label);
      }
      if (_wordComboCount >= 2) {
        appState.feedback.comboSolved();
      } else {
        appState.feedback.wordSolved();
      }
    } else if (lastFlash != null) {
      _triggerWordSolvedFlash(
        lastFlash.id,
        banner: _isReplay && _wordComboCount >= 2
            ? '$_wordComboCount× kombo (ödülsüz tekrar)'
            : 'Doğru!',
      );
      if (_isReplay && _wordComboCount >= 2) {
        appState.feedback.comboSolved();
      } else {
        appState.feedback.wordSolved();
      }
    }
  }

  /// Ortak havuzdan bulunan kelimeyi, oyuncunun seçtiği kareden bağımsız
  /// olarak kendi yerine yerleştirir. Kesişerek tamamlanan cevaplar da sayılır.
  Future<AnagramWordResult> submitAnagramWord(String word) async {
    if (!puzzle.isAnagram || _disposed || _isCompleted || _hintInFlight) {
      return AnagramWordResult.ignored;
    }
    if (!puzzle.canBuildAnagramWord(word)) return AnagramWordResult.notOnBoard;
    PuzzleEntry? match;
    for (final entry in puzzle.entries) {
      if (entry.answer == word) {
        match = entry;
        break;
      }
    }
    if (match == null) {
      return puzzle.bonusWords.contains(word)
          ? AnagramWordResult.bonus
          : AnagramWordResult.notOnBoard;
    }
    if (_solvedEntryIds.contains(match.id)) {
      return AnagramWordResult.alreadySolved;
    }
    final solvedBefore = Set<String>.of(_solvedEntryIds);
    final cells = match.cells;
    for (var i = 0; i < cells.length; i++) {
      _letters[cells[i].key] = match.answer[i];
    }
    _recomputeSolvedEntries();
    _recomputeWrongEntries();
    _clearErrorBanner();
    final newlySolved = puzzle.entries.where((entry) =>
        _solvedEntryIds.contains(entry.id) && !solvedBefore.contains(entry.id))
        .toList();
    _selectedCell = cells.first;
    _direction = match.direction;
    if (!_isBoardCompletelyCorrect()) _jumpToNextIncompleteWord();
    notifyListeners();
    await _grantComboForSolvedEntries(newlySolved);
    if (!_isCompleted) {
      if (_isBoardCompletelyCorrect()) {
        await _finishPuzzle();
      } else {
        await _persistProgress();
        notifyListeners();
      }
    }
    return AnagramWordResult.solved;
  }

  void backspace() {
    if (_isCompleted) return;
    appState.feedback.backspaceTap();

    final curKey = _selectedCell.key;
    if (!isCellProtected(_selectedCell.row, _selectedCell.col) &&
        (_letters[curKey]?.isNotEmpty ?? false)) {
      _pushUndoSnapshot();
      _letters.remove(curKey);
      _wrongCells.remove(curKey);
      _recomputeSolvedEntries();
      _recomputeWrongEntries();
      notifyListeners();
      if (persistSession) unawaited(_persistProgress());
      return;
    }

    final entry = activeEntry;
    if (entry != null) {
      final idx = entry.indexOfCell(_selectedCell.row, _selectedCell.col);
      // Geriye doğru tararken kilitli veya çözülmüş kesişen kelime harflerini
      // kesinlikle atla; yalnızca düzenlenebilir (korunmayan) harfleri sil.
      for (var i = idx - 1; i >= 0; i--) {
        final prevCell = entry.cells[i];
        if (!isCellProtected(prevCell.row, prevCell.col)) {
          _pushUndoSnapshot();
          _selectedCell = prevCell;
          _letters.remove(prevCell.key);
          _wrongCells.remove(prevCell.key);
          _recomputeSolvedEntries();
          _recomputeWrongEntries();
          notifyListeners();
          if (persistSession) unawaited(_persistProgress());
          return;
        }
      }
    }
  }

  /// Sil tuşuna uzun basıldığında aktif kelimedeki yalnızca düzenlenebilir
  /// harfleri temizler; çözülmüş kesişen kelimelerin doğru harflerini korur.
  void clearActiveWordEditableCells() {
    if (_isCompleted) return;
    final entry = activeEntry;
    if (entry == null) return;

    final hasRemovable = entry.cells.any(
      (cell) =>
          !isCellProtected(cell.row, cell.col) &&
          (_letters[cell.key]?.isNotEmpty ?? false),
    );
    if (hasRemovable) {
      _pushUndoSnapshot();
    }

    var removedAny = false;
    CellCoord? firstEditable;
    for (final cell in entry.cells) {
      if (!isCellProtected(cell.row, cell.col)) {
        firstEditable ??= cell;
        if (_letters.remove(cell.key) != null) {
          removedAny = true;
        }
        _wrongCells.remove(cell.key);
      }
    }

    if (removedAny || firstEditable != null) {
      if (firstEditable != null) {
        _selectedCell = firstEditable;
      }
      appState.feedback.backspaceTap();
      _recomputeSolvedEntries();
      _recomputeWrongEntries();
      notifyListeners();
      if (persistSession) unawaited(_persistProgress());
    }
  }

  Future<HintFeedback> revealSelectedCell() => _guardHint(_revealSelectedCell);

  Future<HintFeedback> _revealSelectedCell() async {
    if (_isCompleted) {
      return const HintFeedback(
        HintStatus.nothingToDo,
        'Bulmaca zaten tamamlandı.',
      );
    }

    CellCoord? target;
    final selSol = puzzle.solutionAt(_selectedCell.row, _selectedCell.col);
    if (!isCellProtected(_selectedCell.row, _selectedCell.col) &&
        _letters[_selectedCell.key] != selSol) {
      target = _selectedCell;
    } else {
      final entry = activeEntry;
      if (entry != null) {
        for (final cell in entry.cells) {
          final sol = puzzle.solutionAt(cell.row, cell.col);
          if (!isCellProtected(cell.row, cell.col) &&
              _letters[cell.key] != sol) {
            target = cell;
            break;
          }
        }
      }
    }

    if (target == null) {
      return const HintFeedback(
        HintStatus.nothingToDo,
        'Bu kelimenin harfleri zaten doğru.',
      );
    }

    final charge = await appState.useEscalatingHint(
      HintTicketType.letter,
      _letterPaidHints,
    );
    if (!charge.paid) {
      appState.feedback.errorPulse();
      final needScore = HintPricingCurve.scoreCostFor(
        HintTicketType.letter,
        _letterPaidHints,
      );
      return HintFeedback(
        HintStatus.insufficientCoins,
        'Yeterli bakiye yok (${charge.amountPaid} altın veya $needScore puan gerekli).',
      );
    }

    if (!charge.usedTicket) {
      _letterPaidHints++;
    }

    final sol = puzzle.solutionAt(target.row, target.col)!;
    _letters[target.key] = sol;
    _lockedCells.add(target.key);
    _wrongCells.remove(target.key);
    _selectedCell = target;
    _hintsUsed++;
    _wordComboCount = 0;

    final newlySolved = _checkNewlySolvedEntries(target);
    _recomputeWrongEntries();
    _clearErrorBanner();
    if (language == 'en' && newlySolved.isNotEmpty) {
      await appState.recordLearnedEnglishWords(newlySolved);
    }
    for (final e in newlySolved) {
      _awardedEntryIds.add(e.id);
    }
    if (newlySolved.isNotEmpty) {
      _triggerWordSolvedFlash(newlySolved.first.id, banner: 'Kelime tamam.');
    }

    if (_isBoardCompletelyCorrect()) {
      await _finishPuzzle();
      return const HintFeedback(
        HintStatus.ok,
        'Son harf açıldı, bulmaca bitti.',
      );
    }

    _advanceAfterEdit(target);
    appState.feedback.hintUsed();
    notifyListeners();
    if (persistSession) unawaited(_persistProgress());

    final nextPrice = nextLetterHintCoins;
    final msg = charge.usedTicket
        ? 'Harf açıldı (1 hak kullanıldı).'
        : charge.usedScore
            ? 'Harf açıldı (-${charge.amountPaid} puan). Sonraki: $nextPrice altın'
            : 'Harf açıldı (-${charge.amountPaid} altın). Sonraki: $nextPrice altın';
    return HintFeedback(HintStatus.ok, msg);
  }

  Future<HintFeedback> revealActiveWord() => _guardHint(_revealActiveWord);

  Future<HintFeedback> _revealActiveWord() async {
    if (_isCompleted) {
      return const HintFeedback(
        HintStatus.nothingToDo,
        'Bulmaca zaten tamamlandı.',
      );
    }
    final entry = activeEntry;
    if (entry == null) {
      return const HintFeedback(HintStatus.nothingToDo, 'Önce bir kelime seç.');
    }
    if (isEntrySolved(entry)) {
      return const HintFeedback(
        HintStatus.nothingToDo,
        'Bu kelime zaten doğru.',
      );
    }

    final charge = await appState.useEscalatingHint(
      HintTicketType.word,
      _wordPaidHints,
    );
    if (!charge.paid) {
      appState.feedback.errorPulse();
      final needScore = HintPricingCurve.scoreCostFor(
        HintTicketType.word,
        _wordPaidHints,
      );
      return HintFeedback(
        HintStatus.insufficientCoins,
        'Yeterli bakiye yok (${charge.amountPaid} altın veya $needScore puan gerekli).',
      );
    }

    if (!charge.usedTicket) {
      _wordPaidHints++;
    }

    final chars = entry.answer.characters.toList();
    final cells = entry.cells;
    for (var i = 0; i < cells.length; i++) {
      _letters[cells[i].key] = chars[i];
      _lockedCells.add(cells[i].key);
      _wrongCells.remove(cells[i].key);
    }
    _hintsUsed += 2;
    _wordComboCount = 0;
    // Bir kelimeyi açmak kesişen cevabın son harfini de tamamlayabilir.
    final newlySolved = [
      for (final cell in cells) ..._checkNewlySolvedEntries(cell),
    ];
    _recomputeWrongEntries();
    _clearErrorBanner();
    _awardedEntryIds.addAll(_solvedEntryIds);
    if (language == 'en') {
      await appState.recordLearnedEnglishWords(newlySolved);
    }
    _triggerWordSolvedFlash(entry.id, banner: 'Kelime açıldı.');

    if (_isBoardCompletelyCorrect()) {
      await _finishPuzzle();
      return const HintFeedback(
        HintStatus.ok,
        'Kelime açıldı, bulmaca bitti.',
      );
    }

    _jumpToNextIncompleteWord();
    appState.feedback.hintUsed();
    notifyListeners();
    if (persistSession) unawaited(_persistProgress());

    final nextPrice = nextWordHintCoins;
    final msg = charge.usedTicket
        ? 'Kelime açıldı (1 hak kullanıldı).'
        : charge.usedScore
            ? 'Kelime açıldı (-${charge.amountPaid} puan). Sonraki: $nextPrice altın'
            : 'Kelime açıldı (-${charge.amountPaid} altın). Sonraki: $nextPrice altın';
    return HintFeedback(HintStatus.ok, msg);
  }

  Future<HintFeedback> checkMistakes() => _guardHint(_checkMistakes);

  Future<HintFeedback> _checkMistakes() async {
    if (_isCompleted) {
      return const HintFeedback(
        HintStatus.nothingToDo,
        'Bulmaca zaten tamamlandı.',
      );
    }

    final editableFilled = <CellCoord>[];
    for (var r = 0; r < puzzle.rows; r++) {
      for (var c = 0; c < puzzle.cols; c++) {
        if (!puzzle.isActiveCell(r, c)) continue;
        final key = '$r,$c';
        if (!isCellProtected(r, c) && (_letters[key]?.isNotEmpty ?? false)) {
          editableFilled.add(CellCoord(r, c));
        }
      }
    }

    if (editableFilled.isEmpty) {
      return const HintFeedback(
        HintStatus.nothingToDo,
        'Kontrol edilecek harf yok.',
      );
    }

    final charge = await appState.useEscalatingHint(
      HintTicketType.check,
      _checkPaidHints,
    );
    if (!charge.paid) {
      appState.feedback.errorPulse();
      final needScore = HintPricingCurve.scoreCostFor(
        HintTicketType.check,
        _checkPaidHints,
      );
      return HintFeedback(
        HintStatus.insufficientCoins,
        'Yeterli bakiye yok (${charge.amountPaid} altın veya $needScore puan gerekli).',
      );
    }

    if (!charge.usedTicket) {
      _checkPaidHints++;
    }

    _wrongCells.clear();
    var wrongCount = 0;
    for (final cell in editableFilled) {
      final sol = puzzle.solutionAt(cell.row, cell.col);
      if (_letters[cell.key] != sol) {
        _wrongCells.add(cell.key);
        wrongCount++;
      }
    }

    if (wrongCount > 0) {
      _mistakesCount += wrongCount;
      _wordComboCount = 0;
      _recomputeWrongEntries();
      _triggerErrorBanner(
        '$wrongCount harf yanlış, kırmızıyla işaretlendi.',
      );
      appState.feedback.errorPulse();
      notifyListeners();
      if (persistSession) unawaited(_persistProgress());
      return HintFeedback(
        HintStatus.ok,
        '$wrongCount harf yanlış, kırmızıyla işaretlendi.',
      );
    } else {
      _wrongEntryIds.clear();
      _clearErrorBanner();
      appState.feedback.wordSolved();
      notifyListeners();
      if (persistSession) await _persistProgress();
      return HintFeedback(
        HintStatus.ok,
        charge.usedTicket
            ? 'Yazdığın harflerin hepsi doğru (1 hak kullanıldı).'
            : 'Yazdığın harflerin hepsi doğru.',
      );
    }
  }

  Future<void> resetBoard() async {
    _letters.clear();
    _lockedCells.clear();
    _wrongCells.clear();
    _wrongEntryIds.clear();
    _clearErrorBanner();
    _solvedEntryIds.clear();
    // Ödül verilmiş kelimeler ve ücretli ipucu sayaçları bilinçli olarak
    // korunur: temizle-tekrar çöz ile kombo altını veya ucuz ipucu kazanılamaz.
    _undoStack.clear();
    _isCompleted = false;
    // Günlükte yanıtları açıp tahtayı temizlemek ilk çözümü ipucusuz
    // yapmaz ve sıralama saatini baştan başlatmaz.
    if (!isDaily || _isReplay) {
      _elapsedSeconds = 0;
      _hintsUsed = 0;
      _mistakesCount = 0;
    }
    _wordComboCount = 0;
    _maxComboInSession = 0;
    _sessionComboCoins = 0;
    _sessionComboScore = 0;

    for (final coord in puzzle.revealed) {
      final sol = puzzle.solutionAt(coord.row, coord.col);
      if (sol != null) {
        _letters[coord.key] = sol;
        _lockedCells.add(coord.key);
      }
    }

    _recomputeSolvedEntries();
    _recomputeWrongEntries();
    _awardedEntryIds.addAll(_solvedEntryIds);
    _selectInitialCell();
    if (enableInternalTimer) _startTimer();
    notifyListeners();
    if (persistSession) await _persistProgress();
  }

  void _advanceAfterEdit(CellCoord edited) {
    final entry = activeEntry;
    if (entry != null) {
      final idx = entry.indexOfCell(edited.row, edited.col);
      for (var i = idx + 1; i < entry.cells.length; i++) {
        final cell = entry.cells[i];
        if (!isCellProtected(cell.row, cell.col) &&
            (_letters[cell.key] ?? '').isEmpty) {
          _selectedCell = cell;
          return;
        }
      }
      for (var i = 0; i < idx; i++) {
        final cell = entry.cells[i];
        if (!isCellProtected(cell.row, cell.col) &&
            (_letters[cell.key] ?? '').isEmpty) {
          _selectedCell = cell;
          return;
        }
      }
      if (isEntrySolved(entry)) {
        _jumpToNextIncompleteWord();
        return;
      }
      for (var i = idx + 1; i < entry.cells.length; i++) {
        final cell = entry.cells[i];
        if (!isCellProtected(cell.row, cell.col)) {
          _selectedCell = cell;
          return;
        }
      }
    }
  }

  void _jumpToNextIncompleteWord() {
    final ordered = puzzle.orderedEntries;
    if (ordered.isEmpty) return;
    final current = activeEntry;
    final startIdx = current == null
        ? 0
        : (ordered.indexWhere((e) => e.id == current.id) + 1) % ordered.length;

    for (var offset = 0; offset < ordered.length; offset++) {
      final candidate = ordered[(startIdx + offset) % ordered.length];
      if (!isEntrySolved(candidate)) {
        _direction = candidate.direction;
        for (final cell in candidate.cells) {
          if (!isCellProtected(cell.row, cell.col) &&
              (_letters[cell.key] ?? '').isEmpty) {
            _selectedCell = cell;
            return;
          }
        }
        _selectedCell = candidate.cells.firstWhere(
          (c) => !isCellProtected(c.row, c.col),
          orElse: () => candidate.cells.first,
        );
        return;
      }
    }
  }

  List<PuzzleEntry> _checkNewlySolvedEntries(CellCoord coord) {
    final newly = <PuzzleEntry>[];
    for (final dir in [WordDirection.across, WordDirection.down]) {
      final entry = puzzle.entryAt(coord.row, coord.col, dir);
      if (entry == null) continue;
      final solved = isEntrySolved(entry);
      if (solved && !_solvedEntryIds.contains(entry.id)) {
        _solvedEntryIds.add(entry.id);
        newly.add(entry);
      } else if (!solved) {
        _solvedEntryIds.remove(entry.id);
      }
    }
    return newly;
  }

  void _recomputeSolvedEntries() {
    _solvedEntryIds.clear();
    for (final entry in puzzle.entries) {
      if (isEntrySolved(entry)) {
        _solvedEntryIds.add(entry.id);
      }
    }
  }

  void _recomputeWrongEntries() {
    _wrongEntryIds.clear();
    if (!appState.instantWrongAlertEnabled) return;
    for (final entry in puzzle.entries) {
      if (isEntryCompletelyFilled(entry) && !isEntrySolved(entry)) {
        _wrongEntryIds.add(entry.id);
      }
    }
  }

  void _checkCompletedWrongEntries(CellCoord coord) {
    if (!appState.instantWrongAlertEnabled) {
      _wrongEntryIds.clear();
      return;
    }
    var worstWrongLetters = 0;
    for (final dir in [WordDirection.across, WordDirection.down]) {
      final entry = puzzle.entryAt(coord.row, coord.col, dir);
      if (entry == null) continue;
      if (isEntryCompletelyFilled(entry) && !isEntrySolved(entry)) {
        _wrongEntryIds.add(entry.id);
        final chars = entry.answer.characters.toList();
        var wrongInEntry = 0;
        for (var i = 0; i < entry.cells.length; i++) {
          if (_letters[entry.cells[i].key] != chars[i]) wrongInEntry++;
        }
        if (wrongInEntry > worstWrongLetters) {
          worstWrongLetters = wrongInEntry;
        }
      } else {
        _wrongEntryIds.remove(entry.id);
      }
    }

    if (worstWrongLetters > 0) {
      _wordComboCount = 0;
      appState.feedback.errorPulse();
      _triggerErrorBanner(
        'Bu kelimede $worstWrongLetters harf yanlış.',
      );
    }
  }

  void _triggerErrorBanner(String message) {
    _errorBannerTimer?.cancel();
    _activeErrorBanner = message;
    _errorBannerTimer = Timer(const Duration(milliseconds: 2800), () {
      if (_disposed) return;
      _activeErrorBanner = null;
      notifyListeners();
    });
  }

  void _clearErrorBanner() {
    _errorBannerTimer?.cancel();
    _activeErrorBanner = null;
  }

  void _triggerWordSolvedFlash(String entryId, {required String banner}) {
    _flashTimer?.cancel();
    _recentSolvedEntryId = entryId;
    _recentSolvedBanner = banner;
    _flashTimer = Timer(const Duration(milliseconds: 1600), () {
      if (_disposed) return;
      _recentSolvedEntryId = null;
      _recentSolvedBanner = null;
      notifyListeners();
    });
  }

  bool _isBoardCompletelyCorrect() => puzzle.isSolvedBy(_letters);

  Future<void> _finishPuzzle() async {
    // Eşzamanlı tuş/ipucu çağrıları bulmacayı iki kez bitirmesin
    // (çift kutlama penceresi ve çift ödül).
    if (_isCompleted) return;
    _isCompleted = true;
    _timer?.cancel();
    _wrongCells.clear();
    _wrongEntryIds.clear();
    _clearErrorBanner();
    _recomputeSolvedEntries();
    if (!_disposed) appState.feedback.puzzleSolved();

    if (persistSession) {
      final reward = await appState.completePuzzle(
        storageKey: storageKey,
        finalState: _buildSaveState(completed: true),
        isDaily: isDaily,
        dailyDateKey: dailyDateKey,
        rewardMultiplier: rewardMultiplier,
        sessionComboCoins: _sessionComboCoins,
        sessionComboScore: _sessionComboScore,
        maxComboInSession: _maxComboInSession,
      );
      if (_disposed) return;
      notifyListeners();
      onPuzzleCompleted?.call(reward);
    } else {
      notifyListeners();
      onPuzzleCompleted?.call(
        CompletionReward(
          stars: 3,
          coinsEarned: 20,
          comboCoinsEarned: _sessionComboCoins,
          scoreEarned: 100 + _sessionComboScore,
          maxCombo: _maxComboInSession,
          elapsedSeconds: _elapsedSeconds,
          isFirstCompletion: true,
          newDailyStreak: null,
        ),
      );
    }
  }

  PuzzleSaveState _buildSaveState({required bool completed}) {
    return PuzzleSaveState(
      puzzleId: puzzle.id,
      edition: puzzle.edition,
      completedWordCount: completed ? puzzle.entries.length : null,
      letters: Map<String, String>.from(_letters),
      lockedCells: Set<String>.from(_lockedCells),
      elapsedSeconds: _elapsedSeconds,
      hintsUsed: _hintsUsed,
      mistakesCount: _mistakesCount,
      completed: completed,
      awardedEntryIds: Set<String>.from(_awardedEntryIds),
      letterPaidHints: _letterPaidHints,
      wordPaidHints: _wordPaidHints,
      checkPaidHints: _checkPaidHints,
    );
  }

  Future<void> _persistProgress({bool notify = true}) async {
    if (_disposed || _isCompleted || !persistSession) return;
    await appState.savePuzzleProgress(
      storageKey,
      _buildSaveState(completed: false),
      notify: notify,
    );
  }

  /// Async işlemler (ödül kaydı vb.) sürerken ekran kapanırsa
  /// "used after dispose" hatası oluşmasın.
  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _flashTimer?.cancel();
    _errorBannerTimer?.cancel();
    super.dispose();
  }
}
