import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/core/brand/brand_config.dart';
import 'package:konsept_bulmaca/core/economy/hint_pricing.dart';
import 'package:konsept_bulmaca/core/models/notebook_models.dart';
import 'package:konsept_bulmaca/core/models/profile_merger.dart';
import 'package:konsept_bulmaca/core/models/sync_basket.dart';
import 'package:konsept_bulmaca/core/utils/player_name.dart';
import 'package:konsept_bulmaca/core/utils/share_card_formatter.dart';
import 'package:konsept_bulmaca/features/notebook/word_notebook_screen.dart';
import 'package:konsept_bulmaca/features/sprint/mini_sprint_screen.dart';
import 'package:konsept_bulmaca/main.dart';
import 'package:konsept_bulmaca/models/background_models.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/models/retention_models.dart';
import 'package:konsept_bulmaca/screens/module_screen.dart';
import 'package:konsept_bulmaca/screens/daily_archive_screen.dart';
import 'package:konsept_bulmaca/screens/game_screen.dart';
import 'package:konsept_bulmaca/screens/pack_levels_screen.dart';
import 'package:konsept_bulmaca/screens/profile_screen.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/leaderboard_service.dart';
import 'package:konsept_bulmaca/services/puzzle_repository.dart';
import 'package:konsept_bulmaca/services/storage_service.dart';
import 'package:konsept_bulmaca/state/app_state.dart';
import 'package:konsept_bulmaca/state/game_controller.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/utils/turkish_text.dart';
import 'package:konsept_bulmaca/widgets/clue_banner.dart';
import 'package:konsept_bulmaca/widgets/completion_dialog.dart';
import 'package:konsept_bulmaca/widgets/crossword_grid.dart';
import 'package:konsept_bulmaca/widgets/game_keyboard.dart';

/// Tanıtım turu ve Yenilikler görülmüş: testler doğrudan ana ekrandan başlar.
/// İki ekranın kendi testleri `launch_screens_test.dart` içindedir.
const _launchScreensSeen = <String, Object>{
  StorageService.introSeenKey: true,
  StorageService.lastSeenBuildKey: BrandConfig.buildNumber,
};

AppState _createSilentAppState({
  AuthService? authService,
  CloudSyncService? cloudSyncService,
  ConnectivityService? connectivityService,
  DateTime Function()? clock,
  LeaderboardService? leaderboardService,
}) =>
    AppState(
      feedback: FeedbackService(enableAudioEngine: false),
      authService: authService ?? const OfflineAuthService(),
      cloudSyncService: cloudSyncService ?? const NoOpCloudSyncService(),
      connectivityService:
          connectivityService ?? StaticConnectivityService(initialOnline: true),
      reminderService: const NoOpReminderService(),
      clock: clock,
      leaderboardService:
          leaderboardService ?? const NoOpLeaderboardService(),
      cloudPushDebounce: const Duration(milliseconds: 20),
    );

class _FakeAuthService implements AuthService {
  _FakeAuthService();

  AuthUserInfo? _user;
  bool shouldFailDelete = false;
  bool cancelNextSignIn = false;

  @override
  bool get isCloudAvailable => true;

  @override
  AuthUserInfo? get currentUser => _user;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthResult> signInWithGoogle() async {
    if (cancelNextSignIn) {
      cancelNextSignIn = false;
      return const AuthResult(
        success: false,
        cancelled: true,
        message: 'Google girişi iptal edildi.',
      );
    }
    _user = const AuthUserInfo(
      uid: 'uid_test_1',
      displayName: 'Fatih Test',
      email: 'fatih@example.com',
    );
    return AuthResult(
      success: true,
      message: 'Google hesabın bağlandı!',
      user: _user,
    );
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<AuthResult> deleteCurrentUser() async {
    if (shouldFailDelete) {
      return const AuthResult(
        success: false,
        cancelled: true,
        message: 'Hesap silme doğrulaması iptal edildi.',
      );
    }
    _user = null;
    return const AuthResult(
      success: true,
      message: 'Hesap silindi.',
    );
  }
}

class _FakeLeaderboardService implements LeaderboardService {
  final Map<String, Map<String, LeaderboardEntry>> boards = {};
  final List<String> deletedFor = [];

  @override
  Future<bool> submit({
    required String boardId,
    required String uid,
    required String name,
    required int seconds,
    required int stars,
  }) async {
    final board = boards.putIfAbsent(boardId, () => {});
    if (board.containsKey(uid)) return false; // kurallar: güncelleme yok
    board[uid] =
        LeaderboardEntry(uid: uid, name: name, seconds: seconds, stars: stars);
    return true;
  }

  @override
  Future<List<LeaderboardEntry>?> fetchTop(String boardId, {int limit = 50}) async {
    final list = (boards[boardId]?.values.toList() ?? <LeaderboardEntry>[])
      ..sort((a, b) => a.seconds.compareTo(b.seconds));
    return list.take(limit).toList();
  }

  bool failDelete = false;

  @override
  Future<bool> deleteAllFor(String uid) async {
    if (failDelete) return false;
    deletedFor.add(uid);
    for (final b in boards.values) {
      b.remove(uid);
    }
    return true;
  }
}

class _FakeCloudSyncService implements CloudSyncService {
  _FakeCloudSyncService({
    Map<String, PlayerProfile>? initial,
    Map<String, Map<String, dynamic>>? liveDailies,
  })  : store = Map<String, PlayerProfile>.from(initial ?? const {}),
        liveDailies =
            Map<String, Map<String, dynamic>>.from(liveDailies ?? const {});

  final Map<String, PlayerProfile> store;
  final Map<String, Map<String, dynamic>> liveDailies;
  bool failNetwork = false;

  @override
  Future<CloudFetchResult> fetchProfileResult(String uid) async {
    if (failNetwork) {
      return const CloudFetchResult(
        status: CloudFetchStatus.offlineOrError,
        errorMessage: 'simulated offline',
      );
    }
    final existing = store[uid];
    if (existing == null) {
      return const CloudFetchResult(status: CloudFetchStatus.notFound);
    }
    return CloudFetchResult(
      status: CloudFetchStatus.found,
      profile: existing,
    );
  }

  @override
  Future<bool> pushProfile(String uid, PlayerProfile profile) async {
    if (failNetwork) return false;
    store[uid] = profile;
    return true;
  }

  @override
  Future<bool> deleteCloudProfile(String uid) async {
    if (failNetwork) return false;
    store.remove(uid);
    return true;
  }

  @override
  Future<Map<String, dynamic>?> fetchLiveDailyPuzzleJson(String dateKey) async {
    if (failNetwork) return null;
    return liveDailies[dateKey];
  }

  @override
  Future<Map<String, Map<String, dynamic>>?> fetchDailyArchiveJson({
    required String upToDateKey,
    int limit = 31,
  }) async {
    if (failNetwork) return null;
    final out = <String, Map<String, dynamic>>{};
    for (final entry in liveDailies.entries) {
      if (entry.key.compareTo(upToDateKey) <= 0) {
        out[entry.key] = entry.value;
      }
    }
    return out;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(_launchScreensSeen);
  });

  group('TurkishText, ComboEconomy & HintPricingCurve', () {
    test('normalizes Turkish and English letters accurately', () {
      expect(TurkishText.normalizeLetter('i', language: 'tr'), 'İ');
      expect(TurkishText.normalizeLetter('ı', language: 'tr'), 'I');
      expect(TurkishText.normalizeLetter('ş', language: 'tr'), 'Ş');
      expect(TurkishText.normalizeLetter('ğ', language: 'tr'), 'Ğ');
      expect(TurkishText.normalizeLetter('w', language: 'tr'), '');

      expect(TurkishText.normalizeLetter('i', language: 'en'), 'I');
      expect(TurkishText.normalizeLetter('w', language: 'en'), 'W');
      expect(TurkishText.normalizeLetter('ş', language: 'en'), '');
    });

    test('combo rewards escalate smoothly at 2x, 3x, 4x+ with balanced cap', () {
      final c1 = ComboEconomy.rewardFor(1);
      final c2 = ComboEconomy.rewardFor(2);
      final c3 = ComboEconomy.rewardFor(3);
      final c4 = ComboEconomy.rewardFor(4);
      final c5 = ComboEconomy.rewardFor(5);
      final c10 = ComboEconomy.rewardFor(10);

      expect(c1.coins, 1);
      expect(c2.coins, 2);
      expect(c3.coins, 3);
      expect(c4.coins, 4);
      expect(c5.coins, 5);
      expect(c10.coins, 5);
      expect(c4.score, greaterThan(c3.score));
      expect(c3.score, greaterThan(c2.score));
    });

    test('hint pricing escalates 10 -> 15 -> 25 -> 40 -> 60 and scales score 4x',
        () {
      expect(HintPricingCurve.coinCostFor(HintTicketType.letter, 0), 10);
      expect(HintPricingCurve.coinCostFor(HintTicketType.letter, 1), 15);
      expect(HintPricingCurve.coinCostFor(HintTicketType.letter, 2), 25);
      expect(HintPricingCurve.coinCostFor(HintTicketType.letter, 3), 40);
      expect(HintPricingCurve.coinCostFor(HintTicketType.letter, 4), 60);
      expect(HintPricingCurve.scoreCostFor(HintTicketType.letter, 1), 60);

      expect(HintPricingCurve.coinCostFor(HintTicketType.word, 0), 25);
      expect(HintPricingCurve.coinCostFor(HintTicketType.word, 1), 40);
      expect(HintPricingCurve.coinCostFor(HintTicketType.word, 2), 60);
    });
  });

  group('PuzzleRepository & Zero-Repeat Assets', () {
    test(
        'all 173 current boards have unique answers and consistent crossings',
        () async {
      final repo = PuzzleRepository();
      final content = await repo.loadAll();

      expect(content.packs.length, 5);
      expect(content.packs.any((p) => p.id == 'atasozleri'), isFalse);
      expect(content.dailyBank.puzzles.length, 15);
      expect(content.sprintBank.items.length, 40);
      expect(content.calendar, hasLength(90));
      expect(content.megaBank.items.length, 6);

      expect(content.sundayBank!.puzzles, hasLength(12));
      for (final pack in content.packs) {
        expect(pack.levels, hasLength(20));
        expect(pack.levels.first.rows, pack.id == 'anagram' ? 12 : 6);
        expect(pack.levels.last.rows, pack.id == 'anagram' ? 12 : 10);
        for (final level in pack.levels) {
          expect(level.entries.length, greaterThanOrEqualTo(8),
              reason: level.id);
        }
      }
      final boards = [
        for (final pack in content.packs) ...pack.levels,
        ...content.dailyBank.puzzles,
        ...content.sundayBank!.puzzles,
        for (final item in content.megaBank.items) item.puzzle,
        for (final item in content.sprintBank.items) item.puzzle,
      ];
      expect(boards, hasLength(173));
      expect(boards.map((p) => p.id).toSet(), hasLength(boards.length));
      final answers = <String, String>{};
      final clues = <String>{};
      for (final board in boards) {
        for (final entry in board.entries) {
          expect(answers[entry.answer], isNull,
              reason: '${entry.answer} repeated in ${board.id}');
          answers[entry.answer] = board.id;
          final clue = entry.clue.replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
          if (!board.isAnagram) {
            expect(clues.add(clue), isTrue, reason: '${board.id} repeats $clue');
          }
          for (final cell in entry.cells) {
            expect(board.entryAt(cell.row, cell.col, entry.direction), entry);
            expect(board.solutionAt(cell.row, cell.col),
                entry.answer[entry.indexOfCell(cell.row, cell.col)]);
          }
        }
      }

      expect(answers, hasLength(1986));
      for (final item in content.sprintBank.items) {
        expect(item.puzzle.rows, 5);
        expect(item.puzzle.cols, 5);
      }

      final megaSizes =
          content.megaBank.items.map((i) => i.puzzle.rows).toSet();
      expect(megaSizes, containsAll([12, 15, 20]));
      expect(
        content.megaBank.items.last.puzzle.entries.length,
        greaterThanOrEqualTo(35),
      );

      // Yeşilçam paketinde kişi/film tema çeşitliliği garantisi (ör. max 2 Adile/Hafize sorusu!)
      final yesilcam = content.packs.firstWhere((p) => p.id == 'yesilcam');
      final adileCount = yesilcam.levels
          .expand((l) => l.entries)
          .where((e) {
            final t = '${e.answer} ${e.clue}'
                .replaceAll('İ', 'i')
                .replaceAll('I', 'ı')
                .toLowerCase();
            return t.contains('adile') ||
                t.contains('naşit') ||
                t.contains('hafize');
          })
          .length;
      expect(
        adileCount,
        lessThanOrEqualTo(2),
        reason: 'Yeşilçam paketinde en fazla 2 Adile Naşit / Hafize Ana sorusu olabilir',
      );
    });
  });

  group('GameController, Escalating Hints, Notebook & Mini Sprint', () {
    test('Anagram bounds cover every cell and share text is not a giant puzzle',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final pack = app.packsForModule('anagram').single;
      for (final board in pack.levels) {
        final b = board.visibleBounds;
        for (final cell in board.entries.expand((e) => e.cells)) {
          expect(cell.row, inInclusiveRange(b.top, b.top + b.rows - 1));
          expect(cell.col, inInclusiveRange(b.left, b.left + b.cols - 1));
        }
      }
      expect(pack.levels[2].bonusWords, contains('KAPMA'));
      final text = ShareCardFormatter.formatPuzzleResult(
        headerLabel: 'Türkçe Anagram',
        puzzle: pack.levels.last,
        hintOrLockedCells: const {},
        elapsedSeconds: 60,
        stars: 3,
        maxCombo: 1,
        hintsUsed: 0,
      );
      expect(text, isNot(contains('Dev Bulmaca')));
      expect(text, contains('8 harften 15 kelime'));
    });

    test('Anagram accepts a complete pool word anywhere and pays once',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final pack = app.packsForModule('anagram').single;
      final board = pack.levels.first;
      final controller = GameController(
        puzzle: board,
        storageKey: board.id,
        language: 'tr',
        isDaily: false,
        appState: app,
        enableInternalTimer: false,
      );
      addTearDown(controller.dispose);
      final first = board.entries.last;
      final beforeCoins = app.coins;
      expect(await controller.submitAnagramWord('ZZZZZZ'), AnagramWordResult.notOnBoard);
      expect(await controller.submitAnagramWord(first.answer), AnagramWordResult.solved);
      expect(controller.isEntrySolved(first), isTrue);
      expect(app.coins, greaterThan(beforeCoins));
      final afterCoins = app.coins;
      expect(await controller.submitAnagramWord(first.answer), AnagramWordResult.alreadySolved);
      expect(app.coins, afterCoins);
      for (final entry in board.entries) {
        if (!controller.isEntrySolved(entry)) {
          await controller.submitAnagramWord(entry.answer);
        }
      }
      expect(controller.isCompleted, isTrue);
      expect(await controller.submitAnagramWord(first.answer),
          AnagramWordResult.ignored);
      expect(app.isLevelUnlocked(pack, 1), isTrue);
      expect(app.stateFor(board.id)!.completed, isTrue);
    });

    test(
        'awards escalating combo coins & score on consecutive solved words and unlocks next level',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      final yesilcam = appState.packs.firstWhere((p) => p.id == 'yesilcam');
      final lvl1 = yesilcam.levels.first;
      CompletionReward? receivedReward;
      final controller = GameController(
        puzzle: lvl1,
        storageKey: lvl1.id,
        language: yesilcam.language,
        isDaily: false,
        appState: appState,
        onPuzzleCompleted: (r) => receivedReward = r,
      );

      final startCoins = appState.coins;
      final startScore = appState.score;

      for (final entry in lvl1.entries) {
        if (controller.isCompleted) break;
        final chars = entry.answer.characters.toList();
        for (var i = 0; i < entry.cells.length; i++) {
          if (controller.isCompleted) break;
          final cell = entry.cells[i];
          if (controller.letterAt(cell.row, cell.col) != chars[i]) {
            controller.selectCell(cell.row, cell.col);
            await controller.inputLetter(chars[i]);
          }
        }
      }

      expect(controller.isCompleted, isTrue);
      expect(controller.maxComboInSession, greaterThanOrEqualTo(2));
      expect(controller.sessionComboCoins, greaterThan(10));
      expect(appState.score, greaterThan(startScore));
      expect(appState.coins, greaterThan(startCoins));
      expect(receivedReward, isNotNull);
      expect(receivedReward!.comboCoinsEarned, controller.sessionComboCoins);
      expect(receivedReward!.scoreEarned, greaterThan(45));
      expect(appState.isLevelUnlocked(yesilcam, 1), isTrue);

      controller.dispose();
      appState.dispose();
    });

    test('clue arrows skip solved clues and cycle only unsolved ones',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final lvl = appState.packs
          .expand((p) => p.levels)
          .firstWhere((l) => l.orderedEntries.length >= 6);
      final ctrl = GameController(
        puzzle: lvl,
        storageKey: 'nav_${lvl.id}',
        language: 'tr',
        isDaily: false,
        appState: appState,
        enableInternalTimer: false,
        persistSession: false,
      );
      // İlk üç soruyu çöz.
      for (final entry in lvl.orderedEntries.take(3)) {
        final chars = entry.answer.characters.toList();
        for (var i = 0; i < entry.cells.length; i++) {
          final cell = entry.cells[i];
          if (ctrl.letterAt(cell.row, cell.col) == chars[i]) continue;
          if (ctrl.isCellProtected(cell.row, cell.col)) continue;
          ctrl.selectCell(cell.row, cell.col);
          if (ctrl.activeEntry?.id != entry.id) ctrl.toggleDirection();
          await ctrl.inputLetter(chars[i]);
        }
      }
      final unsolved = lvl.orderedEntries
          .where((e) => !ctrl.isEntrySolved(e))
          .map((e) => e.id)
          .toSet();
      expect(unsolved.length, lessThan(lvl.orderedEntries.length));
      expect(unsolved, isNotEmpty);

      final seenForward = <String>{};
      for (var i = 0; i < lvl.orderedEntries.length * 2; i++) {
        ctrl.nextClue();
        final id = ctrl.activeEntry!.id;
        expect(unsolved, contains(id));
        seenForward.add(id);
      }
      expect(seenForward, unsolved);
      for (var i = 0; i < lvl.orderedEntries.length * 2; i++) {
        ctrl.previousClue();
        expect(unsolved, contains(ctrl.activeEntry!.id));
      }
      ctrl.dispose();
      appState.dispose();
    });

    test('a half-finished replay resumes where the player left off',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final lvl = appState.packs.first.levels.first;
      GameController open() => GameController(
            puzzle: lvl,
            storageKey: lvl.id,
            language: 'tr',
            isDaily: false,
            appState: appState,
            enableInternalTimer: false,
          );
      await appState.completePuzzle(
        storageKey: lvl.id,
        finalState: PuzzleSaveState(
          puzzleId: lvl.id,
          completed: true,
          letters: {
            for (final e in lvl.entries)
              for (var i = 0; i < e.cells.length; i++)
                e.cells[i].key: e.answer.characters.elementAt(i),
          },
        ),
        isDaily: false,
      );

      // Tam çözüm kayıtlıyken tekrar oyun boş tahtayla başlar.
      final replay = open();
      expect(replay.isReplay, isTrue);
      final entry = lvl.entries.firstWhere(
        (e) => !lvl.revealed.any((r) => r.key == e.cells.first.key),
      );
      final cell = entry.cells.first;
      expect(replay.letterAt(cell.row, cell.col), anyOf(isNull, isEmpty));

      replay.selectCell(cell.row, cell.col);
      await replay.inputLetter(entry.answer.characters.first);
      replay.pauseTimer(silent: true);
      await Future<void>.delayed(Duration.zero);
      replay.dispose();

      // Yarım bırakılan tekrar oyunu kaldığı yerden açılır.
      final again = open();
      expect(again.isReplay, isTrue);
      expect(
        again.letterAt(cell.row, cell.col),
        entry.answer.characters.first,
      );
      expect(appState.stateFor(lvl.id)!.completed, isTrue);
      again.dispose();
      appState.dispose();
    });

    test('replaying a completed puzzle gives no combo coins or score',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      final lvl1 = appState.packs.first.levels.first;
      Future<void> solveAll(GameController controller) async {
        for (final entry in lvl1.entries) {
          final chars = entry.answer.characters.toList();
          for (var i = 0; i < entry.cells.length; i++) {
            if (controller.isCompleted) return;
            final cell = entry.cells[i];
            if (controller.letterAt(cell.row, cell.col) != chars[i]) {
              controller.selectCell(cell.row, cell.col);
              await controller.inputLetter(chars[i]);
            }
          }
        }
      }

      final first = GameController(
        puzzle: lvl1,
        storageKey: lvl1.id,
        language: 'tr',
        isDaily: false,
        appState: appState,
        enableInternalTimer: false,
      );
      expect(first.isReplay, isFalse);
      await solveAll(first);
      expect(first.isCompleted, isTrue);
      first.dispose();

      final coinsAfterFirst = appState.coins;
      final replay = GameController(
        puzzle: lvl1,
        storageKey: lvl1.id,
        language: 'tr',
        isDaily: false,
        appState: appState,
        enableInternalTimer: false,
      );
      expect(replay.isReplay, isTrue);
      await solveAll(replay);
      expect(replay.isCompleted, isTrue);
      expect(replay.sessionComboCoins, 0);
      expect(replay.sessionComboScore, 0);
      // Tekrar oyunda en fazla yıldız iyileştirme bonusu (10) verilebilir.
      expect(appState.coins - coinsAfterFirst, lessThanOrEqualTo(10));

      replay.dispose();
      appState.dispose();
    });

    test('Pazar Eki opens only on Sunday, rotates weekly and pays 2x daily',
        () async {
      final monday = _createSilentAppState(
        clock: () => DateTime(2026, 12, 14, 10),
      );
      await monday.initialize();
      expect(monday.isSundayToday, isFalse);
      expect(monday.todaySundayPuzzle, isNull);
      monday.dispose();

      var now = DateTime(2026, 12, 13, 10); // pazar
      final appState = _createSilentAppState(clock: () => now);
      await appState.initialize();
      expect(appState.isSundayToday, isTrue);
      final puzzle = appState.todaySundayPuzzle;
      expect(puzzle, isNotNull);
      expect(puzzle!.rows, 10);
      expect(puzzle.entries.length, greaterThan(10));
      expect(appState.isTodaySundayCompleted, isFalse);

      final coinsBefore = appState.coins;
      final reward = await appState.completePuzzle(
        storageKey: appState.todaySundayStorageKey,
        finalState: PuzzleSaveState(
          puzzleId: puzzle.id,
          elapsedSeconds: 300,
          completed: true,
        ),
        isDaily: false,
        rewardMultiplier: AppState.sundayRewardMultiplier,
      );
      expect(reward.stars, 3);
      expect(reward.coinsEarned, (3 * 2 + 8) * 4);
      expect(appState.coins - coinsBefore, 56);
      expect(appState.isTodaySundayCompleted, isTrue);
      // Pazar Eki günlük seriyi etkilemez.
      expect(appState.isTodayDailyCompleted, isFalse);

      // 12 ardışık pazar, 12 farklı bulmaca.
      final ids = <String>{};
      for (var w = 0; w < 12; w++) {
        now = DateTime(2026, 12, 13 + 7 * w, 10);
        ids.add(appState.todaySundayPuzzle!.id);
      }
      expect(ids.length, 12);
      appState.dispose();
    });

    test('replaying a solved puzzle gives no extra score unless stars improve',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final lvl = appState.packs.first.levels.first;
      Future<CompletionReward> solve(int hints) => appState.completePuzzle(
            storageKey: lvl.id,
            finalState: PuzzleSaveState(
              puzzleId: lvl.id,
              elapsedSeconds: 60,
              completed: true,
              hintsUsed: hints,
            ),
            isDaily: false,
          );
      await solve(3); // 1 yıldız, ilk çözüm
      final scoreAfterFirst = appState.score;
      final same = await solve(3);
      expect(same.scoreEarned, 0);
      expect(appState.score, scoreAfterFirst);
      final better = await solve(0); // 3 yıldız: rekor
      expect(better.scoreEarned, 10);
      appState.dispose();
    });

    test('partial sync keeps only moves made during the push', () {
      final t0 = DateTime(2026, 12, 18, 10);
      final pushed = const SyncBasket(ownerUid: 'u1').record(
        dedupeKey: 'combo_a',
        kind: SyncActionKind.wordCombo,
        summaryTr: 'Kombo',
        coinDelta: 30,
        scoreDelta: 12,
        timestamp: t0,
      );
      // Gönderim sürerken yeni bir kazanç geldi.
      final current = pushed.record(
        dedupeKey: 'combo_b',
        kind: SyncActionKind.wordCombo,
        summaryTr: 'Kombo',
        coinDelta: 5,
        timestamp: t0.add(const Duration(seconds: 1)),
      );
      final after = current.afterPartialSync(pushed: pushed, uid: 'u1');
      expect(after.coinDelta, 5);
      expect(after.scoreDelta, 0);
      expect(after.items.map((e) => e.dedupeKey), ['combo_b']);
      expect(after.ownerUid, 'u1');
      expect(after.hasPendingChanges, isTrue);
    });

    test('merge takes streak and shields from the most recent side', () {
      // Yerelde seri kırıldı (bugün 1), bulutta eski 10'luk seri var.
      const local = PlayerProfile(
        dailyStreak: 1,
        lastDailyDate: '2026-12-18',
        streakFreezeCount: 0,
        lastStreakFreezeDate: '2026-12-10',
      );
      const cloud = PlayerProfile(
        dailyStreak: 10,
        lastDailyDate: '2026-12-14',
        streakFreezeCount: 1,
        lastStreakFreezeDate: '2026-12-01',
      );
      final merged = ProfileMerger.merge(local: local, cloud: cloud);
      expect(merged.dailyStreak, 1);
      expect(merged.streakFreezeCount, 0);
      // Aynı gün: büyük olan korunur.
      final tie = ProfileMerger.merge(
        local: local,
        cloud: const PlayerProfile(dailyStreak: 4, lastDailyDate: '2026-12-18'),
      );
      expect(tie.dailyStreak, 4);
    });

    test('archive and word totals follow calendar days and the actual boards',
        () async {
      final app = _createSilentAppState(clock: () => DateTime(2028, 3, 5));
      await app.initialize();
      addTearDown(app.dispose);
      expect(app.dailyArchiveEntries.first.dateKey, '2028-03-05');
      expect(app.dailyArchiveEntries[5].dateKey, '2028-02-29');
      expect(app.dailyArchiveEntries.last.dateKey, '2028-02-20');
      final daily = app.todayDailyPuzzle!;
      final sunday = app.todaySundayPuzzle!;
      for (final board in [daily, sunday]) {
        await app.completePuzzle(
          storageKey: board == daily
              ? app.todayDailyStorageKey
              : app.todaySundayStorageKey,
          finalState: PuzzleSaveState(puzzleId: board.id, completed: true),
          isDaily: board == daily,
        );
      }
      expect(app.totalWordsSolved, daily.entries.length + sunday.entries.length);
      expect(app.totalSolvedPuzzles, 2);
    });

    test('old saves resume on their original board after content updates',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final level = app.packs.first.levels[5];
      expect(level.entries.map((e) => e.answer),
          isNot(anyOf(contains('PARK'), contains('BANK'))));
      await app.savePuzzleProgress(level.id, PuzzleSaveState.fromJson({
        'puzzleId': level.id,
        'letters': {'0,0': 'B'},
        'lockedCells': ['0,0'],
      }));
      final c = GameController(
        appState: app,
        puzzle: level,
        storageKey: level.id,
        isDaily: false,
        language: 'tr',
        enableInternalTimer: false,
      );
      addTearDown(c.dispose);
      expect(c.puzzle.solutionAt(0, 0), 'B');
      expect(c.puzzle.entries.map((e) => e.answer), contains('BANK'));
      expect(c.isLocked(0, 0), isTrue);
      c.pauseTimer();
      expect(app.stateFor(level.id)!.toJson()['edition'], 1);

      final second = app.boardForSave(level, level.id);
      expect(second.edition, 1);
      await app.savePuzzleProgress(
          level.id, PuzzleSaveState(puzzleId: level.id, edition: 2));
      final v2 = app.boardForSave(level, level.id);
      expect(v2.edition, 2);
      expect(v2.entries.map((e) => e.answer), contains('PARK'));
      // 1. baskıdan sonra değişmemiş, 2. baskıdan sonra değişmiş tahta.
      final first = app.packs.first.levels.first;
      await app.savePuzzleProgress(
          first.id, PuzzleSaveState(puzzleId: first.id, edition: 1));
      expect(app.boardForSave(first, first.id).entries.map((e) => e.answer),
          contains('SOKAK'));
      await app.savePuzzleProgress(
          first.id, PuzzleSaveState(puzzleId: first.id));
      expect(app.boardForSave(first, first.id), same(first));
    });

    test('daily reset keeps time, hint costs and ranking restrictions',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final level = app.todayDailyPuzzle!;
      final key = app.todayDailyStorageKey;
      await app.savePuzzleProgress(key, PuzzleSaveState(
        puzzleId: level.id,
        elapsedSeconds: 41,
        hintsUsed: 1,
        letterPaidHints: 1,
        mistakesCount: 2,
      ));
      final c = GameController(
        appState: app,
        puzzle: level,
        storageKey: key,
        isDaily: true,
        language: 'tr',
        enableInternalTimer: false,
      );
      addTearDown(c.dispose);
      await c.resetBoard();
      expect(c.elapsedSeconds, 41);
      expect(c.hintsUsed, 1);
      expect(c.nextLetterHintCoins, 15);
      expect(c.mistakesCount, 2);
      expect(app.todayDailyUsedHints, isTrue);
    });

    test('a successful paid check persists the next price immediately',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final level = app.packs.first.levels.first;
      final c = GameController(
        appState: app,
        puzzle: level,
        storageKey: level.id,
        isDaily: false,
        language: 'tr',
        enableInternalTimer: false,
      );
      addTearDown(c.dispose);
      final cell = c.selectedCell;
      await c.inputLetter(level.solutionAt(cell.row, cell.col)!);
      await c.checkMistakes();
      await c.checkMistakes();
      expect(c.wrongMarkedCellCount, 0);
      expect(app.stateFor(level.id)!.checkPaidHints, 1);
    });

    test('crossing answers count twice in Sprint and once each in notebook',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final data = <String, dynamic>{
        'id': 'cross', 'level': 1, 'title': 'Test', 'difficulty': 'Test',
        'rows': 3, 'cols': 3,
        'revealed': [
          {'row': 0, 'col': 1}, [2, 1], [1, 0], [1, 2],
        ],
        'entries': [
          {'row': 0, 'col': 1, 'number': 1, 'direction': 'down',
            'answer': 'CAT', 'clue': 'Kedi (A1)'},
          {'row': 1, 'col': 0, 'number': 2, 'direction': 'across',
            'answer': 'HAT', 'clue': 'Şapka (A1)'},
        ],
      };
      final board = CrosswordPuzzle.fromJson(data);
      var solved = 0;
      GameController controller() => GameController(
        appState: app,
        puzzle: board,
        storageKey: board.id,
        isDaily: false,
        language: 'en',
        persistSession: false,
        enableInternalTimer: false,
        onWordSolved: (_, _, _, words) => solved += words,
      );
      final sprint = controller();
      addTearDown(sprint.dispose);
      await sprint.inputLetter('A');
      expect(sprint.isCompleted, isTrue);
      expect(solved, 2);
      expect(app.learnedEnglishWords.map((w) => w.timesSolved),
          orderedEquals([1, 1]));
      final hinted = controller();
      addTearDown(hinted.dispose);
      await hinted.inputLetter('Z');
      expect(hinted.hasWrongCompletedWord, isTrue);
      await hinted.revealActiveWord();
      expect(hinted.hasWrongCompletedWord, isFalse);
      expect(app.learnedEnglishWords.map((w) => w.timesSolved),
          orderedEquals([2, 2]));
      expect(solved, 2);
    });

    test('daily finished after midnight still counts for the streak', () async {
      var now = DateTime(2026, 12, 16, 23, 58);
      final appState = _createSilentAppState(clock: () => now);
      await appState.initialize();
      Future<void> solveDaily(String dateKey) => appState.completePuzzle(
            storageKey: 'daily_$dateKey',
            finalState: PuzzleSaveState(
              puzzleId: 'daily_$dateKey',
              elapsedSeconds: 90,
              completed: true,
            ),
            isDaily: true,
            dailyDateKey: dateKey,
          );
      await solveDaily('2026-12-16');
      expect(appState.dailyStreak, 1);

      // 17'sinin bulmacası 23:58'de açıldı, 00:02'de bitti.
      now = DateTime(2026, 12, 18, 0, 2);
      await solveDaily('2026-12-17');
      expect(appState.dailyStreak, 2);

      // Aynı gün 18'inin bulmacası seriyi sürdürür.
      await solveDaily('2026-12-18');
      expect(appState.dailyStreak, 3);
      appState.dispose();
    });

    test('cancelled Google sign-in is flagged and keeps guest mode',
        () async {
      final auth = _FakeAuthService()..cancelNextSignIn = true;
      final appState = _createSilentAppState(
        authService: auth,
        cloudSyncService: _FakeCloudSyncService(),
      );
      await appState.initialize();

      final cancelled = await appState.signInWithGoogleAndSync();
      expect(cancelled.success, isFalse);
      expect(cancelled.cancelled, isTrue);
      expect(appState.isSignedIn, isFalse);
      expect(appState.isAuthBusy, isFalse);

      final ok = await appState.signInWithGoogleAndSync();
      expect(ok.success, isTrue);
      expect(ok.cancelled, isFalse);
      expect(appState.isSignedIn, isTrue);
      appState.dispose();
    });

    test('leaderboard is opt-in, hides real name, skips hinted solves',
        () async {
      final board = _FakeLeaderboardService();
      final appState = _createSilentAppState(
        authService: _FakeAuthService(),
        cloudSyncService: _FakeCloudSyncService(),
        leaderboardService: board,
      );
      await appState.initialize();

      // Girişsiz katılım yok; varsayılan kapalı.
      expect(appState.leaderboardOptIn, isFalse);
      expect(await appState.setLeaderboardOptIn(true), isFalse);

      await appState.signInWithGoogleAndSync();
      expect(appState.canUseLeaderboard, isTrue);
      // Google adı ("Fatih Test") sıralamada kullanılmaz.
      expect(appState.leaderboardName, 'Oyuncu UID_');

      // Katılım kapalıyken çözülen günlük gönderilmez.
      final daily = appState.todayDailyPuzzle!;
      await appState.completePuzzle(
        storageKey: appState.todayDailyStorageKey,
        finalState: PuzzleSaveState(
          puzzleId: daily.id,
          elapsedSeconds: 95,
          completed: true,
        ),
        isDaily: true,
        dailyDateKey: appState.todayDateKey,
      );
      await Future<void>.delayed(Duration.zero);
      expect((await appState.fetchTodayLeaderboard())!, isEmpty);

      expect(await appState.setLeaderboardOptIn(true), isTrue);
      await appState.updateDisplayName('Bulmacacı');
      expect(appState.leaderboardName, 'Bulmacacı');
      appState.dispose();

      // Yeni gün / yeni oyuncu: ipucusuz çözüm gönderilir, ipuçlu gönderilmez.
      Future<AppState> signedIn({required bool optIn}) async {
        // Her oyuncu kendi temiz cihazında.
        SharedPreferences.setMockInitialValues(_launchScreensSeen);
        final s = _createSilentAppState(
          authService: _FakeAuthService(),
          cloudSyncService: _FakeCloudSyncService(),
          leaderboardService: board,
        );
        await s.initialize();
        await s.signInWithGoogleAndSync();
        if (optIn) await s.setLeaderboardOptIn(true);
        return s;
      }

      final hinted = await signedIn(optIn: true);
      await hinted.completePuzzle(
        storageKey: hinted.todayDailyStorageKey,
        finalState: PuzzleSaveState(
          puzzleId: daily.id,
          elapsedSeconds: 40,
          hintsUsed: 2,
          completed: true,
        ),
        isDaily: true,
        dailyDateKey: hinted.todayDateKey,
      );
      await Future<void>.delayed(Duration.zero);
      expect(hinted.todayDailyUsedHints, isTrue);
      await hinted.savePuzzleProgress(
        hinted.todayDailyStorageKey,
        PuzzleSaveState(puzzleId: daily.id),
      );
      expect(hinted.todayDailyUsedHints, isTrue);
      await hinted.completePuzzle(
        storageKey: hinted.todayDailyStorageKey,
        finalState: PuzzleSaveState(puzzleId: daily.id, completed: true),
        isDaily: true,
      );
      expect(hinted.todayDailyUsedHints, isTrue);
      expect((await hinted.fetchTodayLeaderboard())!, isEmpty);
      hinted.dispose();

      final clean = await signedIn(optIn: true);
      await clean.completePuzzle(
        storageKey: clean.todayDailyStorageKey,
        finalState: PuzzleSaveState(
          puzzleId: daily.id,
          elapsedSeconds: 88,
          completed: true,
        ),
        isDaily: true,
        dailyDateKey: clean.todayDateKey,
      );
      await Future<void>.delayed(Duration.zero);
      final top = (await clean.fetchTodayLeaderboard())!;
      expect(top, hasLength(1));
      expect(top.single.seconds, 88);
      expect(top.single.name, 'Oyuncu UID_');
      expect(top.single.uid, clean.myLeaderboardUid);

      // Katılımı kapatınca kayıtlar silinir.
      await clean.setLeaderboardOptIn(false);
      await Future<void>.delayed(Duration.zero);
      expect(board.deletedFor, contains('uid_test_1'));
      expect((await clean.fetchTodayLeaderboard())!, isEmpty);

      // Hesap silme de sıralama kayıtlarını temizler.
      board.deletedFor.clear();
      await clean.deleteAccountAndCloudData();
      expect(board.deletedFor, contains('uid_test_1'));
      clean.dispose();
    });

    test('G-1: a guest reset never wipes the account backup', () async {
      final cloud = _FakeCloudSyncService(initial: {
        'uid_test_1': const PlayerProfile(coins: 900, score: 4000),
      });
      final app = _createSilentAppState(
        authService: _FakeAuthService(),
        cloudSyncService: cloud,
      );
      await app.initialize();
      addTearDown(app.dispose);
      await app.signInWithGoogleAndSync();
      expect(app.coins, 900);

      await app.signOutGoogle();
      await app.resetAllProgress();
      expect(app.coins, 80);
      // Tekrar girişte sunucuya önce ulaşılamasa da yedek korunur.
      cloud.failNetwork = true;
      await app.signInWithGoogleAndSync();
      await app.spendCoins(5);
      cloud.failNetwork = false;
      await app.syncCloudNow();
      expect(app.coins, greaterThanOrEqualTo(895));
      expect(cloud.store['uid_test_1']!.score, 4000);

      // Giriş yapmışken sıfırlama bulutu da sıfırlar.
      await app.resetAllProgress();
      await app.syncCloudNow();
      expect(cloud.store['uid_test_1']!.score, 0);
    });

    test('G-2: failed deletions keep the account and are retried', () async {
      final board = _FakeLeaderboardService();
      final cloud = _FakeCloudSyncService();
      final app = _createSilentAppState(
        authService: _FakeAuthService(),
        cloudSyncService: cloud,
        leaderboardService: board,
      );
      await app.initialize();
      addTearDown(app.dispose);
      await app.signInWithGoogleAndSync();
      await app.setLeaderboardOptIn(true);

      board.failDelete = true;
      final blocked = await app.deleteAccountAndCloudData();
      expect(blocked.success, isFalse);
      expect(app.isSignedIn, isTrue);
      expect(cloud.store, contains('uid_test_1'));

      await app.setLeaderboardOptIn(false);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(await StorageService().loadPendingLeaderboardDelete(), 'uid_test_1');
      board.failDelete = false;
      await app.handleAppResumed();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(board.deletedFor, ['uid_test_1']);
      expect(await StorageService().loadPendingLeaderboardDelete(), isNull);
    });

    test('G-7: a reset never hides public leaderboard entries', () async {
      final board = _FakeLeaderboardService();
      final app = _createSilentAppState(
        authService: _FakeAuthService(),
        cloudSyncService: _FakeCloudSyncService(),
        leaderboardService: board,
      );
      await app.initialize();
      addTearDown(app.dispose);
      await app.signInWithGoogleAndSync();
      await app.setLeaderboardOptIn(true);

      await app.resetAllProgress();
      expect(app.leaderboardOptIn, isTrue);
      expect(board.deletedFor, isEmpty);

      await app.setLeaderboardOptIn(false);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(board.deletedFor, ['uid_test_1']);
    });

    test('G-3: public names are cleaned, offensive ones become an alias', () {
      String show(String? n) => PlayerName.forPublic(n, uid: 'abcd1234');
      for (final ok in [
        'Fatih', 'Ayşe Gül', 'Şikâyet Var', 'Akif 34', 'Göttingen', 'Piknik',
        'Kamil', 'Sıkıntı Yok', 'Çiğdem', 'Musikişinas', 'Yarasa',
      ]) {
        expect(show(ok), ok);
      }
      for (final bad in [
        null, '', '   ', '\u200b\u202e', 'Orospu', 'S1KT1R', 's.i.k.t.i.r',
        'amk', 'sen amk', 'www.site.com', 'gel@x', '0532 123 45 67', 'ŞEREFSİZ',
      ]) {
        expect(show(bad), 'Oyuncu ABCD', reason: '$bad');
      }
      expect(show('Ali\u202e  Can'), 'Ali Can');
      expect(show('🙂' * 20).length, lessThanOrEqualTo(24));
    });

    test('G-5: solved boards store no letters, old saves are compacted',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      final lvl = app.packs.first.levels.first;
      final solution = {
        for (final e in lvl.entries)
          for (final (i, c) in e.cells.indexed) c.key: e.answer[i],
      };
      final done = PuzzleSaveState(
        puzzleId: lvl.id,
        completed: true,
        letters: solution,
        lockedCells: const {'0,0'},
      );
      await app.completePuzzle(
          storageKey: lvl.id, finalState: done, isDaily: false);
      expect(app.stateFor(lvl.id)!.letters, isEmpty);
      expect(app.stateFor(lvl.id)!.completed, isTrue);
      app.dispose();

      final half = Map.of(solution)..remove(solution.keys.last);
      await StorageService().saveProfile(PlayerProfile(puzzleStates: {
        lvl.id: done.copyWith(stars: 2),
        'daily_x': PuzzleSaveState(
            puzzleId: lvl.id, completed: true, letters: half),
      }));
      final next = _createSilentAppState();
      await next.initialize();
      addTearDown(next.dispose);
      expect(next.stateFor(lvl.id)!.letters, isEmpty);
      expect(next.stateFor(lvl.id)!.stars, 2);
      expect(next.stateFor('daily_x')!.letters, half);
    });

    test('H-1/H-2: a full unfinished board finishes, locked cells stay right',
        () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final lvl = app.packs.first.levels.first;
      GameController open(void Function(CompletionReward)? done) =>
          GameController(
            puzzle: lvl,
            storageKey: lvl.id,
            language: 'tr',
            isDaily: false,
            appState: app,
            enableInternalTimer: false,
            onPuzzleCompleted: done,
          );

      final revealed = lvl.revealed.first;
      await app.savePuzzleProgress(
        lvl.id,
        PuzzleSaveState(puzzleId: lvl.id, letters: {revealed.key: 'Ğ'}),
      );
      final c = open(null);
      expect(c.letterAt(revealed.row, revealed.col),
          lvl.solutionAt(revealed.row, revealed.col));
      expect(c.isCompleted, isFalse);
      c.dispose();

      await app.savePuzzleProgress(
        lvl.id,
        PuzzleSaveState(puzzleId: lvl.id, letters: {
          for (final e in lvl.entries)
            for (final (i, cell) in e.cells.indexed) cell.key: e.answer[i],
        }),
      );
      final rewards = <CompletionReward>[];
      final stuck = open(rewards.add);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(stuck.isCompleted, isTrue);
      expect(rewards.single.isFirstCompletion, isTrue);
      expect(app.isLevelCompleted(lvl), isTrue);
      stuck.dispose();
      final again = open(rewards.add);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(again.isReplay, isTrue);
      expect(rewards, hasLength(1));
      again.dispose();
    });

    test('K-1: every calendar day has its own board, started ones are kept',
        () async {
      var now = DateTime(2027, 3, 30, 12);
      final app = _createSilentAppState(clock: () => now);
      await app.initialize();
      addTearDown(app.dispose);
      final archive = app.dailyArchiveEntries;
      expect(archive, hasLength(31));
      expect(archive.map((e) => e.puzzle.id).toSet(), hasLength(31));
      expect(app.todayDailyPuzzle!.id, 'daily_2027-03-30');
      final answers = [
        for (final day in archive)
          for (final e in day.puzzle.entries) e.answer,
      ];
      expect(answers.toSet(), hasLength(answers.length));

      final rotating = app.dailyBank!.puzzleForDate(now);
      await app.savePuzzleProgress(app.todayDailyStorageKey,
          PuzzleSaveState(puzzleId: rotating.id, letters: const {'0,0': 'A'}));
      expect(app.todayDailyPuzzle!.id, rotating.id);

      now = DateTime(2027, 3, 31, 12);
      expect(app.todayDailyPuzzle!.id, app.dailyBank!.puzzleForDate(now).id);
    });

    test('K-2: Sprint shows every board before repeating one', () async {
      final app = _createSilentAppState();
      await app.initialize();
      addTearDown(app.dispose);
      final total = app.sprintBank!.items.length;
      expect(total, greaterThanOrEqualTo(40));
      final random = math.Random(7);
      final seen = <String>{};
      for (var run = 0; run < total ~/ 8; run++) {
        for (final item in app.shuffledSprintDeck(random).take(8)) {
          expect(seen.add(item.puzzle.id), isTrue);
          app.markSprintBoardSeen(item.puzzle.id);
        }
      }
    });

    test('P-1: overlapping saves end with the newest profile', () async {
      final storage = StorageService();
      await Future.wait([
        for (var i = 0; i <= 50; i++) storage.saveProfile(PlayerProfile(coins: i)),
      ]);
      expect((await storage.loadProfile()).coins, 50);
    });

    test('paid hint price does not reset when leaving and re-entering',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final lvl = appState.packs.first.levels[4];

      GameController open() => GameController(
            puzzle: lvl,
            storageKey: lvl.id,
            language: 'tr',
            isDaily: false,
            appState: appState,
            enableInternalTimer: false,
          );

      final c1 = open();
      // Ücretsiz bilet hakkını tüket, sonra 1 ücretli harf ipucu al
      while (appState.letterHintTickets > 0) {
        await c1.revealSelectedCell();
      }
      expect(c1.nextLetterHintCoins, 10);
      await c1.revealSelectedCell();
      expect(c1.nextLetterHintCoins, 15);
      c1.pauseTimer(silent: true);
      c1.dispose();

      final c2 = open();
      expect(c2.nextLetterHintCoins, 15);
      await c2.resetBoard();
      expect(c2.nextLetterHintCoins, 15);

      c2.dispose();
      appState.dispose();
    });

    test('double-tapping a hint charges only once', () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final lvl = appState.packs.first.levels[4];
      final c = GameController(
        puzzle: lvl,
        storageKey: lvl.id,
        language: 'tr',
        isDaily: false,
        appState: appState,
        enableInternalTimer: false,
      );
      final ticketsBefore = appState.letterHintTickets;
      expect(ticketsBefore, greaterThan(0));
      final results = await Future.wait([
        c.revealSelectedCell(),
        c.revealSelectedCell(),
      ]);
      expect(appState.letterHintTickets, ticketsBefore - 1);
      expect(results[1].status, HintStatus.nothingToDo);
      expect(c.hintsUsed, 1);

      c.dispose();
      appState.dispose();
    });

    test('arrow-key moveSelection skips black cells and follows the axis',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final lvl = appState.packs.first.levels.first;
      final c = GameController(
        puzzle: lvl,
        storageKey: lvl.id,
        language: 'tr',
        isDaily: false,
        appState: appState,
        persistSession: false,
        enableInternalTimer: false,
      );
      final down = lvl.downEntries.first;
      c.selectCell(down.row, down.col);
      c.moveSelection(1, 0);
      expect(c.selectedCell, down.cells[1]);
      expect(c.direction, WordDirection.down);
      // Izgara dışına taşan hareket seçimi değiştirmez
      final before = c.selectedCell;
      c.moveSelection(-lvl.rows, 0);
      expect(c.selectedCell, before);

      c.dispose();
      appState.dispose();
    });

    test(
        'escalates hint price 10 -> 15 -> 25 -> 40 after free ticket and falls back to Puan when coins run out',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      // Use Level 5 (6x6) so we have plenty of unrevealed cells for 4+ hints
      final lvl = appState.packs.first.levels[4];
      final controller = GameController(
        puzzle: lvl,
        storageKey: lvl.id,
        language: 'tr',
        isDaily: false,
        appState: appState,
      );

      expect(appState.letterHintTickets, 1);
      expect(controller.nextLetterHintCoins, 10);
      final coinsStart = appState.coins; // 120

      // 1) Free ticket used -> 0 coins spent, price stays 10
      final r0 = await controller.revealSelectedCell();
      expect(r0.status, HintStatus.ok);
      expect(appState.letterHintTickets, 0);
      expect(appState.coins, coinsStart);
      expect(controller.nextLetterHintCoins, 10);

      // 2) First paid hint -> 10 coins spent, next becomes 15
      final r1 = await controller.revealSelectedCell();
      expect(r1.status, HintStatus.ok);
      expect(appState.coins, coinsStart - 10);
      expect(controller.nextLetterHintCoins, 15);

      // 3) Second paid hint -> 15 coins spent, next becomes 25
      final r2 = await controller.revealSelectedCell();
      expect(r2.status, HintStatus.ok);
      expect(appState.coins, coinsStart - 25);
      expect(controller.nextLetterHintCoins, 25);

      // 4) Third paid hint -> 25 coins spent, next becomes 40
      final r3 = await controller.revealSelectedCell();
      expect(r3.status, HintStatus.ok);
      expect(appState.coins, coinsStart - 50);
      expect(controller.nextLetterHintCoins, 40);

      // Drain remaining coins and grant score to verify automatic Puan fallback!
      await appState.spendCoins(appState.coins);
      expect(appState.coins, 0);
      await appState.awardComboWord(
        comboCount: 3,
        coinsEarned: 0,
        scoreEarned: 200,
      );

      // 5) Fourth paid hint (40 coins = 160 Puan) -> paid automatically with Puan!
      final r4 = await controller.revealSelectedCell();
      expect(r4.status, HintStatus.ok);
      expect(appState.score, 40);
      expect(controller.nextLetterHintCoins, 60);

      controller.dispose();
      appState.dispose();
    });

    test(
        'automatically records solved English words into Word Notebook and saves Mini Sprint records',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      final ingilizce = appState.packs.firstWhere((p) => p.id == 'ingilizce');
      final lvl1 = ingilizce.levels.first;
      final controller = GameController(
        puzzle: lvl1,
        storageKey: lvl1.id,
        language: 'en',
        isDaily: false,
        appState: appState,
      );

      expect(appState.learnedEnglishCount, 0);

      for (final entry in lvl1.entries) {
        if (controller.isCompleted) break;
        final chars = entry.answer.characters.toList();
        for (var i = 0; i < entry.cells.length; i++) {
          if (controller.isCompleted) break;
          final cell = entry.cells[i];
          if (controller.letterAt(cell.row, cell.col) != chars[i]) {
            controller.selectCell(cell.row, cell.col);
            await controller.inputLetter(chars[i]);
          }
        }
      }

      expect(controller.isCompleted, isTrue);
      expect(appState.learnedEnglishCount, lvl1.entries.length);
      expect(appState.learnedEnglishWords.map((w) => w.timesSolved),
          everyElement(1));

      final firstWord = appState.learnedEnglishWords.first;
      expect(firstWord.meaning, isNotEmpty);
      expect(firstWord.isFavorite, isFalse);

      await appState.toggleWordFavorite(firstWord.word);
      final updated = appState.learnedEnglishWords
          .firstWhere((w) => w.word == firstWord.word);
      expect(updated.isFavorite, isTrue);

      // Mini Sprint record persistence
      final isRecord = await appState.recordSprintResult(
        sprintScore: 360,
        puzzlesSolved: 3,
          maxCombo: 5,
      );
      expect(isRecord, isTrue);
      expect(appState.bestSprintScore, 360);
      expect(appState.bestSprintPuzzles, 3);
      expect(appState.bestCombo, greaterThanOrEqualTo(5));
      final coinsAfter = appState.coins;
      final scoreAfter = appState.score;
      expect(await appState.recordSprintResult(
        sprintScore: 360, puzzlesSolved: 3, maxCombo: 5,
      ), isFalse);
      expect(appState.coins, coinsAfter);
      expect(appState.score, scoreAfter);
      expect(appState.sprintRewardFor(410).coins, 1);

      controller.dispose();
      appState.dispose();
    });

    test(
        'detects completed wrong words immediately and pinpoints exact wrong cells on Kontrol',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      final lvl1 = appState.packs.first.levels.first;
      final controller = GameController(
        puzzle: lvl1,
        storageKey: lvl1.id,
        language: 'tr',
        isDaily: false,
        appState: appState,
      );

      final entry = lvl1.orderedEntries.first;
      final chars = entry.answer.characters.toList();
      CellCoord? sabotagedCell;

      // Fill entry with 1 deliberate wrong letter on an unlocked cell
      for (var i = 0; i < entry.cells.length; i++) {
        final cell = entry.cells[i];
        if (controller.isLocked(cell.row, cell.col)) continue;
        controller.selectCell(cell.row, cell.col);
        if (sabotagedCell == null) {
          sabotagedCell = cell;
          final wrongChar = chars[i] == 'Z' ? 'M' : 'Z';
          await controller.inputLetter(wrongChar);
        } else {
          await controller.inputLetter(chars[i]);
        }
      }

      expect(sabotagedCell, isNotNull);
      expect(controller.hasWrongCompletedWord, isTrue);
      expect(
        controller.isCellInWrongEntry(sabotagedCell!.row, sabotagedCell.col),
        isTrue,
      );
      expect(controller.activeErrorBanner, isNotNull);

      // Run Kontrol -> pinpoints ONLY the exact wrong letter!
      final checkRes = await controller.checkMistakes();
      expect(checkRes.status, HintStatus.ok);
      expect(controller.wrongMarkedCellCount, 1);
      expect(
        controller.isWrong(sabotagedCell.row, sabotagedCell.col),
        isTrue,
      );

      // Fix the wrong letter -> clears error and solves word!
      final rightIdx = entry.indexOfCell(sabotagedCell.row, sabotagedCell.col);
      controller.selectCell(sabotagedCell.row, sabotagedCell.col);
      await controller.inputLetter(chars[rightIdx]);
      expect(controller.isWrong(sabotagedCell.row, sabotagedCell.col), isFalse);
      expect(controller.isEntrySolved(entry), isTrue);

      controller.dispose();
      appState.dispose();
    });

    test(
        'protects solved crossing word letters from backspace, overwrite, and word clear',
        () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      // Use Level 5 (6x6) and find an across/down crossing pair where across has editable cells too
      final puzzle = appState.packs.first.levels[4];
      final controller = GameController(
        puzzle: puzzle,
        storageKey: 'test_protect_${puzzle.id}',
        language: 'tr',
        isDaily: false,
        appState: appState,
        persistSession: false,
      );

      PuzzleEntry? targetAcross;
      PuzzleEntry? solvedDown;
      CellCoord? intersection;

      outer:
      for (final a in puzzle.acrossEntries) {
        for (final d in puzzle.downEntries) {
          for (final cell in a.cells) {
            if (d.containsCell(cell.row, cell.col) &&
                !puzzle.isInitialRevealed(cell.row, cell.col)) {
              targetAcross = a;
              solvedDown = d;
              intersection = cell;
              break outer;
            }
          }
        }
      }

      expect(targetAcross, isNotNull);
      expect(solvedDown, isNotNull);
      expect(intersection, isNotNull);

      // 1) Solve the crossing down word completely so it becomes green/protected
      final downChars = solvedDown!.answer.characters.toList();
      for (var i = 0; i < solvedDown.cells.length; i++) {
        final c = solvedDown.cells[i];
        if (!controller.isCellProtected(c.row, c.col)) {
          controller.selectCell(c.row, c.col);
          await controller.inputLetter(downChars[i]);
        }
      }
      expect(controller.isEntrySolved(solvedDown), isTrue);
      expect(
        controller.isCellProtected(intersection!.row, intersection.col),
        isTrue,
      );
      final protectedChar = controller.letterAt(intersection.row, intersection.col)!;

      // 2) Switch to targetAcross and fill editable cells with wrong letters
      controller.selectEntry(targetAcross!);
      for (final c in targetAcross.cells) {
        if (!controller.isCellProtected(c.row, c.col)) {
          controller.selectCell(c.row, c.col);
          await controller.inputLetter('Z');
        }
      }
      // Try typing directly on the protected intersection cell -> must NOT overwrite it!
      controller.selectCell(intersection.row, intersection.col);
      await controller.inputLetter(protectedChar == 'M' ? 'K' : 'M');
      expect(
        controller.letterAt(intersection.row, intersection.col),
        protectedChar,
      );

      // 3) Repeatedly press backspace from the last cell of targetAcross
      final lastCell = targetAcross.cells.last;
      controller.selectCell(lastCell.row, lastCell.col);
      for (var k = 0; k < targetAcross.cells.length + 2; k++) {
        controller.backspace();
      }

      // Solved crossing letter MUST still be intact and down word MUST remain solved!
      expect(
        controller.letterAt(intersection.row, intersection.col),
        protectedChar,
      );
      expect(controller.isEntrySolved(solvedDown), isTrue);

      // 4) Refill wrong letters and test long-press clearActiveWordEditableCells()
      for (final c in targetAcross.cells) {
        if (!controller.isCellProtected(c.row, c.col)) {
          controller.selectCell(c.row, c.col);
          await controller.inputLetter('Z');
        }
      }
      controller.selectEntry(targetAcross);
      controller.clearActiveWordEditableCells();
      expect(
        controller.letterAt(intersection.row, intersection.col),
        protectedChar,
      );
      for (final c in targetAcross.cells) {
        if (!controller.isCellProtected(c.row, c.col)) {
          expect(controller.letterAt(c.row, c.col), isNull);
        }
      }

      controller.dispose();
      appState.dispose();
    });

    test('buys bundles, unlocks backgrounds & mega puzzles with Puan', () async {
      final appState = _createSilentAppState();
      await appState.initialize();

      await appState.awardComboWord(
        comboCount: 4,
        coinsEarned: 40,
        scoreEarned: 1000,
      );

      final letterBundle = ShopCatalog.all.first;
      final buyRes = await appState.buyShopBundle(letterBundle, useScore: true);
      expect(buyRes.success, isTrue);
      expect(appState.letterHintTickets, 1 + letterBundle.quantity);

      final yesilcamBg = BackgroundCatalog.byId('yesilcam_sinema');
      final bgRes = await appState.unlockBackgroundWithScore(yesilcamBg);
      expect(bgRes.success, isTrue);
      expect(appState.isBackgroundUnlocked(yesilcamBg), isTrue);

      final firstMega = appState.megaBank!.items.first;
      expect(appState.isMegaUnlocked(firstMega), isFalse);
      final megaRes = await appState.unlockMegaEarly(firstMega, useScore: true);
      expect(megaRes.success, isTrue);
      expect(appState.isMegaUnlocked(firstMega), isTrue);

      appState.dispose();
    });

    test('daily puzzle completion increments streak and doubles coins', () async {
      final appState = _createSilentAppState();
      await appState.initialize();
      final daily = appState.todayDailyPuzzle!;

      CompletionReward? reward;
      final controller = GameController(
        puzzle: daily,
        storageKey: appState.todayDailyStorageKey,
        language: 'tr',
        isDaily: true,
        appState: appState,
        onPuzzleCompleted: (r) => reward = r,
      );

      for (var r = 0; r < daily.rows; r++) {
        for (var c = 0; c < daily.cols; c++) {
          if (controller.isCompleted) break;
          final sol = daily.solutionAt(r, c);
          if (sol != null && controller.letterAt(r, c) != sol) {
            controller.selectCell(r, c);
            await controller.inputLetter(sol);
          }
        }
      }

      expect(controller.isCompleted, isTrue);
      expect(appState.isTodayDailyCompleted, isTrue);
      expect(appState.dailyStreak, 1);
      expect(reward!.stars, 3);
      expect(reward!.coinsEarned, 28);
      expect(reward!.newDailyStreak, 1);

      controller.dispose();
      appState.dispose();
    });
  });

  group('Widget Flow Smoke Tests', () {
    testWidgets('10x10 level fits a normal phone without the zoom bar',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = _createSilentAppState();
      await tester.runAsync(() => app.initialize());
      final pack = app.packs.first;
      final board = pack.levels.last;
      expect(board.rows, 10);
      for (final (size, zoom) in [
        (const Size(412, 892), findsNothing),
        (const Size(360, 640), findsOneWidget),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(MaterialApp(home: GameScreen(
          key: ValueKey(size),
          puzzle: board,
          storageKey: board.id,
          language: 'tr',
          packTitle: pack.name,
          primaryColor: pack.primaryColor,
          secondaryColor: pack.secondaryColor,
          surfaceColor: pack.surfaceColor,
          isDaily: false,
          appState: app,
          pack: pack,
          levelIndex: 19,
        )));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byTooltip('Yakınlaştır'), zoom);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    });
    testWidgets('late Anagram pool fits a small phone and disables used tiles',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = _createSilentAppState();
      await tester.runAsync(() => app.initialize());
      final pack = app.packsForModule('anagram').single;
      final board = pack.levels.last;
      await tester.pumpWidget(MaterialApp(home: GameScreen(
        puzzle: board,
        storageKey: board.id,
        language: 'tr',
        packTitle: pack.name,
        primaryColor: pack.primaryColor,
        secondaryColor: pack.secondaryColor,
        surfaceColor: pack.surfaceColor,
        isDaily: false,
        appState: app,
        pack: pack,
        levelIndex: 19,
      )));
      await tester.pumpAndSettle();
      expect(find.byType(ClueBanner), findsNothing);
      expect(find.byTooltip('Geri Al'), findsNothing);
      // Bütün harfler tek satırda ve boş kenarlar kırpılmış olmalı.
      final tops = {
        for (var i = 0; i < board.letterPool.length; i++)
          tester.getTopLeft(find.byKey(ValueKey('anagram_tile_$i'))).dy,
      };
      expect(tops, hasLength(1));
      for (var i = 0; i < board.letterPool.length; i++) {
        expect(tester.getSize(find.byKey(ValueKey('anagram_tile_$i'))).width,
            greaterThan(32));
      }
      expect(pack.levels.first.visibleBounds.rows,
          lessThan(pack.levels.first.rows));
      final tile = find.byKey(const ValueKey('anagram_tile_0'));
      await tester.tap(tile);
      await tester.pump();
      expect(tester.widget<FilledButton>(tile).onPressed, isNull);
      await tester.tap(find.byTooltip('Son harfi sil'));
      await tester.pump();
      expect(tester.widget<FilledButton>(tile).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    });
    testWidgets('opens Background Gallery (10 themes) and switches cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = _createSilentAppState();
      await tester.runAsync(() => appState.initialize());

      await tester.pumpWidget(KonseptBulmacaApp(appState: appState));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Arka Planlar'));
      await tester.pumpAndSettle();

      expect(find.text('Arka Planlar'), findsOneWidget);
      expect(find.text('Gece Yarısı'), findsOneWidget);

      await tester.tap(find.text('Gece Yarısı'));
      await tester.pumpAndSettle();
      expect(appState.selectedBackground.id, 'gece_yarisi');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });

    testWidgets(
        'renders Kareli Home, launches Mini Sprint, Word Notebook, and Yeşilçam Level 1',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = _createSilentAppState();
      await tester.runAsync(() => appState.initialize());

      // Pre-populate a few English words so Word Notebook renders filled cards
      final enLvl1 = appState.packs
          .firstWhere((p) => p.id == 'ingilizce')
          .levels
          .first;
      await tester.runAsync(
        () => appState.recordLearnedEnglishWords(enLvl1.entries),
      );

      await tester.pumpWidget(KonseptBulmacaApp(appState: appState));
      await tester.pumpAndSettle();

      expect(find.text(BrandConfig.appName), findsOneWidget);
      expect(find.text('Mini Sprint'), findsOneWidget);
      expect(find.text('Kelime Defteri'), findsOneWidget);
      expect(find.text('Konsept Bulmaca'), findsOneWidget);
      expect(find.text('İngilizce Bulmaca'), findsOneWidget);
      expect(find.text('Anagram'), findsOneWidget);

      // 0) Open full-screen Profile & Settings page and verify Guest Mode + clean Google connect
      await tester.tap(find.byTooltip('Profil ve Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.text('Profil ve Ayarlar'), findsOneWidget);
      expect(find.text('Hesabını Bağla'), findsOneWidget);
      expect(find.text('Misafir Modu'), findsOneWidget);
      expect(find.text('Google ile Bağla'), findsOneWidget);
      expect(find.text('Çevrimdışı Mod (Yalnız Yerel)'), findsNothing);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      expect(find.text('Q Klavye'), findsOneWidget);
      expect(find.text('F Klavye'), findsOneWidget);
      expect(find.text('Anında Hata Uyarısı'), findsOneWidget);
      expect(find.text('Kronometreyi Göster'), findsOneWidget);
      expect(find.text('Gizlilik Politikası'), findsOneWidget);
      expect(find.text('Hesap ve Veri Silme'), findsOneWidget);
      expect(find.text(BrandConfig.contactEmail), findsOneWidget);
      expect(find.text('Geliştirici: ${BrandConfig.developerName}'), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // 1) Launch Word Notebook + Flashcard review dialog
      await tester.tap(find.text('Kelime Defteri'));
      await tester.pumpAndSettle();
      expect(find.byType(WordNotebookScreen), findsOneWidget);
      expect(find.text('Tekrar Et'), findsOneWidget);
      await tester.tap(find.text('Tekrar Et'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // 2) Launch 90s Mini Sprint
      await tester.tap(find.text('Mini Sprint'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MiniSprintScreen), findsOneWidget);
      expect(find.byType(GameKeyboard), findsOneWidget);
      await tester.tap(find.byTooltip('Çık'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Anagram opens its own pack and playable grid.
      await tester.tap(find.text('Anagram'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleScreen), findsOneWidget);
      await tester.tap(find.text('Türkçe Anagram'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oyna: Seviye 1'));
      await tester.pumpAndSettle();
      expect(find.byType(GameKeyboard), findsNothing);
      expect(find.byType(ClueBanner), findsNothing);
      final puzzle = appState.packsForModule('anagram').single.levels.first;
      final word = puzzle.entries.first.answer;
      final pool = puzzle.letterPool;
      final used = <int>{};
      for (final letter in word.split('')) {
        final index = List.generate(pool.length, (i) => i).firstWhere(
          (i) => !used.contains(i) && pool[i] == letter,
        );
        used.add(index);
        await tester.tap(find.byKey(ValueKey('anagram_tile_$index')));
        await tester.pump();
      }
      await tester.tap(find.text('Kelimeyi gönder'));
      await tester.pumpAndSettle();
      expect(find.textContaining('$word bulundu!'), findsOneWidget);
      expect(appState.stateFor(puzzle.id)!.letters.isNotEmpty, isTrue);
      expect(find.byType(ClueBanner), findsNothing);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İngilizce Bulmaca'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleScreen), findsOneWidget);
      expect(find.text('İngilizce Kelime Avı'), findsOneWidget);
      expect(find.text('Kelime Defteri'), findsOneWidget);
      expect(find.text('Yeşilçam Klasikleri'), findsNothing);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // 3) Launch Yeşilçam Level 1 with Turkish keyboard
      await tester.tap(find.text('Konsept Bulmaca'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeşilçam Klasikleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İlk Perde'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final keyboard = find.byType(GameKeyboard);
      expect(keyboard, findsOneWidget);
      expect(
        find.descendant(of: keyboard, matching: find.text('Ğ')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: keyboard, matching: find.text('Ş')),
        findsOneWidget,
      );

      await tester.tap(find.descendant(of: keyboard, matching: find.text('A')));
      await tester.pump();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });

    testWidgets(
        'showAllCluesSheet opens directly on active clue direction tab and scrolls active clue into view',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = _createSilentAppState();
      await tester.runAsync(() => appState.initialize());

      // Pick a 15x15 Mega puzzle so there are many across & down clues
      final mega15 = appState.megaBank!.items[3].puzzle;
      final controller = GameController(
        puzzle: mega15,
        storageKey: 'test_clues_sheet_${mega15.id}',
        language: 'tr',
        isDaily: false,
        appState: appState,
        persistSession: false,
      );

      // Select a late DOWN clue (near the bottom of the down list!)
      final lateDown = mega15.downEntries[mega15.downEntries.length - 2];
      controller.selectEntry(lateDown);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => showAllCluesSheet(
                    context: ctx,
                    controller: controller,
                    primaryColor: const Color(0xFFA85513),
                  ),
                  child: const Text('Aç'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();

      // Active clue badge must be immediately visible inside the viewport!
      final activeBadge = find.text('${lateDown.number} DİKEY');
      expect(activeBadge, findsOneWidget);
      final badgeRect = tester.getRect(activeBadge);
      expect(badgeRect.top, greaterThanOrEqualTo(0));
      expect(badgeRect.bottom, lessThanOrEqualTo(892));

      controller.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });
  });

  group('Optional Google Sign-In, ProfileMerger & Cloud Sync', () {
    test('ProfileMerger preserves highest metrics, word notebook union, and best puzzle states',
        () {
      const local = PlayerProfile(
        coins: 240,
        score: 500,
        bestCombo: 4,
        bestSprintScore: 310,
        bestSprintPuzzles: 3,
        dailyStreak: 2,
        lastDailyDate: '2026-11-24',
        completedDailyDates: {'2026-11-23', '2026-11-24'},
        soundEnabled: false,
        selectedBackgroundId: 'gece_yarisi',
        unlockedBackgroundIds: {'klasik_kagit', 'gece_yarisi'},
        unlockedMegaIds: {'mega_1'},
        claimedMissionIds: {'m_1'},
        learnedEnglishWords: {
          'APPLE': LearnedWord(
            word: 'APPLE',
            meaning: 'Elma',
            cefrLevel: 'A1',
            timesSolved: 3,
            isFavorite: true,
            firstLearnedIso: '2026-11-20T10:00:00',
          ),
          'LOCAL': LearnedWord(
            word: 'LOCAL',
            meaning: 'Yerel',
            cefrLevel: 'A2',
            timesSolved: 1,
            firstLearnedIso: '2026-11-24T10:00:00',
          ),
        },
        puzzleStates: {
          'y_1': PuzzleSaveState(
            puzzleId: 'y_1',
            completed: true,
            stars: 2,
            bestTimeSeconds: 70,
          ),
          'y_2': PuzzleSaveState(
            puzzleId: 'y_2',
            completed: false,
            letters: {'0,0': 'A', '0,1': 'B', '0,2': 'C'},
          ),
        },
      );

      const cloud = PlayerProfile(
        coins: 180,
        score: 920,
        bestCombo: 6,
        bestSprintScore: 480,
        bestSprintPuzzles: 5,
        dailyStreak: 5,
        lastDailyDate: '2026-11-25',
        completedDailyDates: {'2026-11-25'},
        soundEnabled: true,
        selectedBackgroundId: 'osmanli_cini',
        unlockedBackgroundIds: {'klasik_kagit', 'osmanli_cini'},
        unlockedMegaIds: {'mega_2'},
        claimedMissionIds: {'m_2'},
        learnedEnglishWords: {
          'APPLE': LearnedWord(
            word: 'APPLE',
            meaning: 'Elma',
            cefrLevel: 'A1',
            timesSolved: 5,
            isFavorite: false,
            firstLearnedIso: '2026-11-18T09:00:00',
          ),
          'CLOUD': LearnedWord(
            word: 'CLOUD',
            meaning: 'Bulut',
            cefrLevel: 'A1',
            timesSolved: 2,
            firstLearnedIso: '2026-11-19T09:00:00',
          ),
        },
        puzzleStates: {
          'y_1': PuzzleSaveState(
            puzzleId: 'y_1',
            completed: true,
            stars: 3,
            bestTimeSeconds: 54,
          ),
          'y_2': PuzzleSaveState(
            puzzleId: 'y_2',
            completed: false,
            letters: {'0,0': 'A'},
          ),
          'y_3': PuzzleSaveState(
            puzzleId: 'y_3',
            completed: true,
            stars: 3,
            bestTimeSeconds: 61,
          ),
        },
      );

      final merged = ProfileMerger.merge(local: local, cloud: cloud);
      expect(merged.coins, 240);
      expect(merged.score, 920);
      expect(merged.bestCombo, 6);
      expect(merged.bestSprintScore, 480);
      expect(merged.bestSprintPuzzles, 5);
      expect(merged.dailyStreak, 5);
      expect(merged.lastDailyDate, '2026-11-25');
      expect(merged.completedDailyDates, {'2026-11-23', '2026-11-24', '2026-11-25'});
      expect(merged.soundEnabled, isFalse);
      expect(merged.selectedBackgroundId, 'gece_yarisi');
      expect(merged.unlockedBackgroundIds, containsAll(['klasik_kagit', 'gece_yarisi', 'osmanli_cini']));
      expect(merged.unlockedMegaIds, {'mega_1', 'mega_2'});
      expect(merged.claimedMissionIds, {'m_1', 'm_2'});

      // Word Notebook union
      expect(merged.learnedEnglishWords.keys, containsAll(['APPLE', 'LOCAL', 'CLOUD']));
      expect(merged.learnedEnglishWords['APPLE']!.timesSolved, 5);
      expect(merged.learnedEnglishWords['APPLE']!.isFavorite, isTrue);

      // Puzzle states merge
      expect(merged.puzzleStates['y_1']!.stars, 3);
      expect(merged.puzzleStates['y_1']!.bestTimeSeconds, 54);
      expect(merged.puzzleStates['y_2']!.letters.length, 3);
      expect(merged.puzzleStates['y_3']!.completed, isTrue);
    });

    test('supports guest-first play, optional Google sign-in merge, sign-out, and account deletion',
        () async {
      final fakeAuth = _FakeAuthService();
      final fakeCloud = _FakeCloudSyncService(
        initial: {
          'uid_test_1': const PlayerProfile(
            coins: 300,
            score: 750,
            bestSprintScore: 510,
            unlockedBackgroundIds: {'klasik_kagit', 'osmanli_cini'},
            puzzleStates: {
              'yesilcam_05': PuzzleSaveState(
                puzzleId: 'yesilcam_05',
                completed: true,
                stars: 3,
                bestTimeSeconds: 48,
              ),
            },
          ),
        },
      );

      final appState = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
      );
      await appState.initialize();

      // 1) Starts strictly in Guest Mode with NO forced login banner
      expect(appState.isSignedIn, isFalse);
      expect(appState.shouldShowCloudBackupBanner, isFalse);

      // 2) Solve 2 levels as guest -> gentle banner becomes eligible
      final yesilcam = appState.packs.firstWhere((p) => p.id == 'yesilcam');
      for (var i = 0; i < 2; i++) {
        await appState.completePuzzle(
          storageKey: yesilcam.levels[i].id,
          finalState: PuzzleSaveState(
            puzzleId: yesilcam.levels[i].id,
            elapsedSeconds: 60,
            completed: true,
          ),
          isDaily: false,
        );
      }
      expect(appState.totalSolvedPuzzles, 2);
      expect(appState.shouldShowCloudBackupBanner, isTrue);

      // 3) Connect Google -> merges guest levels + cloud progress cleanly
      final signInRes = await appState.signInWithGoogleAndSync();
      expect(signInRes.success, isTrue);
      expect(appState.isSignedIn, isTrue);
      expect(appState.signedInUser!.email, 'fatih@example.com');
      expect(appState.shouldShowCloudBackupBanner, isFalse);
      expect(appState.coins, 300);
      expect(appState.score, 750);
      expect(appState.bestSprintScore, 510);
      expect(appState.totalSolvedPuzzles, 3);
      expect(appState.lastCloudSync, isNotNull);
      expect(fakeCloud.store['uid_test_1']!.puzzleStates.length, 3);

      // 4) Manual sync works cleanly
      final syncRes = await appState.syncCloudNow();
      expect(syncRes.success, isTrue);

      // 5) Cancelled deletion preserves cloud backup
      fakeAuth.shouldFailDelete = true;
      final cancelDel = await appState.deleteAccountAndCloudData();
      expect(cancelDel.success, isFalse);
      expect(appState.isSignedIn, isTrue);
      expect(fakeCloud.store.containsKey('uid_test_1'), isTrue);

      // 6) Sign out keeps local guest progress intact
      final signOutRes = await appState.signOutGoogle();
      expect(signOutRes.success, isTrue);
      expect(appState.isSignedIn, isFalse);
      expect(appState.totalSolvedPuzzles, 3);

      // 7) Sign back in & confirm full account deletion wipes cloud + local
      fakeAuth.shouldFailDelete = false;
      await appState.signInWithGoogleAndSync();
      final delRes = await appState.deleteAccountAndCloudData();
      expect(delRes.success, isTrue);
      expect(appState.isSignedIn, isFalse);
      expect(appState.totalSolvedPuzzles, 0);
      expect(fakeCloud.store.containsKey('uid_test_1'), isFalse);

      appState.dispose();
    });

    test(
        'Sync Basket queues offline progress & spending, reconciles multi-device cloud, and auto-flushes when internet returns',
        () async {
      final fakeAuth = _FakeAuthService();
      final fakeCloud = _FakeCloudSyncService(
        initial: {
          'uid_test_1': const PlayerProfile(
            coins: 400,
            score: 500,
            puzzleStates: {
              'yesilcam_01': PuzzleSaveState(
                puzzleId: 'yesilcam_01',
                completed: true,
                stars: 3,
                bestTimeSeconds: 50,
              ),
            },
          ),
        },
      );
      final connectivity = StaticConnectivityService(initialOnline: true);

      final appState = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
        connectivityService: connectivity,
      );
      await appState.initialize();

      // 1) Sign in online -> baseline synced cleanly, basket empty
      final signIn = await appState.signInWithGoogleAndSync();
      expect(signIn.success, isTrue);
      expect(appState.coins, 400);
      expect(appState.score, 500);
      expect(appState.hasPendingSync, isFalse);
      expect(appState.syncStatus, SyncStatus.synced);

      // 2) Drop internet -> play offline (solve level + buy theme)
      connectivity.setOnline(false);
      fakeCloud.failNetwork = true;
      expect(appState.isOnline, isFalse);

      final yesilcam = appState.packs.firstWhere((p) => p.id == 'yesilcam');
      final lvl2 = yesilcam.levels[1];
      await appState.completePuzzle(
        storageKey: lvl2.id,
        finalState: PuzzleSaveState(
          puzzleId: lvl2.id,
          elapsedSeconds: 55,
          completed: true,
        ),
        isDaily: false,
      ); // +25 coins, +120 score
      final yesilcamBg = BackgroundCatalog.byId('yesilcam_sinema');
      final buyBg = await appState.unlockBackgroundWithCoins(yesilcamBg); // -100 coins
      expect(buyBg.success, isTrue);

      // Wait past debounce & let offline flush attempt settle cleanly
      await Future<void>.delayed(const Duration(milliseconds: 120));
      while (appState.isSyncing) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(appState.hasPendingSync, isTrue);
      expect(appState.pendingSyncCount, greaterThanOrEqualTo(2));
      expect(appState.syncBasket.coinDelta, -86); // +14 - 100
      expect(appState.syncBasket.scoreDelta, 45);
      expect(appState.syncStatus, SyncStatus.offlinePending);
      expect(connectivity.isWatching, isTrue);

      // 3) Meanwhile another device synced +60 coins, +100 score & yesilcam_05 to cloud
      fakeCloud.store['uid_test_1'] = const PlayerProfile(
        coins: 460,
        score: 600,
        puzzleStates: {
          'yesilcam_01': PuzzleSaveState(
            puzzleId: 'yesilcam_01',
            completed: true,
            stars: 3,
            bestTimeSeconds: 50,
          ),
          'yesilcam_05': PuzzleSaveState(
            puzzleId: 'yesilcam_05',
            completed: true,
            stars: 3,
            bestTimeSeconds: 45,
          ),
        },
      );

      // 4) Internet returns -> Sync Basket auto-flushes without user tapping anything!
      fakeCloud.failNetwork = false;
      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      while (appState.isSyncing) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      expect(appState.hasPendingSync, isFalse);
      expect(appState.syncStatus, SyncStatus.synced);
      expect(connectivity.isWatching, isFalse);
      // Both devices' earnings AND offline purchase reconciled:
      // coins: 460 (cloud) + (-75 offline net) = 385
      // score: 600 (cloud) + (+120 offline net) = 720
      expect(appState.coins, 374);
      expect(appState.score, 645);
      expect(appState.isBackgroundUnlocked(yesilcamBg), isTrue);
      expect(appState.totalSolvedPuzzles, 3); // yesilcam_01, lvl2, yesilcam_05
      expect(fakeCloud.store['uid_test_1']!.coins, 374);
      expect(fakeCloud.store['uid_test_1']!.score, 645);
      expect(fakeCloud.store['uid_test_1']!.puzzleStates.length, 3);

      appState.dispose();
    });

    test(
        'preserves offline progress across app restart and merges cleanly on later Google re-login',
        () async {
      final fakeAuth = _FakeAuthService();
      final fakeCloud = _FakeCloudSyncService(
        initial: {
          'uid_test_1': const PlayerProfile(
            coins: 250,
            score: 400,
            puzzleStates: {
              'yesilcam_01': PuzzleSaveState(
                puzzleId: 'yesilcam_01',
                completed: true,
                stars: 3,
                bestTimeSeconds: 44,
              ),
            },
          ),
        },
      );
      final conn1 = StaticConnectivityService(initialOnline: false);

      // 1) User plays completely offline as Guest, solves 2 levels & learns English words
      final session1 = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
        connectivityService: conn1,
      );
      await session1.initialize();
      final yesilcam = session1.packs.firstWhere((p) => p.id == 'yesilcam');
      await session1.completePuzzle(
        storageKey: yesilcam.levels[1].id,
        finalState: PuzzleSaveState(
          puzzleId: yesilcam.levels[1].id,
          elapsedSeconds: 50,
          completed: true,
        ),
        isDaily: false,
      );
      await session1.completePuzzle(
        storageKey: yesilcam.levels[2].id,
        finalState: PuzzleSaveState(
          puzzleId: yesilcam.levels[2].id,
          elapsedSeconds: 52,
          completed: true,
        ),
        isDaily: false,
      );
      // Attempting Google sign-in while offline returns graceful Turkish guidance & keeps local data
      final offlineSignIn = await session1.signInWithGoogleAndSync();
      expect(offlineSignIn.success, isFalse);
      expect(offlineSignIn.message, contains('internet gerekli'));
      expect(session1.hasPendingSync, isTrue);
      session1.dispose();

      // 2) Simulate app close & reopen later when internet is back!
      final conn2 = StaticConnectivityService(initialOnline: true);
      final session2 = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
        connectivityService: conn2,
      );
      await session2.initialize();
      // Basket survived app restart!
      expect(session2.hasPendingSync, isTrue);
      expect(session2.totalSolvedPuzzles, 2);

      // 3) User connects Google -> offline levels + cloud levels merge with ZERO loss!
      final loginRes = await session2.signInWithGoogleAndSync();
      expect(loginRes.success, isTrue);
      expect(session2.hasPendingSync, isFalse);
      expect(session2.totalSolvedPuzzles, 3);
      expect(session2.coins, 250);
      expect(session2.score, 400);
      expect(fakeCloud.store['uid_test_1']!.puzzleStates.length, 3);

      session2.dispose();
    });

    testWidgets(
        'keeps Sync Basket silent in UI and locks Daily Puzzle & Archive when offline',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeAuth = _FakeAuthService();
      final fakeCloud = _FakeCloudSyncService();
      final connectivity = StaticConnectivityService(initialOnline: true);

      final appState = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
        connectivityService: connectivity,
      );
      await tester.runAsync(() => appState.initialize());
      await tester.runAsync(() => appState.signInWithGoogleAndSync());

      // Go offline and complete a level so Sync Basket queues silently under the hood
      connectivity.setOnline(false);
      fakeCloud.failNetwork = true;
      final lvl1 = appState.packs.first.levels.first;
      await tester.runAsync(
        () => appState.completePuzzle(
          storageKey: lvl1.id,
          finalState: PuzzleSaveState(
            puzzleId: lvl1.id,
            elapsedSeconds: 42,
            completed: true,
          ),
          isDaily: false,
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );

      // Engine silently tracks pending changes, while Daily Puzzle is strictly locked offline
      expect(appState.hasPendingSync, isTrue);
      expect(appState.canAccessDailyOnline, isFalse);
      expect(appState.todayDailyPuzzle, isNull);
      expect(appState.dailyArchiveEntries, isEmpty);

      await tester.pumpWidget(KonseptBulmacaApp(appState: appState));
      await tester.pumpAndSettle();

      // Home screen hides noisy Sync Basket strip and locks Daily Puzzle card when offline
      expect(find.textContaining('Sepette'), findsNothing);
      expect(find.textContaining('internet bağlantısı gerekli'), findsOneWidget);
      expect(find.text('Arşiv'), findsNothing);

      // Profile screen hides noisy Sync Basket callout & manual 'Sepeti Eşitle' button
      await tester.tap(find.byTooltip('Profil ve Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('SENKRONİZASYON SEPETİ'), findsNothing);
      expect(find.text('Sepeti Eşitle'), findsNothing);
      expect(find.text('Çıkış Yap'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });

    testWidgets(
        'supports Classic Newspaper Mode, Timer hide toggle, and 29-letter Turkish F-Keyboard',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = _createSilentAppState();
      await tester.runAsync(() => appState.initialize());

      // 1) Classic Newspaper Mode disables automatic wrong-word highlight/banner
      await tester.runAsync(() => appState.toggleInstantWrongAlert(false));
      expect(appState.instantWrongAlertEnabled, isFalse);

      final puzzle = appState.packs.first.levels.first;
      final controller = GameController(
        puzzle: puzzle,
        storageKey: 'test_classic_${puzzle.id}',
        language: 'tr',
        isDaily: false,
        appState: appState,
        persistSession: false,
      );
      final entry = puzzle.acrossEntries.first;
      controller.selectEntry(entry);
      for (final c in entry.cells) {
        if (!controller.isCellProtected(c.row, c.col)) {
          controller.selectCell(c.row, c.col);
          await tester.runAsync(() => controller.inputLetter('Z'));
        }
      }
      expect(controller.activeErrorBanner, isNull);
      expect(
        controller.isCellInWrongEntry(entry.cells.first.row, entry.cells.first.col),
        isFalse,
      );
      // Explicit Kontrol still pinpoints wrong cells!
      final checkRes = await tester.runAsync(() => controller.checkMistakes());
      expect(checkRes?.status, HintStatus.ok);
      expect(
        entry.cells.any((c) => controller.isWrong(c.row, c.col)),
        isTrue,
      );
      controller.dispose();

      // 2) Switch to Turkish F-Keyboard + Hide Timer and verify live in GameScreen
      await tester.runAsync(() => appState.toggleTurkishFKeyboard(true));
      await tester.runAsync(() => appState.toggleShowTimer(false));

      await tester.pumpWidget(KonseptBulmacaApp(appState: appState));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Konsept Bulmaca'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeşilçam Klasikleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İlk Perde'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Timer pill is hidden
      expect(find.text('00:00'), findsNothing);
      // Authentic Turkish F-Keyboard has F at top-left (left of G)
      final kb = find.byType(GameKeyboard);
      expect(kb, findsOneWidget);
      final fRect = tester.getRect(find.descendant(of: kb, matching: find.text('F')));
      final gRect = tester.getRect(find.descendant(of: kb, matching: find.text('G')));
      expect(fRect.left, lessThan(gRect.left));
      expect(fRect.top, equals(gRect.top));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });

    test(
        'enforces online-only Live Daily Puzzle & Archive, plus automatic Streak Freeze protection',
        () async {
      final todayKey = TurkishText.dateKey(DateTime.now());
      final yesterdayKey = TurkishText.dateKey(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      final twoDaysAgoKey = TurkishText.dateKey(
        DateTime.now().subtract(const Duration(days: 2)),
      );

      final fakeAuth = _FakeAuthService();
      final fakeCloud = _FakeCloudSyncService(
        liveDailies: {
          todayKey: {
            'id': 'live_daily_custom',
            'level': 1,
            'title': 'Canlı Özel Günlük',
            'difficulty': 'Orta',
            'rows': 3,
            'cols': 3,
            'revealed': <List<int>>[],
            'entries': [
              {
                'number': 1,
                'direction': 'across',
                'row': 0,
                'col': 0,
                'answer': 'KAR',
                'clue': 'Canlı günlük test kelimesi',
              },
            ],
          },
          yesterdayKey: {
            'id': 'live_daily_yesterday',
            'level': 2,
            'title': 'Dünkü Bulmaca',
            'difficulty': 'Kolay',
            'rows': 3,
            'cols': 3,
            'revealed': <List<int>>[],
            'entries': [
              {
                'number': 1,
                'direction': 'across',
                'row': 0,
                'col': 0,
                'answer': 'GÖL',
                'clue': 'Damlaya damlaya ... olur',
              },
            ],
          },
        },
      );
      final connectivity = StaticConnectivityService(initialOnline: true);

      // 1) Online launch fetches today's live Firestore daily AND live archive
      final s1 = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
        connectivityService: connectivity,
      );
      await s1.initialize();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(s1.isLiveDailyActive, isTrue);
      expect(s1.todayDailyPuzzle!.title, 'Canlı Özel Günlük');
      expect(s1.dailySourceLabelTr, 'Canlı Bulut');
      expect(
        s1.dailyArchiveEntries.any((e) => e.dateKey == yesterdayKey && e.isFromCloud),
        isTrue,
      );

      await s1.toggleLiveDaily(false);
      expect(s1.todayDailyPuzzle!.id, isNot('live_daily_custom'));
      expect(s1.dailyArchiveEntries.every((day) => !day.isFromCloud), isTrue);
      expect(s1.dailyArchiveEntries.first.puzzle.id, s1.todayDailyPuzzle!.id);
      await s1.toggleLiveDaily(true);
      expect(s1.todayDailyPuzzle!.id, 'live_daily_custom');

      // Yarım kalan canlı oyun, yedek tahtayla değiştirilemez.
      await s1.savePuzzleProgress(
        s1.todayDailyStorageKey,
        const PuzzleSaveState(
          puzzleId: 'live_daily_custom',
          letters: {'0,0': 'K'},
        ),
      );
      await s1.toggleLiveDaily(false);
      expect(s1.todayDailyPuzzle, isNull);
      expect(s1.dailyArchiveEntries.any((e) => e.dateKey == todayKey), isFalse);
      await s1.toggleLiveDaily(true);
      expect(s1.todayDailyPuzzle!.id, 'live_daily_custom');
      expect(s1.stateFor(s1.todayDailyStorageKey)!.letters['0,0'], 'K');

      // 2) Buy Seri Kalkanı (Streak Freeze) from shop (max cap enforced!)
      final freezeBundle = ShopCatalog.all.firstWhere(
        (b) => b.type == ShopBundleType.streakFreeze,
      );
      final buyRes = await s1.buyShopBundle(freezeBundle, useScore: false);
      expect(buyRes.success, isTrue);
      expect(s1.streakFreezeCount, 1);

      // 3) Offline mode strictly blocks Daily Puzzle & Daily Archive
      await s1.toggleOfflineOnlyMode(true);
      expect(s1.canAccessDailyOnline, isFalse);
      expect(s1.todayDailyPuzzle, isNull);
      expect(s1.dailyArchiveEntries, isEmpty);
      expect(s1.dailySourceLabelTr, 'İnternet Gerekli');
      await s1.updateDisplayName('Fatih');
      expect(s1.playerDisplayName, 'Fatih');
      s1.dispose();

      // 4) Automatic Streak Freeze saves a 5-day streak when player missed exactly 1 day!
      final storage = StorageService();
      await storage.saveProfile(
        PlayerProfile(
          displayName: 'Fatih',
          dailyStreak: 5,
          streakFreezeCount: 2,
          lastDailyDate: twoDaysAgoKey,
          completedDailyDates: {twoDaysAgoKey},
        ),
      );
      final s2 = _createSilentAppState(
        authService: fakeAuth,
        cloudSyncService: fakeCloud,
        connectivityService: StaticConnectivityService(initialOnline: true),
      );
      await s2.initialize();
      expect(s2.streakFreezeCount, 1);
      expect(s2.dailyStreak, 5);
      expect(s2.lastStreakFreezeNotice, contains('Seri Kalkanı'));
      expect(s2.profile.lastDailyDate, yesterdayKey);
      s2.dispose();
    });

    testWidgets(
        'supports Undo, ClueBanner swipe, ShareCardFormatter, and DailyArchiveScreen',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = _createSilentAppState(
        connectivityService: StaticConnectivityService(initialOnline: true),
      );
      await tester.runAsync(() => appState.initialize());

      // 1) Undo reverts typed letters without breaking locked/solved cells
      final puzzle = appState.packs
          .firstWhere((pack) => pack.id == 'genel_kultur').levels.first;
      final controller = GameController(
        puzzle: puzzle,
        storageKey: 'test_undo_${puzzle.id}',
        language: 'tr',
        isDaily: false,
        appState: appState,
        persistSession: false,
      );
      final entry = puzzle.acrossEntries.first;
      controller.selectEntry(entry);
      final firstEditable = entry.cells.firstWhere(
        (c) => !controller.isCellProtected(c.row, c.col),
      );
      controller.selectCell(firstEditable.row, firstEditable.col);
      expect(controller.canUndo, isFalse);
      await tester.runAsync(() => controller.inputLetter('Z'));
      expect(controller.canUndo, isTrue);
      expect(controller.letterAt(firstEditable.row, firstEditable.col), 'Z');
      controller.undo();
      expect(controller.letterAt(firstEditable.row, firstEditable.col), isNull);
      expect(controller.canUndo, isFalse);

      // 2) Spoiler-free Newspaper Share Card formatter
      final shareCard = ShareCardFormatter.formatPuzzleResult(
        headerLabel: 'Günün Bulmacası',
        puzzle: puzzle,
        hintOrLockedCells: controller.lockedCellsSnapshot,
        elapsedSeconds: 74,
        stars: 3,
        maxCombo: 4,
        hintsUsed: 0,
        dailyStreak: 7,
      );
      expect(shareCard, contains('Kareli • Günün Bulmacası'));
      expect(shareCard, contains('01:14'));
      expect(shareCard, contains('★★★'));
      expect(shareCard, contains('4× Kombo'));
      expect(shareCard, contains('#Kareli'));
      // Never leaks puzzle answers in share text
      expect(shareCard, isNot(contains(entry.answer)));

      final sprintShare = ShareCardFormatter.formatSprintResult(
        score: 420,
        puzzlesSolved: 3,
        wordsSolved: 14,
        maxCombo: 4,
        isNewRecord: true,
      );
      expect(sprintShare, contains('yeni rekor'));
      expect(sprintShare, contains('420 Puan'));
      controller.dispose();

      // 3) ClueBanner swipe left triggers onNext, swipe right triggers onPrevious
      var nextHits = 0;
      var prevHits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClueBanner(
              entry: entry,
              primaryColor: const Color(0xFFA85513),
              onPrevious: () => prevHits++,
              onNext: () => nextHits++,
              onOpenAllClues: () {},
            ),
          ),
        ),
      );
      await tester.fling(find.byType(ClueBanner), const Offset(-200, 0), 800);
      await tester.pump();
      await tester.fling(find.byType(ClueBanner), const Offset(200, 0), 800);
      await tester.pump();
      expect(nextHits, 1);
      expect(prevHits, 1);

      // 4) DailyArchiveScreen opens cleanly when online
      await tester.pumpWidget(
        MaterialApp(home: DailyArchiveScreen(appState: appState)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Günlük Arşiv'), findsOneWidget);
      expect(find.textContaining('(bugün)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });

    testWidgets(
        'enforces max 3 open puzzles per category, supports Altın level unlock, and shows crossing clue peek',
        (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = _createSilentAppState();
      await tester.runAsync(() => appState.initialize());
      final yesilcam = appState.packs.first; // 80 starting coins

      // Z-3: ilk iki bölüm baştan açık (2/3)
      expect(appState.openUnsolvedCountForPack(yesilcam), 2);
      expect(appState.isLevelUnlocked(yesilcam, 1), isTrue);
      expect(appState.isLevelUnlocked(yesilcam, 2), isFalse);
      expect(appState.canUnlockMoreLevelsInPack(yesilcam), isTrue);

      // Buy Level 4 (Başlangıç = 25 Altın) -> 3/3 open (MAX reached!)
      final u1 = await tester.runAsync(
        () => appState.unlockLevelWithCurrency(yesilcam, 3),
      );
      expect(u1?.success, isTrue);
      expect(appState.openUnsolvedCountForPack(yesilcam), 3);
      expect(appState.canUnlockMoreLevelsInPack(yesilcam), isFalse);
      expect(appState.coins, 55);

      // Buying a 4th open level is strictly blocked!
      final blocked = await tester.runAsync(
        () => appState.unlockLevelWithCurrency(yesilcam, 5),
      );
      expect(blocked?.success, isFalse);
      expect(blocked?.message, contains('en fazla 3 açık bulmaca'));

      // 1. bölüm bitince 3. bölüm açılır; 2. de bitince bir yer boşalır (L3 & L4)
      for (var i = 0; i < 2; i++) {
        await tester.runAsync(
          () => appState.completePuzzle(
            storageKey: yesilcam.levels[i].id,
            finalState: PuzzleSaveState(
              puzzleId: yesilcam.levels[i].id,
              elapsedSeconds: 40,
              completed: true,
            ),
            isDaily: false,
          ),
        );
        expect(appState.isLevelUnlocked(yesilcam, 2), isTrue);
      }
      expect(appState.openUnsolvedCountForPack(yesilcam), 2);
      expect(appState.canUnlockMoreLevelsInPack(yesilcam), isTrue);

      // Render PackLevelsScreen -> shows 'Altın ile Aç' without overflow
      await tester.pumpWidget(
        MaterialApp(
          home: PackLevelsScreen(pack: yesilcam, appState: appState),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Altın ile Aç'), findsWidgets);

      // Crossing clue peek inside ClueBanner switches direction on tap
      final puzzle = yesilcam.levels.first;
      final across = puzzle.acrossEntries.first;
      final down = puzzle.downEntries.first;
      var crossingTapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClueBanner(
              entry: across,
              crossingEntry: down,
              letterPattern: 'S · K · K',
              solvedCount: 1,
              totalCount: puzzle.entries.length,
              primaryColor: const Color(0xFFA85513),
              onPrevious: () {},
              onNext: () {},
              onOpenAllClues: () {},
              onSelectCrossing: () => crossingTapped++,
            ),
          ),
        ),
      );
      // Harf deseni ızgarada göründüğü için kartta tekrarlanmaz; yalnızca uzunluk
      expect(find.textContaining('S · K · K'), findsNothing);
      expect(find.text('${across.length} harf'), findsOneWidget);
      expect(find.textContaining(down.clue), findsOneWidget);
      await tester.tap(find.textContaining(down.clue));
      await tester.pump();
      expect(crossingTapped, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      appState.dispose();
    });

    testWidgets(
      'CrosswordGrid and ClueBanner keep constant height across every keypress, crossing toggle, combo, and XL text scale',
      (tester) async {
        tester.view.physicalSize = const Size(390, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(_launchScreensSeen);
        final appState = _createSilentAppState();
        await tester.runAsync(() => appState.initialize());

        final yesilcam = appState.packs.firstWhere((p) => p.id == 'yesilcam');
        // 8x8 bulmaca: kısa ekranda dikey yükseklik kare boyutunu doğrudan sınırlar.
        final puzzle = yesilcam.levels.last;
        expect(puzzle.rows, greaterThanOrEqualTo(7));

        await tester.pumpWidget(
          MaterialApp(
            home: GameScreen(
              puzzle: puzzle,
              storageKey: puzzle.id,
              packTitle: yesilcam.name,
              language: yesilcam.language,
              primaryColor: yesilcam.primaryColor,
              secondaryColor: yesilcam.secondaryColor,
              surfaceColor: yesilcam.surfaceColor,
              isDaily: false,
              appState: appState,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final initialGridRect = tester.getRect(find.byType(CrosswordGrid));
        final initialClueSize = tester.getSize(find.byType(ClueBanner));
        expect(initialGridRect.height, greaterThan(120));

        // Aktif kelimenin tüm harflerini sırayla yaz: kesişen / kesişmeyen
        // kareler arasında geçer, kelimeyi bitirir ve kombo şeridini açar.
        final firstEntry = puzzle.acrossEntries.first;
        for (final rune in firstEntry.answer.runes) {
          final ch = String.fromCharCode(rune);
          final keyFinder = find.descendant(
            of: find.byType(GameKeyboard),
            matching: find.text(ch),
          );
          await tester.tap(keyFinder.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 220));
          expect(
            tester.getRect(find.byType(CrosswordGrid)),
            initialGridRect,
            reason: 'Harf "$ch" sonrası bulmaca tahtası boyut değiştirmemeli',
          );
          expect(
            tester.getSize(find.byType(ClueBanner)),
            initialClueSize,
            reason: 'Harf "$ch" sonrası soru kartı yüksekliği değişmemeli',
          );
        }

        // Sonraki / önceki sorularda da (1–3 satırlık farklı sorular) sabit kalmalı
        for (var i = 0; i < 4; i++) {
          await tester.tap(find.byTooltip('Sonraki Soru'));
          await tester.pump(const Duration(milliseconds: 220));
          expect(tester.getRect(find.byType(CrosswordGrid)), initialGridRect);
          expect(tester.getSize(find.byType(ClueBanner)), initialClueSize);
        }

        // Büyük yazı (1.3x) ayarında kesişen/kesişmeyen/boş durumlarda sabit yükseklik
        final across = puzzle.acrossEntries.first;
        final down = puzzle.downEntries.first;
        Future<Size> measureBanner(PuzzleEntry? e, PuzzleEntry? c) async {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 720),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                home: Scaffold(
                  body: ClueBanner(
                    entry: e,
                    crossingEntry: c,
                    primaryColor: const Color(0xFFA85513),
                    onPrevious: () {},
                    onNext: () {},
                    onOpenAllClues: () {},
                    onSelectCrossing: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          return tester.getSize(find.byType(ClueBanner));
        }

        final withCrossing = await measureBanner(across, down);
        final withoutCrossing = await measureBanner(across, null);
        final emptySelection = await measureBanner(null, null);
        expect(withoutCrossing.height, withCrossing.height);
        expect(emptySelection.height, withCrossing.height);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        appState.dispose();
      },
    );

    testWidgets('Sprint ends when the pass penalty uses the last five seconds',
        (tester) async {
      final app = _createSilentAppState();
      await tester.runAsync(() => app.initialize());
      await tester.pumpWidget(MaterialApp(home: MiniSprintScreen(appState: app)));
      await tester.pump(const Duration(seconds: 85));
      expect(find.text('00:05'), findsOneWidget);
      await tester.tap(find.text('Pas (-5 sn)'));
      await tester.pumpAndSettle();
      expect(find.text('Süre doldu'), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    });

    test('B2 words retain their level in new and legacy notebook records', () {
      const clue = 'İplik, mesaj dizisi (B2)';
      final parsed = LearnedWord.parseClue(clue);
      expect(parsed.cefr, 'B2');
      expect(parsed.meaning, 'İplik, mesaj dizisi');
      final recovered = LearnedWord.fromJson({
        'word': 'THREAD',
        'meaning': clue,
        'cefrLevel': 'A2',
        'timesSolved': 3,
        'isFavorite': true,
      });
      expect(recovered.cefrLevel, parsed.cefr);
      expect(recovered.meaning, parsed.meaning);
      expect(recovered.isFavorite, isTrue);
      expect(recovered.timesSolved, 3);
      expect(LearnedWord.parseClue('Sabah (A2-B1)').cefr, 'B1');
    });

    testWidgets('notebook respects Turkish search and empty review filters',
        (tester) async {
      final app = _createSilentAppState();
      await tester.runAsync(() async {
        await app.initialize();
        await app.recordLearnedEnglishWords(const [
          PuzzleEntry(
            number: 1,
            direction: WordDirection.across,
            row: 0,
            col: 0,
            answer: 'LIGHT',
            clue: 'Işık (A2)',
          ),
          PuzzleEntry(
            number: 2,
            direction: WordDirection.across,
            row: 1,
            col: 0,
            answer: 'THREAD',
            clue: 'İplik, mesaj dizisi (B2)',
          ),
        ]);
      });
      await tester.pumpWidget(MaterialApp(home: WordNotebookScreen(appState: app)));
      for (final query in ['ışık', 'LİGHT']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(find.text('LIGHT'), findsOneWidget);
      }
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      await tester.tap(find.text('B2').first);
      await tester.pumpAndSettle();
      expect(find.text('LIGHT'), findsNothing);
      expect(find.text('THREAD'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'yok');
      await tester.pumpAndSettle();
      final review = find.widgetWithText(FilledButton, 'Tekrar Et');
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    });

    testWidgets('ready splash can be skipped without waiting for its timer',
        (tester) async {
      final app = _createSilentAppState();
      await tester.runAsync(() => app.initialize());
      await tester.pumpWidget(KonseptBulmacaApp(
        appState: app,
        minimumSplashDuration: KonseptBulmacaApp.defaultSplashDuration,
      ));
      await tester.ensureVisible(find.text('Oyuna geç'));
      await tester.tap(find.text('Oyuna geç'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(KareliSplashView), findsNothing);
      expect(find.text('Konsept Bulmaca'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    });

    testWidgets(
      'Kareli landing splash holds for 7.5s with rotating highlights then transitions to Home',
      (tester) async {
        expect(
          KonseptBulmacaApp.defaultSplashDuration,
          const Duration(milliseconds: 7500),
        );

        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues(_launchScreensSeen);
        final appState = _createSilentAppState();
        await tester.runAsync(() => appState.initialize());

        await tester.pumpWidget(
          KonseptBulmacaApp(
            appState: appState,
            minimumSplashDuration: KonseptBulmacaApp.defaultSplashDuration,
          ),
        );
        await tester.pump();

        // Başlangıçta landing ekranı ve ilk kart görünür
        expect(find.byType(KareliSplashView), findsOneWidget);
        expect(find.text('5 Paket · 149 Bulmaca'), findsOneWidget);

        // 3.5 sn: hâlâ landing ekranında, ikinci kart aktif
        await tester.pump(const Duration(milliseconds: 3500));
        expect(find.byType(KareliSplashView), findsOneWidget);
        expect(find.text('Günün Bulmacası & Pazar Eki'), findsOneWidget);

        // 7.0 sn: hâlâ landing ekranında, üçüncü kart aktif
        await tester.pump(const Duration(milliseconds: 3500));
        expect(find.byType(KareliSplashView), findsOneWidget);
        expect(find.text('Kombo Altınları & Kelime Defteri'), findsOneWidget);

        // 7.5 sn sonrası yumuşak geçişle ana ekrana geçer
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        expect(find.byType(KareliSplashView), findsNothing);
        expect(find.text('Konsept Bulmaca'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        appState.dispose();
      },
    );

    testWidgets(
      'GameRulesSheet opens from Profile and CompletionDialog explains star rule under 3 stars',
      (tester) async {
        SharedPreferences.setMockInitialValues(_launchScreensSeen);
        final appState = _createSilentAppState();
        await tester.runAsync(() => appState.initialize());

        // 1) Profil ekranından Oyun Kuralları & Yıldız Sistemi alt sayfası açılır
        await tester.pumpWidget(
          MaterialApp(home: ProfileScreen(appState: appState)),
        );
        await tester.pumpAndSettle();

        final rulesTile = find.text('Oyun Kuralları & Yıldız Sistemi');
        await tester.ensureVisible(rulesTile);
        await tester.pumpAndSettle();
        await tester.tap(rulesTile);
        await tester.pumpAndSettle();

        expect(find.text('Oyun Kuralları'), findsOneWidget);
        expect(find.text('Yıldızlar nasıl kazanılır?'), findsOneWidget);
        expect(find.textContaining('Harf açmak 1, kelime açmak 2 ipucu'), findsOneWidget);

        // 2) Bölüm sonu ekranı 1★ için yıldız kuralı notunu gösterir, 3★ için göstermez
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CompletionDialog(
                title: 'Yeşilçam · Seviye 1',
                wordCount: 5,
                reward: const CompletionReward(
                  stars: 1,
                  coinsEarned: 20,
                  comboCoinsEarned: 0,
                  scoreEarned: 40,
                  maxCombo: 1,
                  elapsedSeconds: 50,
                  isFirstCompletion: true,
                  newDailyStreak: null,
                ),
                primaryColor: const Color(0xFFA85513),
                hasNextLevel: true,
                onNextLevel: () {},
                onBackToMap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('3★: 0 ipucu'),
          findsOneWidget,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CompletionDialog(
                title: 'Yeşilçam · Seviye 1',
                wordCount: 5,
                reward: const CompletionReward(
                  stars: 3,
                  coinsEarned: 40,
                  comboCoinsEarned: 0,
                  scoreEarned: 120,
                  maxCombo: 3,
                  elapsedSeconds: 30,
                  isFirstCompletion: true,
                  newDailyStreak: null,
                ),
                primaryColor: const Color(0xFFA85513),
                hasNextLevel: true,
                onNextLevel: () {},
                onBackToMap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('3★: 0 ipucu'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        appState.dispose();
      },
    );
  });
}
