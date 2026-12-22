import 'package:material_ui/material_ui.dart';
import '../core/models/notebook_models.dart';
import '../utils/turkish_text.dart';

enum WordDirection {
  across,
  down;

  static WordDirection fromString(String value) =>
      value == 'down' ? WordDirection.down : WordDirection.across;

  String get labelTr => this == WordDirection.across ? 'YATAY' : 'DİKEY';

  WordDirection get opposite =>
      this == WordDirection.across ? WordDirection.down : WordDirection.across;
}

class CellCoord {
  const CellCoord(this.row, this.col);

  final int row;
  final int col;

  String get key => '$row,$col';

  static CellCoord fromKey(String key) {
    final parts = key.split(',');
    return CellCoord(int.parse(parts[0]), int.parse(parts[1]));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CellCoord && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row,$col)';
}

class PuzzleEntry {
  const PuzzleEntry({
    required this.number,
    required this.direction,
    required this.row,
    required this.col,
    required this.answer,
    required this.clue,
  });

  final int number;
  final WordDirection direction;
  final int row;
  final int col;
  final String answer;
  final String clue;

  int get length => answer.length;

  String get id => '${direction.name}_$number';

  List<CellCoord> get cells {
    final dr = direction == WordDirection.down ? 1 : 0;
    final dc = direction == WordDirection.across ? 1 : 0;
    return List<CellCoord>.generate(
      length,
      (i) => CellCoord(row + i * dr, col + i * dc),
    );
  }

  bool containsCell(int r, int c) {
    if (direction == WordDirection.across) {
      return r == row && c >= col && c < col + length;
    }
    return c == col && r >= row && r < row + length;
  }

  int indexOfCell(int r, int c) {
    if (!containsCell(r, c)) return -1;
    return direction == WordDirection.across ? c - col : r - row;
  }

  factory PuzzleEntry.fromJson(Map<String, dynamic> json) {
    return PuzzleEntry(
      number: json['number'] as int,
      direction: WordDirection.fromString(json['direction'] as String),
      row: json['row'] as int,
      col: json['col'] as int,
      answer: json['answer'] as String,
      clue: json['clue'] as String,
    );
  }
}

/// Uygulamayla gelen tahtaların baskısı. Yerleşimler değişince artırılır ve
/// eski tahtalar manifest içindeki `previousEditions` listesine eklenir.
const int currentPuzzleEdition = 3;

class CrosswordPuzzle {
  CrosswordPuzzle({
    required this.id,
    required this.level,
    required this.title,
    required this.difficulty,
    required this.rows,
    required this.cols,
    required this.revealed,
    required this.entries,
    this.edition = currentPuzzleEdition,
    this.letterPool = '',
    this.bonusWords = const [],
  }) {
    _solutionGrid = List.generate(rows, (_) => List<String?>.filled(cols, null));
    _numberGrid = List.generate(rows, (_) => List<int?>.filled(cols, null));
    _acrossMap = {};
    _downMap = {};
    _initialRevealedKeys = {};

    if (entries.isEmpty) {
      throw const FormatException('Bulmacada soru yok.');
    }
    if (isAnagram &&
        (letterPool.length < 3 ||
            !letterPool.characters.every(TurkishText.validTrLetters.contains) ||
            bonusWords.any((word) => !canBuildAnagramWord(word)))) {
      throw FormatException('Geçersiz anagram harf havuzu: $id');
    }
    for (final entry in entries) {
      if (entry.answer.isEmpty ||
          (letterPool.isEmpty && entry.clue.trim().isEmpty)) {
        throw FormatException('Eksik soru veya cevap: $id');
      }
      if (isAnagram &&
          (entry.clue.isNotEmpty || !canBuildAnagramWord(entry.answer))) {
        throw FormatException('Geçersiz anagram cevabı: $id');
      }
      _numberGrid[entry.row][entry.col] = entry.number;
      final chars = entry.answer.characters.toList();
      final coords = entry.cells;
      for (var i = 0; i < coords.length; i++) {
        final coord = coords[i];
        final crossing = _solutionGrid[coord.row][coord.col];
        if (crossing != null && crossing != chars[i]) {
          throw FormatException('Kesişen harfler uyuşmuyor: $id $coord');
        }
        _solutionGrid[coord.row][coord.col] = chars[i];
        if (entry.direction == WordDirection.across) {
          _acrossMap[coord.key] = entry;
        } else {
          _downMap[coord.key] = entry;
        }
      }
    }

    for (final coord in revealed) {
      if (!isActiveCell(coord.row, coord.col)) {
        throw FormatException('Geçersiz açık kare: $id $coord');
      }
      _initialRevealedKeys.add(coord.key);
    }

    var count = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (_solutionGrid[r][c] != null) count++;
      }
    }
    activeCellCount = count;
  }

  final String id;
  final int level;
  final String title;
  final String difficulty;
  final int rows;
  final int cols;
  final List<CellCoord> revealed;
  final List<PuzzleEntry> entries;
  final int edition;
  final String letterPool;
  final List<String> bonusWords;
  bool get isAnagram => letterPool.isNotEmpty;

  /// Dolu karelerin sınırları. Anagram tahtalarının boş kenarları
  /// çizilmez; kareler küçük ekranlarda daha büyük görünür.
  late final ({int top, int left, int rows, int cols}) visibleBounds =
      _computeVisibleBounds();

  ({int top, int left, int rows, int cols}) _computeVisibleBounds() {
    if (!isAnagram) return (top: 0, left: 0, rows: rows, cols: cols);
    var top = rows, left = cols, bottom = 0, right = 0;
    for (final entry in entries) {
      final last = entry.cells.last;
      if (entry.row < top) top = entry.row;
      if (entry.col < left) left = entry.col;
      if (last.row > bottom) bottom = last.row;
      if (last.col > right) right = last.col;
    }
    return (
      top: top,
      left: left,
      rows: bottom - top + 1,
      cols: right - left + 1,
    );
  }

  /// Bölüm kartlarındaki kısa boyut bilgisi.
  String get sizeSummary =>
      isAnagram ? '${letterPool.length} harf' : gridSizeLabel;

  bool canBuildAnagramWord(String word) {
    if (!isAnagram || word.length < 3) return false;
    var remaining = letterPool;
    for (final letter in word.characters) {
      if (!remaining.contains(letter)) return false;
      remaining = remaining.replaceFirst(letter, '');
    }
    return true;
  }

  late final List<List<String?>> _solutionGrid;
  late final List<List<int?>> _numberGrid;
  late final Map<String, PuzzleEntry> _acrossMap;
  late final Map<String, PuzzleEntry> _downMap;
  late final Set<String> _initialRevealedKeys;
  late final int activeCellCount;

  String? solutionAt(int r, int c) {
    if (r < 0 || r >= rows || c < 0 || c >= cols) return null;
    return _solutionGrid[r][c];
  }

  /// [letters] her karede doğru cevabı mı içeriyor?
  bool isSolvedBy(Map<String, String> letters) {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final sol = _solutionGrid[r][c];
        if (sol != null && letters['$r,$c'] != sol) return false;
      }
    }
    return true;
  }

  bool isActiveCell(int r, int c) => solutionAt(r, c) != null;

  int? numberAt(int r, int c) {
    if (r < 0 || r >= rows || c < 0 || c >= cols) return null;
    return _numberGrid[r][c];
  }

  bool isInitialRevealed(int r, int c) => _initialRevealedKeys.contains('$r,$c');

  PuzzleEntry? entryAt(int r, int c, WordDirection dir) {
    final key = '$r,$c';
    return dir == WordDirection.across ? _acrossMap[key] : _downMap[key];
  }

  List<PuzzleEntry> get acrossEntries =>
      entries.where((e) => e.direction == WordDirection.across).toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  List<PuzzleEntry> get downEntries =>
      entries.where((e) => e.direction == WordDirection.down).toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  List<PuzzleEntry> get orderedEntries => [...acrossEntries, ...downEntries];

  String get gridSizeLabel => '$rows×$cols';

  factory CrosswordPuzzle.fromJson(Map<String, dynamic> json, {int edition = currentPuzzleEdition}) {
    final revRaw = (json['revealed'] as List<dynamic>? ?? []);
    // Yerel JSON koordinat çiftleri, Firestore ise nesneler kullanır.
    final revealed = revRaw.map((cell) {
      if (cell is Map) {
        return CellCoord(cell['row'] as int, cell['col'] as int);
      }
      return CellCoord((cell as List)[0] as int, cell[1] as int);
    }).toList();
    final entries = (json['entries'] as List<dynamic>)
        .map((e) => PuzzleEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return CrosswordPuzzle(
      id: json['id'] as String,
      level: json['level'] as int,
      title: json['title'] as String,
      difficulty: json['difficulty'] as String,
      rows: json['rows'] as int,
      cols: json['cols'] as int,
      revealed: revealed,
      entries: entries,
      edition: edition,
      letterPool: json['letterPool'] as String? ?? '',
      bonusWords: (json['bonusWords'] as List<dynamic>? ?? [])
          .cast<String>(),
    );
  }
}

class ConceptPack {
  const ConceptPack({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.language,
    this.moduleId = 'konsept',
    required this.iconKey,
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceColor,
    required this.levels,
  });

  final String id;
  final String name;
  final String subtitle;
  final String description;
  final String language;

  /// Paketin ana sayfada hangi modülün altında listeleneceği
  /// (bkz. [GameModule]).
  final String moduleId;
  final String iconKey;
  final Color primaryColor;
  final Color secondaryColor;
  final Color surfaceColor;
  final List<CrosswordPuzzle> levels;

  IconData get icon => TurkishText.iconFromKey(iconKey);

  factory ConceptPack.fromJson(Map<String, dynamic> json) {
    return ConceptPack(
      id: json['id'] as String,
      name: json['name'] as String,
      subtitle: json['subtitle'] as String,
      description: json['description'] as String,
      language: json['language'] as String,
      moduleId: json['module'] as String? ??
          ((json['language'] as String) == 'en' ? 'ingilizce' : 'konsept'),
      iconKey: json['icon'] as String,
      primaryColor: TurkishText.colorFromHex(json['primaryColor'] as String),
      secondaryColor: TurkishText.colorFromHex(json['secondaryColor'] as String),
      surfaceColor: TurkishText.colorFromHex(json['surfaceColor'] as String),
      levels: (json['levels'] as List<dynamic>)
          .map((e) => CrosswordPuzzle.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DailyBank {
  const DailyBank({
    required this.id,
    required this.name,
    required this.language,
    required this.puzzles,
  });

  final String id;
  final String name;
  final String language;
  final List<CrosswordPuzzle> puzzles;

  CrosswordPuzzle puzzleForDate(DateTime date) {
    final epochDay = DateTime.utc(date.year, date.month, date.day)
        .difference(DateTime.utc(2026, 1, 1))
        .inDays;
    final idx = ((epochDay % puzzles.length) + puzzles.length) % puzzles.length;
    return puzzles[idx];
  }

  factory DailyBank.fromJson(Map<String, dynamic> json) {
    return DailyBank(
      id: json['id'] as String,
      name: json['name'] as String,
      language: json['language'] as String,
      puzzles: (json['puzzles'] as List<dynamic>)
          .map((e) => CrosswordPuzzle.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MegaPuzzleItem {
  const MegaPuzzleItem({
    required this.language,
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceColor,
    required this.requiredSolved,
    required this.earlyUnlockCoins,
    required this.earlyUnlockScore,
    required this.rewardMultiplier,
    required this.puzzle,
  });

  final String language;
  final Color primaryColor;
  final Color secondaryColor;
  final Color surfaceColor;
  final int requiredSolved;
  final int earlyUnlockCoins;
  final int earlyUnlockScore;
  final int rewardMultiplier;
  final CrosswordPuzzle puzzle;

  factory MegaPuzzleItem.fromJson(Map<String, dynamic> json) {
    return MegaPuzzleItem(
      language: json['language'] as String,
      primaryColor: TurkishText.colorFromHex(json['primaryColor'] as String),
      secondaryColor: TurkishText.colorFromHex(json['secondaryColor'] as String),
      surfaceColor: TurkishText.colorFromHex(json['surfaceColor'] as String),
      requiredSolved: json['requiredSolved'] as int,
      earlyUnlockCoins: json['earlyUnlockCoins'] as int,
      earlyUnlockScore: json['earlyUnlockScore'] as int,
      rewardMultiplier: json['rewardMultiplier'] as int? ?? 2,
      puzzle: CrosswordPuzzle.fromJson(json['puzzle'] as Map<String, dynamic>),
    );
  }
}

class MegaBank {
  const MegaBank({
    required this.id,
    required this.name,
    required this.items,
  });

  final String id;
  final String name;
  final List<MegaPuzzleItem> items;

  factory MegaBank.fromJson(Map<String, dynamic> json) {
    return MegaBank(
      id: json['id'] as String,
      name: json['name'] as String,
      items: (json['items'] as List<dynamic>)
          .map((e) => MegaPuzzleItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SprintPuzzleItem {
  const SprintPuzzleItem({
    required this.language,
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceColor,
    required this.puzzle,
  });

  final String language;
  final Color primaryColor;
  final Color secondaryColor;
  final Color surfaceColor;
  final CrosswordPuzzle puzzle;

  factory SprintPuzzleItem.fromJson(Map<String, dynamic> json) {
    return SprintPuzzleItem(
      language: json['language'] as String,
      primaryColor: TurkishText.colorFromHex(json['primaryColor'] as String),
      secondaryColor: TurkishText.colorFromHex(json['secondaryColor'] as String),
      surfaceColor: TurkishText.colorFromHex(json['surfaceColor'] as String),
      puzzle: CrosswordPuzzle.fromJson(json['puzzle'] as Map<String, dynamic>),
    );
  }
}

class SprintBank {
  const SprintBank({
    required this.id,
    required this.name,
    required this.items,
  });

  final String id;
  final String name;
  final List<SprintPuzzleItem> items;

  factory SprintBank.fromJson(Map<String, dynamic> json) {
    return SprintBank(
      id: json['id'] as String,
      name: json['name'] as String,
      items: (json['items'] as List<dynamic>)
          .map((e) => SprintPuzzleItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PuzzleSaveState {
  const PuzzleSaveState({
    required this.puzzleId,
    this.edition = currentPuzzleEdition,
    this.completedWordCount,
    this.firstSolveUsedHints,
    this.letters = const {},
    this.lockedCells = const {},
    this.elapsedSeconds = 0,
    this.hintsUsed = 0,
    this.mistakesCount = 0,
    this.completed = false,
    this.stars = 0,
    this.bestTimeSeconds,
    this.awardedEntryIds = const {},
    this.letterPaidHints = 0,
    this.wordPaidHints = 0,
    this.checkPaidHints = 0,
  });

  final String puzzleId;
  final int edition;

  /// Tekrar oyununda tahta boşalsa bile ilk çözümün kelime sayısı korunur.
  final int? completedWordCount;

  /// Sıralama ilk çözümü esas alır. Tekrarda alınan ipuçlarından etkilenmez.
  final bool? firstSolveUsedHints;
  final Map<String, String> letters;
  final Set<String> lockedCells;
  final int elapsedSeconds;
  final int hintsUsed;
  final int mistakesCount;
  final bool completed;
  final int stars;
  final int? bestTimeSeconds;

  /// Bu oturumda kombo ödülü zaten verilmiş kelimeler (sıfırla/çık-gir ile
  /// aynı kelimeden tekrar altın kazanılmasını engeller).
  final Set<String> awardedEntryIds;

  /// Bölüm içinde ücretli kullanılan ipucu sayıları: çıkıp tekrar girince
  /// artan ipucu fiyatı başa (10 altın) dönmesin.
  final int letterPaidHints;
  final int wordPaidHints;
  final int checkPaidHints;

  bool get hasProgress => !completed && letters.isNotEmpty;

  PuzzleSaveState copyWith({
    int? completedWordCount,
    bool? firstSolveUsedHints,
    Map<String, String>? letters,
    Set<String>? lockedCells,
    int? elapsedSeconds,
    int? hintsUsed,
    int? mistakesCount,
    bool? completed,
    int? stars,
    int? bestTimeSeconds,
    Set<String>? awardedEntryIds,
    int? letterPaidHints,
    int? wordPaidHints,
    int? checkPaidHints,
  }) {
    return PuzzleSaveState(
      puzzleId: puzzleId,
      edition: edition,
      completedWordCount: completedWordCount ?? this.completedWordCount,
      firstSolveUsedHints: firstSolveUsedHints ?? this.firstSolveUsedHints,
      letters: letters ?? this.letters,
      lockedCells: lockedCells ?? this.lockedCells,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      mistakesCount: mistakesCount ?? this.mistakesCount,
      completed: completed ?? this.completed,
      stars: stars ?? this.stars,
      bestTimeSeconds: bestTimeSeconds ?? this.bestTimeSeconds,
      awardedEntryIds: awardedEntryIds ?? this.awardedEntryIds,
      letterPaidHints: letterPaidHints ?? this.letterPaidHints,
      wordPaidHints: wordPaidHints ?? this.wordPaidHints,
      checkPaidHints: checkPaidHints ?? this.checkPaidHints,
    );
  }

  Map<String, dynamic> toJson() => {
        'puzzleId': puzzleId,
        'edition': edition,
        if (completedWordCount != null) 'completedWordCount': completedWordCount,
        if (firstSolveUsedHints != null) 'firstSolveUsedHints': firstSolveUsedHints,
        'letters': letters,
        'lockedCells': lockedCells.toList(),
        'elapsedSeconds': elapsedSeconds,
        'hintsUsed': hintsUsed,
        'mistakesCount': mistakesCount,
        'completed': completed,
        'stars': stars,
        'bestTimeSeconds': bestTimeSeconds,
        if (awardedEntryIds.isNotEmpty)
          'awardedEntryIds': awardedEntryIds.toList(),
        if (letterPaidHints > 0) 'letterPaidHints': letterPaidHints,
        if (wordPaidHints > 0) 'wordPaidHints': wordPaidHints,
        if (checkPaidHints > 0) 'checkPaidHints': checkPaidHints,
      };

  factory PuzzleSaveState.fromJson(Map<String, dynamic> json) {
    final lettersRaw = (json['letters'] as Map<String, dynamic>? ?? {});
    final lockedRaw = (json['lockedCells'] as List<dynamic>? ?? []);
    return PuzzleSaveState(
      puzzleId: json['puzzleId'] as String,
      edition: json['edition'] as int? ?? 1,
      completedWordCount: json['completedWordCount'] as int?,
      firstSolveUsedHints: json['firstSolveUsedHints'] as bool?,
      letters: lettersRaw.map((k, v) => MapEntry(k, v as String)),
      lockedCells: lockedRaw.map((e) => e as String).toSet(),
      elapsedSeconds: json['elapsedSeconds'] as int? ?? 0,
      hintsUsed: json['hintsUsed'] as int? ?? 0,
      mistakesCount: json['mistakesCount'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
      stars: json['stars'] as int? ?? 0,
      bestTimeSeconds: json['bestTimeSeconds'] as int?,
      awardedEntryIds: (json['awardedEntryIds'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toSet(),
      letterPaidHints: json['letterPaidHints'] as int? ?? 0,
      wordPaidHints: json['wordPaidHints'] as int? ?? 0,
      checkPaidHints: json['checkPaidHints'] as int? ?? 0,
    );
  }
}

class PlayerProfile {
  const PlayerProfile({
    this.displayName,
    this.coins = 80,
    this.score = 0,
    this.bestCombo = 0,
    this.bestSprintScore = 0,
    this.bestSprintPuzzles = 0,
    this.letterHintTickets = 1,
    this.wordHintTickets = 0,
    this.checkHintTickets = 1,
    this.dailyStreak = 0,
    this.streakFreezeCount = 0,
    this.lastStreakFreezeDate,
    this.lastDailyDate,
    this.lastDailyGiftDate,
    this.completedDailyDates = const {},
    this.soundEnabled = true,
    this.keySoundsEnabled = true,
    this.soundVolume = 0.8,
    this.hapticsEnabled = true,
    this.instantWrongAlertEnabled = true,
    this.showTimerEnabled = true,
    this.useTurkishFKeyboard = false,
    this.offlineOnlyMode = false,
    this.autoCloudSyncEnabled = true,
    this.liveDailyEnabled = true,
    this.themeMode = 'light',
    this.textSize = 'normal',
    this.reminderEnabled = false,
    this.reminderHour = 20,
    this.reminderMinute = 0,
    this.leaderboardOptIn = false,
    this.selectedBackgroundId = 'concept_auto',
    this.unlockedBackgroundIds = const {},
    this.unlockedMegaIds = const {},
    this.unlockedLevelIds = const {},
    this.claimedMissionIds = const {},
    this.learnedEnglishWords = const {},
    this.puzzleStates = const {},
  });

  final String? displayName;
  final int coins;
  final int score;
  final int bestCombo;
  final int bestSprintScore;
  final int bestSprintPuzzles;
  final int letterHintTickets;
  final int wordHintTickets;
  final int checkHintTickets;
  final int dailyStreak;
  final int streakFreezeCount;
  final String? lastStreakFreezeDate;
  final String? lastDailyDate;
  final String? lastDailyGiftDate;
  final Set<String> completedDailyDates;
  final bool soundEnabled;

  /// Klavye tuş / silme sesleri (ana ses açıkken ayrıca kapatılabilir).
  final bool keySoundsEnabled;

  /// Efekt ses seviyesi (0.0 – 1.0).
  final double soundVolume;
  final bool hapticsEnabled;
  final bool instantWrongAlertEnabled;
  final bool showTimerEnabled;
  final bool useTurkishFKeyboard;
  final bool offlineOnlyMode;
  final bool autoCloudSyncEnabled;
  final bool liveDailyEnabled;

  /// Tema: light / dark / system.
  final String themeMode;

  /// Yazı boyutu: normal / large / xlarge.
  final String textSize;

  /// Günlük hatırlatma bildirimi açık mı?
  final bool reminderEnabled;

  /// Hatırlatma saati (0-23).
  final int reminderHour;

  /// Hatırlatma dakikası.
  final int reminderMinute;

  /// Oyuncu günlük sıralamaya katılmayı seçti mi?
  final bool leaderboardOptIn;
  final String selectedBackgroundId;
  final Set<String> unlockedBackgroundIds;
  final Set<String> unlockedMegaIds;
  final Set<String> unlockedLevelIds;
  final Set<String> claimedMissionIds;
  final Map<String, LearnedWord> learnedEnglishWords;
  final Map<String, PuzzleSaveState> puzzleStates;

  PlayerProfile copyWith({
    String? displayName,
    bool clearDisplayName = false,
    int? coins,
    int? score,
    int? bestCombo,
    int? bestSprintScore,
    int? bestSprintPuzzles,
    int? letterHintTickets,
    int? wordHintTickets,
    int? checkHintTickets,
    int? dailyStreak,
    int? streakFreezeCount,
    String? lastStreakFreezeDate,
    String? lastDailyDate,
    String? lastDailyGiftDate,
    Set<String>? completedDailyDates,
    bool? soundEnabled,
    bool? keySoundsEnabled,
    double? soundVolume,
    bool? hapticsEnabled,
    bool? instantWrongAlertEnabled,
    bool? showTimerEnabled,
    bool? useTurkishFKeyboard,
    bool? offlineOnlyMode,
    bool? autoCloudSyncEnabled,
    bool? liveDailyEnabled,
    String? themeMode,
    String? textSize,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? leaderboardOptIn,
    String? selectedBackgroundId,
    Set<String>? unlockedBackgroundIds,
    Set<String>? unlockedMegaIds,
    Set<String>? unlockedLevelIds,
    Set<String>? claimedMissionIds,
    Map<String, LearnedWord>? learnedEnglishWords,
    Map<String, PuzzleSaveState>? puzzleStates,
  }) {
    return PlayerProfile(
      displayName: clearDisplayName ? null : (displayName ?? this.displayName),
      coins: coins ?? this.coins,
      score: score ?? this.score,
      bestCombo: bestCombo ?? this.bestCombo,
      bestSprintScore: bestSprintScore ?? this.bestSprintScore,
      bestSprintPuzzles: bestSprintPuzzles ?? this.bestSprintPuzzles,
      letterHintTickets: letterHintTickets ?? this.letterHintTickets,
      wordHintTickets: wordHintTickets ?? this.wordHintTickets,
      checkHintTickets: checkHintTickets ?? this.checkHintTickets,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      streakFreezeCount: streakFreezeCount ?? this.streakFreezeCount,
      lastStreakFreezeDate: lastStreakFreezeDate ?? this.lastStreakFreezeDate,
      lastDailyDate: lastDailyDate ?? this.lastDailyDate,
      lastDailyGiftDate: lastDailyGiftDate ?? this.lastDailyGiftDate,
      completedDailyDates: completedDailyDates ?? this.completedDailyDates,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      keySoundsEnabled: keySoundsEnabled ?? this.keySoundsEnabled,
      soundVolume: soundVolume ?? this.soundVolume,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      instantWrongAlertEnabled:
          instantWrongAlertEnabled ?? this.instantWrongAlertEnabled,
      showTimerEnabled: showTimerEnabled ?? this.showTimerEnabled,
      useTurkishFKeyboard: useTurkishFKeyboard ?? this.useTurkishFKeyboard,
      offlineOnlyMode: offlineOnlyMode ?? this.offlineOnlyMode,
      autoCloudSyncEnabled: autoCloudSyncEnabled ?? this.autoCloudSyncEnabled,
      liveDailyEnabled: liveDailyEnabled ?? this.liveDailyEnabled,
      themeMode: themeMode ?? this.themeMode,
      textSize: textSize ?? this.textSize,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      leaderboardOptIn: leaderboardOptIn ?? this.leaderboardOptIn,
      selectedBackgroundId: selectedBackgroundId ?? this.selectedBackgroundId,
      unlockedBackgroundIds:
          unlockedBackgroundIds ?? this.unlockedBackgroundIds,
      unlockedMegaIds: unlockedMegaIds ?? this.unlockedMegaIds,
      unlockedLevelIds: unlockedLevelIds ?? this.unlockedLevelIds,
      claimedMissionIds: claimedMissionIds ?? this.claimedMissionIds,
      learnedEnglishWords: learnedEnglishWords ?? this.learnedEnglishWords,
      puzzleStates: puzzleStates ?? this.puzzleStates,
    );
  }

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'coins': coins,
        'score': score,
        'bestCombo': bestCombo,
        'bestSprintScore': bestSprintScore,
        'bestSprintPuzzles': bestSprintPuzzles,
        'letterHintTickets': letterHintTickets,
        'wordHintTickets': wordHintTickets,
        'checkHintTickets': checkHintTickets,
        'dailyStreak': dailyStreak,
        'streakFreezeCount': streakFreezeCount,
        'lastStreakFreezeDate': lastStreakFreezeDate,
        'lastDailyDate': lastDailyDate,
        'lastDailyGiftDate': lastDailyGiftDate,
        'completedDailyDates': completedDailyDates.toList(),
        'soundEnabled': soundEnabled,
        'keySoundsEnabled': keySoundsEnabled,
        'soundVolume': soundVolume,
        'hapticsEnabled': hapticsEnabled,
        'instantWrongAlertEnabled': instantWrongAlertEnabled,
        'showTimerEnabled': showTimerEnabled,
        'useTurkishFKeyboard': useTurkishFKeyboard,
        'offlineOnlyMode': offlineOnlyMode,
        'autoCloudSyncEnabled': autoCloudSyncEnabled,
        'liveDailyEnabled': liveDailyEnabled,
        'themeMode': themeMode,
        'textSize': textSize,
        'reminderEnabled': reminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'leaderboardOptIn': leaderboardOptIn,
        'selectedBackgroundId': selectedBackgroundId,
        'unlockedBackgroundIds': unlockedBackgroundIds.toList(),
        'unlockedMegaIds': unlockedMegaIds.toList(),
        'unlockedLevelIds': unlockedLevelIds.toList(),
        'claimedMissionIds': claimedMissionIds.toList(),
        'learnedEnglishWords':
            learnedEnglishWords.map((k, v) => MapEntry(k, v.toJson())),
        'puzzleStates': puzzleStates.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory PlayerProfile.fromJson(Map<String, dynamic> json) {
    final statesRaw = (json['puzzleStates'] as Map<String, dynamic>? ?? {});
    final wordsRaw =
        (json['learnedEnglishWords'] as Map<String, dynamic>? ?? {});
    final dailyRaw = (json['completedDailyDates'] as List<dynamic>? ?? []);
    final bgRaw = (json['unlockedBackgroundIds'] as List<dynamic>? ?? []);
    final megaRaw = (json['unlockedMegaIds'] as List<dynamic>? ?? []);
    final levelRaw = (json['unlockedLevelIds'] as List<dynamic>? ?? []);
    final missionRaw = (json['claimedMissionIds'] as List<dynamic>? ?? []);
    return PlayerProfile(
      displayName: json['displayName'] as String?,
      coins: json['coins'] as int? ?? 80,
      score: json['score'] as int? ?? 0,
      bestCombo: json['bestCombo'] as int? ?? 0,
      bestSprintScore: json['bestSprintScore'] as int? ?? 0,
      bestSprintPuzzles: json['bestSprintPuzzles'] as int? ?? 0,
      letterHintTickets: json['letterHintTickets'] as int? ?? 1,
      wordHintTickets: json['wordHintTickets'] as int? ?? 0,
      checkHintTickets: json['checkHintTickets'] as int? ?? 1,
      dailyStreak: json['dailyStreak'] as int? ?? 0,
      streakFreezeCount: json['streakFreezeCount'] as int? ?? 0,
      lastStreakFreezeDate: json['lastStreakFreezeDate'] as String?,
      lastDailyDate: json['lastDailyDate'] as String?,
      lastDailyGiftDate: json['lastDailyGiftDate'] as String?,
      completedDailyDates: dailyRaw.map((e) => e as String).toSet(),
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      keySoundsEnabled: json['keySoundsEnabled'] as bool? ?? true,
      soundVolume:
          ((json['soundVolume'] as num?)?.toDouble() ?? 0.8).clamp(0.0, 1.0),
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      instantWrongAlertEnabled:
          json['instantWrongAlertEnabled'] as bool? ?? true,
      showTimerEnabled: json['showTimerEnabled'] as bool? ?? true,
      useTurkishFKeyboard: json['useTurkishFKeyboard'] as bool? ?? false,
      offlineOnlyMode: json['offlineOnlyMode'] as bool? ?? false,
      autoCloudSyncEnabled: json['autoCloudSyncEnabled'] as bool? ?? true,
      liveDailyEnabled: json['liveDailyEnabled'] as bool? ?? true,
      themeMode: json['themeMode'] as String? ?? 'light',
      textSize: json['textSize'] as String? ?? 'normal',
      reminderEnabled: json['reminderEnabled'] as bool? ?? false,
      reminderHour: json['reminderHour'] as int? ?? 20,
      reminderMinute: json['reminderMinute'] as int? ?? 0,
      leaderboardOptIn: json['leaderboardOptIn'] as bool? ?? false,
      selectedBackgroundId:
          json['selectedBackgroundId'] as String? ?? 'concept_auto',
      unlockedBackgroundIds: bgRaw.map((e) => e as String).toSet(),
      unlockedMegaIds: megaRaw.map((e) => e as String).toSet(),
      unlockedLevelIds: levelRaw.map((e) => e as String).toSet(),
      claimedMissionIds: missionRaw.map((e) => e as String).toSet(),
      learnedEnglishWords: wordsRaw.map(
        (k, v) => MapEntry(k, LearnedWord.fromJson(v as Map<String, dynamic>)),
      ),
      puzzleStates: statesRaw.map(
        (k, v) => MapEntry(k, PuzzleSaveState.fromJson(v as Map<String, dynamic>)),
      ),
    );
  }
}
