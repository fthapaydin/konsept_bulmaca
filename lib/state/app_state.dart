import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../core/brand/brand_config.dart';
import '../core/economy/hint_pricing.dart';
import '../core/models/notebook_models.dart';
import '../core/models/profile_merger.dart';
import '../core/models/sync_basket.dart';
import '../core/releases/release_notes.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/player_name.dart';
import '../models/background_models.dart';
import '../models/puzzle_models.dart';
import '../models/retention_models.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import '../services/connectivity_service.dart';
import '../services/feedback_service.dart';
import '../services/puzzle_repository.dart';
import '../services/leaderboard_service.dart';
import '../services/reminder_service.dart';
import '../services/reward_ad_service.dart';
import '../services/storage_service.dart';
import '../services/store_review_service.dart';
import '../utils/turkish_text.dart';

class CompletionReward {
  const CompletionReward({
    required this.stars,
    required this.coinsEarned,
    required this.comboCoinsEarned,
    required this.scoreEarned,
    required this.maxCombo,
    required this.elapsedSeconds,
    required this.isFirstCompletion,
    required this.newDailyStreak,
    this.newlyUnlockedBackgrounds = const [],
  });

  final int stars;
  final int coinsEarned;
  final int comboCoinsEarned;
  final int scoreEarned;
  final int maxCombo;
  final int elapsedSeconds;
  final bool isFirstCompletion;
  final int? newDailyStreak;
  final List<AppBackground> newlyUnlockedBackgrounds;

  int get totalCoinsWon => coinsEarned + comboCoinsEarned;
}

class ActionOutcome {
  const ActionOutcome({
    required this.success,
    required this.message,
    this.cancelled = false,
  });

  final bool success;
  final String message;

  /// Kullanıcı işlemi kendisi iptal etti (ör. Google hesap seçiciyi kapattı);
  /// arayüz hata mesajı göstermemeli.
  final bool cancelled;
}

class HintChargeResult {
  const HintChargeResult({
    required this.paid,
    required this.usedTicket,
    required this.usedScore,
    required this.amountPaid,
  });

  final bool paid;
  final bool usedTicket;
  final bool usedScore;
  final int amountPaid;
}

class AppState extends ChangeNotifier {
  AppState({
    PuzzleRepository? repository,
    StorageService? storage,
    FeedbackService? feedback,
    RewardAdService? rewardAdService,
    AuthService? authService,
    CloudSyncService? cloudSyncService,
    ConnectivityService? connectivityService,
    ReminderService? reminderService,
    LeaderboardService? leaderboardService,
    StoreReviewService? storeReviewService,
    DateTime Function()? clock,
    this.cloudPushDebounce = const Duration(seconds: 3),
    this.buildNumber = BrandConfig.buildNumber,
    this.releaseNotes = kReleaseNotes,
  })  : _clock = clock ?? DateTime.now,
        _repository = repository ?? PuzzleRepository(),
        _storage = storage ?? StorageService(),
        feedback = feedback ?? FeedbackService(),
        rewardAdService = rewardAdService ?? const PlaceholderRewardAdService(),
        _auth = authService ?? FirebaseGoogleAuthService(),
        _cloudSync = cloudSyncService ?? FirestoreCloudSyncService(),
        _connectivity = connectivityService ?? DnsConnectivityService(),
        _reminders = reminderService ?? LocalReminderService(),
        _leaderboard =
            leaderboardService ?? const FirestoreLeaderboardService(),
        _storeReview = storeReviewService ?? const PlayStoreReviewService();

  static const int letterHintCost = 10;
  static const int wordHintCost = 25;
  static const int checkMistakesCost = 10;
  static const int maxStreakFreezes = 3;
  static const int maxOpenLevelsPerPack = 3;
  static const int freeOpenLevels = 2;

  /// Puan istenmeden önce oyuncunun bitirmiş olması gereken bulmaca sayısı.
  static const int minPuzzlesBeforeReview = 3;

  final PuzzleRepository _repository;
  final StorageService _storage;
  final FeedbackService feedback;
  final RewardAdService rewardAdService;
  final AuthService _auth;
  final CloudSyncService _cloudSync;
  final ConnectivityService _connectivity;
  final ReminderService _reminders;
  final LeaderboardService _leaderboard;
  final StoreReviewService _storeReview;
  final DateTime Function() _clock;
  final Duration cloudPushDebounce;

  /// Yüklü sürüm ve notları (testler başka sürüm verebilir).
  final int buildNumber;
  final List<ReleaseNote> releaseNotes;

  bool _loading = true;
  String? _error;
  List<ConceptPack> _packs = const [];
  DailyBank? _dailyBank;
  DailyBank? _sundayBank;
  Map<String, CrosswordPuzzle> _calendar = const {};
  MegaBank? _megaBank;
  SprintBank? _sprintBank;
  Map<int, Map<String, CrosswordPuzzle>> _previousEditions = const {};
  CrosswordPuzzle? _liveDailyPuzzle;
  String? _liveDailyDateKey;

  /// Bellekteki canlı günlük yalnızca bugüne aitse kullanılır; gece yarısını
  /// geçen bir oturumda dünkü bulmaca "bugün" diye oynatılmaz.
  CrosswordPuzzle? get _currentLiveDaily =>
      _liveDailyDateKey == todayDateKey ? _liveDailyPuzzle : null;
  final Map<String, CrosswordPuzzle> _liveDailyArchive = {};
  String? _lastStreakFreezeNotice;
  PlayerProfile _profile = const PlayerProfile();
  SyncBasket _syncBasket = const SyncBasket();
  LaunchRecord _launchRecord =
      const LaunchRecord(introSeen: true, lastSeenBuild: 0);

  AuthUserInfo? _signedInUser;
  bool _authBusy = false;
  bool _syncing = false;
  bool _isOnline = true;
  bool _lastSyncFailed = false;
  bool _disposed = false;
  DateTime? _lastCloudSync;
  bool _backupBannerDismissed = false;
  Timer? _cloudPushTimer;
  StreamSubscription<bool>? _connectivitySub;
  int _localMutationSeq = 0;

  void _notifySafe() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ── Tek Seferlik Ekranlar ─────────────────────────────────────────────
  /// Yeni kurulumda bir kez gösterilen tanıtım turu.
  bool get shouldShowIntro => !_loading && !_launchRecord.introSeen;

  /// Güncellemeden sonra bir kez gösterilecek notlar (yoksa boş).
  List<ReleaseNote> get pendingReleaseNotes =>
      _loading || !_launchRecord.introSeen
          ? const []
          : unseenReleaseNotes(
              lastSeenBuild: _launchRecord.lastSeenBuild,
              currentBuild: buildNumber,
              notes: releaseNotes,
            );

  /// Tur veya Yenilikler kapandı. Tur bitince yüklü sürümün notları da
  /// görülmüş sayılır; yeni oyuncuya "neler değişti" anlatılmaz.
  Future<void> markLaunchScreensSeen() async {
    _launchRecord = LaunchRecord(introSeen: true, lastSeenBuild: buildNumber);
    _notifySafe();
    await _storage.saveLaunchRecord(_launchRecord);
  }

  // ── Play Puan Penceresi ───────────────────────────────────────────────
  bool _reviewReady = false;

  /// Sonuç penceresi açılırken çağrılır; oyuncu "devam" dediğinde puan
  /// penceresi beklemeden gelsin diye Play önceden yoklanır.
  Future<void> prepareStoreReview(CompletionReward reward) async {
    _reviewReady = false;
    if (reward.stars < 3 || totalSolvedPuzzles < minPuzzlesBeforeReview) {
      return;
    }
    try {
      if (await _storage.loadReviewAsked()) return;
      _reviewReady = await _storeReview.isAvailable();
    } catch (_) {
      // Play Store yoksa veya yanıt vermezse sonraki üç yıldızda denenir.
    }
  }

  /// Sonuç penceresi kapanınca çağrılır. Hazır değilse hiçbir şey yapmaz ve
  /// oyuncunun tek hakkı harcanmaz.
  Future<void> requestStoreReviewIfReady() async {
    if (!_reviewReady) return;
    _reviewReady = false;
    try {
      await _storage.saveReviewAsked();
      await _storeReview.request();
    } catch (_) {
      // Puan penceresi açılamasa da oyun akışı etkilenmez.
    }
  }

  bool get isLoading => _loading;
  String? get error => _error;
  List<ConceptPack> get packs => _packs;
  DailyBank? get dailyBank => _dailyBank;
  MegaBank? get megaBank => _megaBank;
  SprintBank? get sprintBank => _sprintBank;
  PlayerProfile get profile => _profile;
  SyncBasket get syncBasket => _syncBasket;

  AuthUserInfo? get signedInUser => _signedInUser;
  bool get isSignedIn => _signedInUser != null;
  bool get isCloudAvailable => _auth.isCloudAvailable;
  bool get isAuthBusy => _authBusy;
  bool get isSyncing => _syncing;
  bool get isOnline => _isOnline && !offlineOnlyMode;
  bool get isDeviceOnline => _isOnline;
  bool get offlineOnlyMode => _profile.offlineOnlyMode;
  bool get autoCloudSyncEnabled => _profile.autoCloudSyncEnabled;
  bool get liveDailyEnabled => _profile.liveDailyEnabled;
  bool get canAccessDailyOnline => isOnline;
  bool get isLiveDailyActive =>
      canAccessDailyOnline &&
      (_dailyForDate(_calendarDay(0), allowLocal: true)?.isFromCloud ?? false);
  String get dailySourceLabelTr => !canAccessDailyOnline
      ? 'İnternet Gerekli'
      : (isLiveDailyActive ? 'Canlı Bulut' : 'Çevrimiçi');

  String get playerDisplayName {
    final custom = _profile.displayName?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    if (_signedInUser != null) return _signedInUser!.label;
    return 'Misafir Oyuncu';
  }

  String get playerInitials {
    final source = playerDisplayName.trim();
    if (source.isEmpty) return 'M';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return source[0].toUpperCase();
  }

  bool get hasPendingSync => _syncBasket.hasPendingChanges;
  int get pendingSyncCount => _syncBasket.pendingCount;
  DateTime? get lastCloudSync => _lastCloudSync ?? _syncBasket.lastSyncedAt;
  bool get shouldShowCloudBackupBanner =>
      !isSignedIn && !_backupBannerDismissed && totalSolvedPuzzles >= 2;

  SyncStatus get syncStatus {
    if (offlineOnlyMode) {
      return isSignedIn ? SyncStatus.offlinePending : SyncStatus.guestOffline;
    }
    if (!_auth.isCloudAvailable) {
      return isSignedIn ? SyncStatus.cloudNotConfigured : SyncStatus.guestLocal;
    }
    if (!isSignedIn) {
      return _isOnline ? SyncStatus.guestLocal : SyncStatus.guestOffline;
    }
    if (_syncing) return SyncStatus.syncing;
    if (!_isOnline || _lastSyncFailed) {
      return SyncStatus.offlinePending;
    }
    if (hasPendingSync) return SyncStatus.pendingOnline;
    return SyncStatus.synced;
  }

  String get syncStatusLabelTr {
    if (!isSignedIn) {
      return 'İlerlemeni korumak için hesabını bağla';
    }
    if (offlineOnlyMode || !_isOnline || _lastSyncFailed) {
      return 'İnternet yok, bağlanınca yedeklenecek';
    }
    if (_syncing) {
      return 'Bulutla eşitleniyor...';
    }
    return 'İlerlemen yedekleniyor';
  }

  int get coins => _profile.coins;
  int get score => _profile.score;
  int get bestCombo => _profile.bestCombo;
  int get bestSprintScore => _profile.bestSprintScore;
  int get bestSprintPuzzles => _profile.bestSprintPuzzles;
  int get letterHintTickets => _profile.letterHintTickets;
  int get wordHintTickets => _profile.wordHintTickets;
  int get checkHintTickets => _profile.checkHintTickets;
  /// Güncel (canlı) günlük seri: son çözülen günlük bugün veya dün değilse
  /// seri kopmuştur ve 0 gösterilir. (Kayıtlı değer bir sonraki günlük
  /// çözümde zaten 1'e sıfırlanır; burada yalnızca ekranda bayat seri
  /// gösterilmesini engelliyoruz.)
  int get dailyStreak {
    final last = _profile.lastDailyDate;
    if (last == null || _profile.dailyStreak <= 0) return 0;
    final yesterday = TurkishText.dateKey(_calendarDay(-1));
    if (last == todayDateKey || last == yesterday) return _profile.dailyStreak;
    return 0;
  }

  /// Ulaşılmış en yüksek kayıtlı seri (görev / tema kilidi ilerlemesi için).
  int get _achievedDailyStreak => _profile.dailyStreak;
  int get streakFreezeCount => _profile.streakFreezeCount;
  String? get lastStreakFreezeNotice => _lastStreakFreezeNotice;
  bool get soundEnabled => _profile.soundEnabled;
  bool get keySoundsEnabled => _profile.keySoundsEnabled;

  // ── Günlük Hatırlatma ─────────────────────────────────────────────────
  bool get reminderEnabled => _profile.reminderEnabled;
  int get reminderHour => _profile.reminderHour;
  int get reminderMinute => _profile.reminderMinute;

  String get reminderTimeLabel =>
      '${reminderHour.toString().padLeft(2, '0')}:${reminderMinute.toString().padLeft(2, '0')}';

  Future<void> _rescheduleReminders() async {
    if (_disposed) return;
    await _reminders.reschedule(
      enabled: _profile.reminderEnabled,
      hour: _profile.reminderHour,
      minute: _profile.reminderMinute,
      todayDailyDone: isTodayDailyCompleted,
    );
  }

  /// Hatırlatmayı açar/kapatır. Açarken bildirim izni istenir; izin
  /// verilmezse ayar kapalı kalır ve false döner.
  Future<bool> setReminderEnabled(bool enabled) async {
    if (enabled && !await _reminders.requestPermission()) {
      return false;
    }
    _profile = _profile.copyWith(reminderEnabled: enabled);
    _notifySafe();
    await _rescheduleReminders();
    await _persistProfile(
      dedupeKey: 'prefs_reminder',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Günlük hatırlatma açık' : 'Günlük hatırlatma kapalı',
    );
    return true;
  }

  Future<void> setReminderTime(int hour, int minute) async {
    _profile = _profile.copyWith(
      reminderHour: hour.clamp(0, 23),
      reminderMinute: minute.clamp(0, 59),
    );
    _notifySafe();
    await _rescheduleReminders();
    await _persistProfile(
      dedupeKey: 'prefs_reminder',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Hatırlatma saati $reminderTimeLabel',
    );
  }

  // ── Görünüm: Tema & Yazı Boyutu ──────────────────────────────────────────
  static const themeModes = ['light', 'dark', 'system'];
  static const textSizes = ['normal', 'large', 'xlarge'];

  Brightness _platformBrightness =
      PlatformDispatcher.instance.platformBrightness;

  String get themeModeSetting => _profile.themeMode;

  /// Ayara ve (Sistem seçiliyse) telefonun temasına göre koyu tema etkin mi?
  bool get isDarkTheme => switch (_profile.themeMode) {
        'dark' => true,
        'system' => _platformBrightness == Brightness.dark,
        _ => false,
      };

  String get textSizeSetting => _profile.textSize;

  /// Uygulama genelindeki yazı büyütme çarpanı (bulmaca ızgarası ve klavye hariç).
  double get textScaleFactor => switch (_profile.textSize) {
        'large' => 1.15,
        'xlarge' => 1.3,
        _ => 1.0,
      };

  void _applyTheme() {
    AppPalette.isDarkMode = isDarkTheme;
  }

  /// Telefonun açık/koyu teması değişince çağrılır (Sistem modunda etkili).
  void updatePlatformBrightness(Brightness brightness) {
    if (_platformBrightness == brightness) return;
    _platformBrightness = brightness;
    _applyTheme();
    _notifySafe();
  }

  Future<void> setThemeMode(String mode) async {
    if (!themeModes.contains(mode) || mode == _profile.themeMode) return;
    _profile = _profile.copyWith(themeMode: mode);
    _applyTheme();
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_appearance',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Görünüm ayarı',
    );
  }

  Future<void> setTextSize(String size) async {
    if (!textSizes.contains(size) || size == _profile.textSize) return;
    _profile = _profile.copyWith(textSize: size);
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_appearance',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Görünüm ayarı',
    );
  }
  double get soundVolume => _profile.soundVolume;
  bool get hapticsEnabled => _profile.hapticsEnabled;
  bool get instantWrongAlertEnabled => _profile.instantWrongAlertEnabled;
  bool get showTimerEnabled => _profile.showTimerEnabled;
  bool get useTurkishFKeyboard => _profile.useTurkishFKeyboard;

  List<LearnedWord> get learnedEnglishWords {
    final list = _profile.learnedEnglishWords.values.toList();
    list.sort((a, b) => b.firstLearnedIso.compareTo(a.firstLearnedIso));
    return list;
  }

  int get learnedEnglishCount => _profile.learnedEnglishWords.length;

  // Takvim gününü 24 saat çıkararak hesaplamak yaz saati geçişlerinde
  // bir günü atlayabilir veya iki kez gösterebilir.
  DateTime _calendarDay(int offset) {
    final now = _clock();
    return DateTime.utc(now.year, now.month, now.day + offset);
  }

  String get todayDateLabel => TurkishText.formatTurkishDate(_clock());
  String get todayDateKey => TurkishText.dateKey(_clock());
  String get todayDailyStorageKey => 'daily_$todayDateKey';
  String dailyStorageKeyFor(String dateKey) => 'daily_$dateKey';
  bool isDailyDateCompleted(String dateKey) =>
      _profile.completedDailyDates.contains(dateKey);

  /// Devam eden yerel tahta, ağ yanıtı geç geldiğinde değişmemeli.
  /// Canlı günlükler kapalıysa önbellekteki arşiv de kullanılmaz.
  DailyArchiveEntry? _dailyForDate(DateTime day, {required bool allowLocal}) {
    final key = TurkishText.dateKey(day);
    final saved = stateFor(dailyStorageKeyFor(key));
    final cloud = liveDailyEnabled
        ? (key == _liveDailyDateKey ? _liveDailyPuzzle : null) ??
            _liveDailyArchive[key]
        : null;
    final bank = _dailyBank;
    final rotating = bank != null && bank.puzzles.isNotEmpty
        ? bank.puzzleForDate(day)
        : null;
    // Takvim gelmeden önce dönen havuzdan başlanmış günlük kendi tahtasıyla
    // sürer; diğer günlerde tarihe ait bulmaca önceliklidir.
    final dated = _calendar[key];
    final local = saved != null && saved.puzzleId == rotating?.id
        ? rotating
        : dated ?? rotating;
    // Bir tarih için tek kayıt var. Diğer cihazda başlanan canlı bulmaca
    // indirilmeden farklı bir tahtanın bu kaydın üzerine yazılmasını önle.
    final useCloud =
        cloud != null && (saved == null || saved.puzzleId == cloud.id);
    final useLocal = saved == null
        ? allowLocal || dated != null
        : saved.puzzleId == local?.id;
    final board = useCloud ? cloud : (useLocal ? local : null);
    if (board == null) return null;
    return DailyArchiveEntry(
      dateKey: key,
      puzzle: boardForSave(board, dailyStorageKeyFor(key)),
      isFromCloud: useCloud,
    );
  }

  CrosswordPuzzle? get todayDailyPuzzle => canAccessDailyOnline
      ? _dailyForDate(_calendarDay(0), allowLocal: true)?.puzzle
      : null;

  List<DailyArchiveEntry> get dailyArchiveEntries {
    if (!canAccessDailyOnline) return const [];
    final entries = <DailyArchiveEntry>[];
    for (var i = 0; i < 31; i++) {
      final entry = _dailyForDate(_calendarDay(-i), allowLocal: i < 15);
      if (entry != null) entries.add(entry);
    }
    return entries;
  }

  bool get isTodayDailyCompleted =>
      _profile.completedDailyDates.contains(todayDateKey);

  // ── Liderlik Tablosu ─────────────────────────────────────────────────────
  bool get leaderboardOptIn => _profile.leaderboardOptIn;

  /// Sıralamaya katılmak için Google hesabı ve bulut gerekir.
  bool get canUseLeaderboard =>
      _signedInUser != null && _auth.isCloudAvailable && !offlineOnlyMode;

  /// Sıralamada görünen ad. Gerçek ad sızmasın diye Google adı kullanılmaz:
  /// oyuncu adı belirlenmemişse "Oyuncu XXXX" gösterilir.
  String get leaderboardName {
    return PlayerName.forPublic(
      _profile.displayName,
      uid: _signedInUser?.uid ?? '',
    );
  }

  String? get _todayBoardId {
    final puzzle = todayDailyPuzzle;
    if (puzzle == null) return null;
    return _boardId(todayDateKey, puzzle.id, puzzle.edition);
  }

  String _boardId(String date, String id, int edition) {
    // Yeni baskıda aynı dosya adındaki yerel tahtaların cevapları farklı.
    final replacedBefore = _previousEditions.entries
        .any((e) => e.key < edition && e.value.containsKey(id));
    final versionedId = replacedBefore
        ? '${id}_v$edition'
        : id;
    return LeaderboardService.boardIdFor(date, versionedId);
  }

  String? get myLeaderboardUid => _signedInUser?.uid;

  /// Bugünkü çözüm ipucu kullanıldığı için sıralamaya girmediyse true.
  bool get todayDailyUsedHints {
    final state = stateFor(todayDailyStorageKey);
    return state?.firstSolveUsedHints ?? ((state?.hintsUsed ?? 0) > 0);
  }

  Future<List<LeaderboardEntry>?> fetchTodayLeaderboard() async {
    final boardId = _todayBoardId;
    if (boardId == null || !_auth.isCloudAvailable || offlineOnlyMode) {
      return null;
    }
    final entries = await _leaderboard.fetchTop(boardId);
    return entries
        ?.map((e) => LeaderboardEntry(
              uid: e.uid,
              name: PlayerName.forPublic(e.name, uid: e.uid),
              seconds: e.seconds,
              stars: e.stars,
            ))
        .toList();
  }

  /// Katılımı açar/kapatır. Kapatınca oyuncunun tüm kayıtları silinir.
  Future<bool> setLeaderboardOptIn(bool enabled) async {
    if (enabled && !canUseLeaderboard) return false;
    _profile = _profile.copyWith(leaderboardOptIn: enabled);
    _notifySafe();
    final uid = _signedInUser?.uid;
    if (uid != null) {
      await _storage.savePendingLeaderboardDelete(enabled ? null : uid);
      if (!enabled) unawaited(_retryPendingLeaderboardDelete());
    }
    await _persistProfile(
      dedupeKey: 'prefs_leaderboard',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Liderlik tablosuna katılım açık' : 'Liderlik tablosuna katılım kapalı',
    );
    return true;
  }

  /// Katılım kapatılırken silinemeyen (ör. bağlantı koptu) sıralama
  /// kayıtlarını siler; başaramazsa istek bir sonraki bağlantıya kalır.
  Future<void> _retryPendingLeaderboardDelete() async {
    final uid = _signedInUser?.uid;
    if (uid == null || !_auth.isCloudAvailable || offlineOnlyMode) return;
    if (await _storage.loadPendingLeaderboardDelete() != uid) return;
    final deleted = await _leaderboard.deleteAllFor(uid);
    if (deleted && !_disposed && !leaderboardOptIn) {
      await _storage.savePendingLeaderboardDelete(null);
    }
  }

  void _maybeSubmitDailyScore({
    required String dateKey,
    required PuzzleSaveState state,
    required int stars,
  }) {
    final uid = _signedInUser?.uid;
    if (!leaderboardOptIn || !canUseLeaderboard || uid == null) return;
    if (dateKey != todayDateKey || state.hintsUsed > 0) return;
    unawaited(_leaderboard.submit(
      boardId: _boardId(dateKey, state.puzzleId, state.edition),
      uid: uid,
      name: leaderboardName,
      seconds: state.elapsedSeconds,
      stars: stars,
    ));
  }

  // ── Pazar Eki ────────────────────────────────────────────────────────────
  /// Pazar Eki, Günün Bulmacası'nın iki katı altın verir (günlük zaten 2×).
  static const int sundayRewardMultiplier = 4;

  bool get isSundayToday => _clock().weekday == DateTime.sunday;
  String get todaySundayStorageKey => 'sunday_$todayDateKey';

  /// Yalnızca pazar günü ve (Günün Bulmacası gibi) çevrimiçiyken açılır.
  CrosswordPuzzle? get todaySundayPuzzle {
    if (!isSundayToday || !canAccessDailyOnline) return null;
    final bank = _sundayBank;
    if (bank == null || bank.puzzles.isEmpty) return null;
    return boardForSave(bank.puzzleForDate(_clock()), todaySundayStorageKey);
  }

  bool get isTodaySundayCompleted =>
      _profile.puzzleStates[todaySundayStorageKey]?.completed ?? false;

  Future<void> initialize() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.loadAll(),
        _storage.loadProfile(),
        _storage.loadSyncBasket(),
        _storage.loadCachedLiveDaily(todayDateKey),
        _storage.loadLaunchRecord(),
      ]);
      final content = results[0] as LoadedPuzzleContent;
      final loadedProfile = results[1] as PlayerProfile;
      final loadedBasket = results[2] as SyncBasket;
      final cachedDaily = results[3] as CrosswordPuzzle?;

      _packs = content.packs;
      _dailyBank = content.dailyBank;
      _sundayBank = content.sundayBank;
      _calendar = content.calendar;
      _megaBank = content.megaBank;
      _sprintBank = content.sprintBank;
      _previousEditions = content.previousEditions;
      _profile = _withoutSolvedLetters(loadedProfile);
      _syncBasket = loadedBasket;
      _launchRecord = results[4] as LaunchRecord;
      _liveDailyPuzzle = cachedDaily;
      _liveDailyDateKey = cachedDaily == null ? null : todayDateKey;
      _lastCloudSync = loadedBasket.lastSyncedAt;
      _isOnline = _connectivity.isOnline;
      _syncFeedbackPrefs();
      await _evaluateStreakFreezeIfNeeded();

      await _connectivitySub?.cancel();
      _connectivitySub = _connectivity.onStatusChanged.listen(_onConnectivityChanged);

      // Misafir açılışını ASLA bloklamadan opsiyonel Firebase oturumunu kontrol et
      await _auth.initialize();
      _signedInUser = _auth.currentUser;
      if (_auth.isCloudAvailable && !offlineOnlyMode) {
        unawaited(_refreshConnectivityAndInitialSync());
      }
      unawaited(_rescheduleReminders());
    } catch (e, st) {
      // Teknik ayrıntı yalnızca geliştirici günlüğüne; oyuncu sade mesaj görür.
      debugPrint('AppState.initialize hata: $e\n$st');
      _error = 'Bulmacalar açılamadı. Uygulamayı yeniden denemek için '
          'aşağıdaki butona dokun.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshConnectivityAndInitialSync() async {
    if (offlineOnlyMode) return;
    final online = await _connectivity.checkOnline();
    if (_disposed) return;
    _isOnline = online;
    _notifySafe();
    if (online && liveDailyEnabled) {
      unawaited(_refreshLiveDailySilently());
    }
    if (online) unawaited(_retryPendingLeaderboardDelete());
    if (_signedInUser != null) {
      if (online && autoCloudSyncEnabled) {
        await flushSyncBasket(silent: true, forcePull: true);
      } else if (!online && autoCloudSyncEnabled) {
        _connectivity.startReconnectWatch();
      }
    }
  }

  /// Oyuncu tam 1 gün girmeyi unuttuysa ve Seri Kalkanı varsa otomatik kalkan tüketip
  /// günlük seriyi sıfırlanmaktan korur.
  Future<void> _evaluateStreakFreezeIfNeeded() async {
    final lastStr = _profile.lastDailyDate;
    if (lastStr == null ||
        _profile.dailyStreak <= 0 ||
        _profile.streakFreezeCount <= 0) {
      return;
    }
    final lastDate = DateTime.tryParse(lastStr);
    if (lastDate == null) return;
    final todayMid = _calendarDay(0);
    final lastMid = DateTime.utc(lastDate.year, lastDate.month, lastDate.day);
    final gapDays = todayMid.difference(lastMid).inDays;
    if (gapDays == 2) {
      final yesterdayKey = TurkishText.dateKey(
        todayMid.subtract(const Duration(days: 1)),
      );
      if (_profile.lastStreakFreezeDate == yesterdayKey) return;
      _profile = _profile.copyWith(
        streakFreezeCount: _profile.streakFreezeCount - 1,
        lastStreakFreezeDate: yesterdayKey,
        lastDailyDate: yesterdayKey,
      );
      _lastStreakFreezeNotice =
          'Dün kaçırdın ama Seri Kalkanı serini korudu (${_profile.dailyStreak} gün).';
      await _storage.saveProfile(_profile);
    }
  }

  Future<void> _refreshLiveDailySilently() async {
    if (_disposed || offlineOnlyMode || !liveDailyEnabled || !_auth.isCloudAvailable) {
      return;
    }
    final dateKey = todayDateKey;
    final (todayJson, archiveJson) = await (
      _cloudSync.fetchLiveDailyPuzzleJson(dateKey),
      _cloudSync.fetchDailyArchiveJson(upToDateKey: dateKey, limit: 31),
    ).wait;
    if (_disposed) return;

    var changed = false;

    if (archiveJson != null && archiveJson.isNotEmpty) {
      for (final entry in archiveJson.entries) {
        try {
          _liveDailyArchive[entry.key] = CrosswordPuzzle.fromJson(entry.value);
          changed = true;
        } catch (_) {}
      }
    }

    final resolvedToday = todayJson ?? archiveJson?[dateKey];
    if (resolvedToday != null) {
      try {
        _liveDailyPuzzle = CrosswordPuzzle.fromJson(resolvedToday);
        _liveDailyDateKey = dateKey;
        await _storage.saveCachedLiveDaily(dateKey, resolvedToday);
        changed = true;
      } catch (_) {}
    }

    if (changed) {
      _notifySafe();
    }
  }

  void _onConnectivityChanged(bool online) {
    if (_disposed) return;
    final wasOffline = !_isOnline;
    _isOnline = online;
    if (offlineOnlyMode) {
      _notifySafe();
      return;
    }
    if (online) {
      _lastSyncFailed = false;
      unawaited(_retryPendingLeaderboardDelete());
      if (liveDailyEnabled && _auth.isCloudAvailable && _currentLiveDaily == null) {
        unawaited(_refreshLiveDailySilently());
      }
      if (_signedInUser != null && _auth.isCloudAvailable && autoCloudSyncEnabled) {
        if (hasPendingSync || wasOffline) {
          unawaited(flushSyncBasket(silent: true, forcePull: wasOffline));
        }
      }
    } else if (_signedInUser != null &&
        _auth.isCloudAvailable &&
        autoCloudSyncEnabled) {
      _connectivity.startReconnectWatch();
    }
    _notifySafe();
  }

  /// Uygulama arka plandan tekrar açıldığında bağlantıyı kontrol eder ve
  /// çevrimdışı biriken Senkronizasyon Sepeti varsa buluta aktarır.
  Future<void> handleAppResumed() async {
    unawaited(_rescheduleReminders());
    // Uygulama günlerce arka planda kalmış olabilir: Seri Kalkanı yalnızca
    // soğuk açılışta değil, dönüşte de değerlendirilir.
    if (!_disposed) {
      final noticeBefore = _lastStreakFreezeNotice;
      await _evaluateStreakFreezeIfNeeded();
      if (_lastStreakFreezeNotice != noticeBefore) _notifySafe();
    }
    if (_disposed || !_auth.isCloudAvailable || offlineOnlyMode) return;
    final online = await _connectivity.checkOnline();
    if (_disposed) return;
    _isOnline = online;
    _notifySafe();
    if (online) unawaited(_retryPendingLeaderboardDelete());
    if (online && liveDailyEnabled) {
      unawaited(_refreshLiveDailySilently());
    }
    if (online &&
        _signedInUser != null &&
        autoCloudSyncEnabled &&
        (hasPendingSync || _lastSyncFailed)) {
      await flushSyncBasket(silent: true, forcePull: true);
    } else if (!online &&
        _signedInUser != null &&
        autoCloudSyncEnabled &&
        hasPendingSync) {
      _connectivity.startReconnectWatch();
    }
  }

  void _syncFeedbackPrefs() {
    feedback.soundEnabled = _profile.soundEnabled;
    feedback.keySoundsEnabled = _profile.keySoundsEnabled;
    feedback.volume = _profile.soundVolume;
    _applyTheme();
    feedback.hapticsEnabled = _profile.hapticsEnabled;
  }

  /// Biten bulmacaların harfleri cevap anahtarıyla aynıdır; kayıtta ve bulut
  /// belgesinde yer kaplamasınlar. Yarım kalmış tekrar oyunlarına dokunulmaz.
  PlayerProfile _withoutSolvedLetters(PlayerProfile profile) {
    final boards = <String, CrosswordPuzzle>{
      for (final pack in _packs)
        for (final board in pack.levels) board.id: board,
      for (final item in _megaBank?.items ?? const <MegaPuzzleItem>[])
        item.puzzle.id: item.puzzle,
      for (final bank in [_dailyBank, _sundayBank])
        if (bank != null)
          for (final board in bank.puzzles) board.id: board,
      for (final board in _calendar.values) board.id: board,
    };
    return profile.copyWith(
      puzzleStates: profile.puzzleStates.map((key, state) {
        if (!state.completed || state.letters.isEmpty) {
          return MapEntry(key, state);
        }
        final board =
            _previousBoard(state.puzzleId, state.edition) ?? boards[state.puzzleId];
        return MapEntry(
          key,
          board != null && board.isSolvedBy(state.letters)
              ? state.copyWith(letters: const {}, lockedCells: const {})
              : state,
        );
      }),
    );
  }

  PuzzleSaveState? stateFor(String storageKey) =>
      _profile.puzzleStates[storageKey];

  /// Sürüm bilgisi taşımayan eski kayıtları kendi sorularıyla aç.
  CrosswordPuzzle boardForSave(CrosswordPuzzle current, String storageKey) {
    final saved = stateFor(storageKey);
    if (saved == null || saved.puzzleId != current.id) return current;
    return _previousBoard(current.id, saved.edition) ?? current;
  }

  /// [edition] baskısında oynanan tahta. O baskıdan sonra ilk değiştiği
  /// yerde saklanan sürümdür; hiç değişmediyse null döner.
  CrosswordPuzzle? _previousBoard(String id, int edition) {
    for (var e = edition; e < currentPuzzleEdition; e++) {
      final board = _previousEditions[e]?[id];
      if (board != null) return board;
    }
    return null;
  }

  bool isLevelCompleted(CrosswordPuzzle puzzle) =>
      _profile.puzzleStates[puzzle.id]?.completed ?? false;

  /// Her kategoride aynı anda en fazla 3 açık (çözülmemiş) bulmaca bulunabilir:
  /// - Çözülmemiş ilk [freeOpenLevels] bölüm ve önceki bölümü tamamlanan
  ///   bölüm otomatik açıktır; zor bir bölüme takılan oyuncu diğerine geçebilir.
  /// - Kilitli bölümler Altın (veya Puan) ile açılabilir (açık çözülmemiş sayısı < 3 iken).
  /// - Tamamlanan bölümler sınırsız tekrar oynanabilir ve 3 açık kotasından düşmez.
  bool isLevelUnlocked(ConceptPack pack, int levelIndex) {
    if (levelIndex < 0 || levelIndex >= pack.levels.length) return false;
    final level = pack.levels[levelIndex];
    if (levelIndex == 0) return true;
    if (isLevelCompleted(level)) return true;
    if (_profile.unlockedLevelIds.contains(level.id)) return true;
    if (isLevelCompleted(pack.levels[levelIndex - 1])) return true;
    final unsolvedBefore = pack.levels
        .take(levelIndex)
        .where((l) => !isLevelCompleted(l))
        .length;
    return unsolvedBefore < freeOpenLevels;
  }

  /// Bu kategoride şu an açık olan ancak henüz tamamlanmamış bulmaca sayısı.
  int openUnsolvedCountForPack(ConceptPack pack) {
    var count = 0;
    for (var i = 0; i < pack.levels.length; i++) {
      if (isLevelUnlocked(pack, i) && !isLevelCompleted(pack.levels[i])) {
        count++;
      }
    }
    return count;
  }

  bool canUnlockMoreLevelsInPack(ConceptPack pack) =>
      openUnsolvedCountForPack(pack) < maxOpenLevelsPerPack;

  static int coinCostForLevel(CrosswordPuzzle puzzle) {
    switch (puzzle.difficulty) {
      case 'Başlangıç':
        return 25;
      case 'Kolay':
        return 35;
      case 'Orta':
        return 45;
      case 'Zorlu':
        return 55;
      case 'Usta':
        return 70;
      default:
        return 35;
    }
  }

  static int scoreCostForLevel(CrosswordPuzzle puzzle) =>
      coinCostForLevel(puzzle) * 4;

  Future<ActionOutcome> unlockLevelWithCurrency(
    ConceptPack pack,
    int levelIndex, {
    bool useScore = false,
  }) async {
    if (levelIndex < 0 || levelIndex >= pack.levels.length) {
      return const ActionOutcome(success: false, message: 'Geçersiz seviye.');
    }
    final puzzle = pack.levels[levelIndex];
    if (isLevelUnlocked(pack, levelIndex)) {
      return const ActionOutcome(
        success: true,
        message: 'Bu bulmaca zaten açık.',
      );
    }
    if (!canUnlockMoreLevelsInPack(pack)) {
      feedback.errorPulse();
      return const ActionOutcome(
        success: false,
        message:
            'Aynı anda en fazla $maxOpenLevelsPerPack açık bulmacan olabilir. Yenisini açmak için birini bitir.',
      );
    }

    final coinCost = coinCostForLevel(puzzle);
    final scoreCost = scoreCostForLevel(puzzle);

    if (useScore) {
      if (_profile.score < scoreCost) {
        feedback.errorPulse();
        return ActionOutcome(
          success: false,
          message: 'Yeterli puanın yok ($scoreCost puan gerekli).',
        );
      }
    } else {
      if (_profile.coins < coinCost) {
        feedback.errorPulse();
        return ActionOutcome(
          success: false,
          message: 'Yeterli altının yok ($coinCost altın gerekli).',
        );
      }
    }

    final updated = Set<String>.from(_profile.unlockedLevelIds)..add(puzzle.id);
    _profile = _profile.copyWith(
      coins: useScore ? _profile.coins : _profile.coins - coinCost,
      score: useScore ? _profile.score - scoreCost : _profile.score,
      unlockedLevelIds: updated,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'level_unlock:${puzzle.id}',
      kind: SyncActionKind.shopPurchase,
      summaryTr: '${puzzle.title} açıldı',
      coinDelta: useScore ? 0 : -coinCost,
      scoreDelta: useScore ? -scoreCost : 0,
    );
    return ActionOutcome(
      success: true,
      message: 'Seviye ${puzzle.level} açıldı.',
    );
  }

  bool isMegaUnlocked(MegaPuzzleItem item) {
    if (_profile.unlockedMegaIds.contains(item.puzzle.id)) return true;
    return totalSolvedPuzzles >= item.requiredSolved;
  }

  int get completedMegaCount {
    final bank = _megaBank;
    if (bank == null) return 0;
    return bank.items.where((i) => isLevelCompleted(i.puzzle)).length;
  }

  int completedCountForPack(ConceptPack pack) =>
      pack.levels.where(isLevelCompleted).length;

  List<ConceptPack> packsForModule(String moduleId) =>
      _packs.where((p) => p.moduleId == moduleId).toList();

  int starsForPack(ConceptPack pack) {
    var total = 0;
    for (final lvl in pack.levels) {
      total += _profile.puzzleStates[lvl.id]?.stars ?? 0;
    }
    return total;
  }

  int maxStarsForPack(ConceptPack pack) => pack.levels.length * 3;

  int get totalSolvedPuzzles =>
      _profile.puzzleStates.values.where((s) => s.completed).length;

  int get totalStars => _profile.puzzleStates.values
      .fold<int>(0, (sum, s) => sum + s.stars);

  int get totalWordsSolved {
    final counts = <String, int>{
      for (final pack in _packs)
        for (final board in pack.levels) board.id: board.entries.length,
      for (final item in _megaBank?.items ?? const <MegaPuzzleItem>[])
        item.puzzle.id: item.puzzle.entries.length,
      for (final bank in [_dailyBank, _sundayBank])
        if (bank != null)
          for (final board in bank.puzzles) board.id: board.entries.length,
      for (final board in _calendar.values) board.id: board.entries.length,
    };
    var count = 0;
    for (final state in _profile.puzzleStates.values) {
      if (!state.completed) continue;
      final old = _previousBoard(state.puzzleId, state.edition);
      count += state.completedWordCount ??
          old?.entries.length ??
          counts[state.puzzleId] ??
          state.awardedEntryIds.length;
    }
    return count;
  }

  int? get fastestSolveSeconds {
    int? best;
    for (final state in _profile.puzzleStates.values) {
      if (state.completed && state.bestTimeSeconds != null) {
        if (best == null || state.bestTimeSeconds! < best) {
          best = state.bestTimeSeconds;
        }
      }
    }
    return best;
  }

  Future<void> savePuzzleProgress(
    String storageKey,
    PuzzleSaveState state, {
    bool notify = true,
  }) async {
    final existing = _profile.puzzleStates[storageKey];
    final merged = existing != null && existing.completed && !state.completed
        ? state.copyWith(
            completed: true,
            stars: existing.stars,
            completedWordCount: existing.completedWordCount,
            firstSolveUsedHints: existing.firstSolveUsedHints ??
                (storageKey.startsWith('daily_') ? existing.hintsUsed > 0 : null),
            bestTimeSeconds: existing.bestTimeSeconds,
          )
        : state;

    final updatedMap = Map<String, PuzzleSaveState>.from(_profile.puzzleStates);
    updatedMap[storageKey] = merged;
    _profile = _profile.copyWith(puzzleStates: updatedMap);
    if (notify) {
      notifyListeners();
    }
    await _persistProfile(
      dedupeKey: 'puzzle:$storageKey',
      kind: SyncActionKind.puzzleProgress,
      summaryTr: 'Bulmaca ilerlemesi kaydedildi',
    );
  }

  Future<bool> spendCoins(int amount) async {
    if (amount <= 0 || _profile.coins < amount) return false;
    _profile = _profile.copyWith(coins: _profile.coins - amount);
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'spend_coins',
      kind: SyncActionKind.hintUsed,
      summaryTr: 'Altın harcaması',
      coinDelta: -amount,
    );
    return true;
  }

  /// Kademeli artan ipucu ödemesi:
  /// 1) Önce ücretsiz ipucu bilet hakkını kullanır,
  /// 2) Bilet yoksa artan Altın bedelini (10->15->25->40...) tahsil eder,
  /// 3) Altın yetmezse otomatik Puan karşılığı (4x) ile öder!
  Future<HintChargeResult> useEscalatingHint(
    HintTicketType type,
    int previousPaidUses,
  ) async {
    switch (type) {
      case HintTicketType.letter:
        if (_profile.letterHintTickets > 0) {
          _profile = _profile.copyWith(
            letterHintTickets: _profile.letterHintTickets - 1,
          );
          notifyListeners();
          await _persistProfile(
            dedupeKey: 'hint_letter',
            kind: SyncActionKind.hintUsed,
            summaryTr: 'Harf ipucu bileti kullanıldı',
            letterTicketDelta: -1,
          );
          return const HintChargeResult(
            paid: true,
            usedTicket: true,
            usedScore: false,
            amountPaid: 0,
          );
        }
      case HintTicketType.word:
        if (_profile.wordHintTickets > 0) {
          _profile = _profile.copyWith(
            wordHintTickets: _profile.wordHintTickets - 1,
          );
          notifyListeners();
          await _persistProfile(
            dedupeKey: 'hint_word',
            kind: SyncActionKind.hintUsed,
            summaryTr: 'Kelime ipucu bileti kullanıldı',
            wordTicketDelta: -1,
          );
          return const HintChargeResult(
            paid: true,
            usedTicket: true,
            usedScore: false,
            amountPaid: 0,
          );
        }
      case HintTicketType.check:
        if (_profile.checkHintTickets > 0) {
          _profile = _profile.copyWith(
            checkHintTickets: _profile.checkHintTickets - 1,
          );
          notifyListeners();
          await _persistProfile(
            dedupeKey: 'hint_check',
            kind: SyncActionKind.hintUsed,
            summaryTr: 'Kontrol bileti kullanıldı',
            checkTicketDelta: -1,
          );
          return const HintChargeResult(
            paid: true,
            usedTicket: true,
            usedScore: false,
            amountPaid: 0,
          );
        }
    }

    final coinCost = HintPricingCurve.coinCostFor(type, previousPaidUses);
    if (_profile.coins >= coinCost) {
      _profile = _profile.copyWith(coins: _profile.coins - coinCost);
      notifyListeners();
      await _persistProfile(
        dedupeKey: 'hint_${type.name}',
        kind: SyncActionKind.hintUsed,
        summaryTr: 'İpucu kullanıldı (-$coinCost altın)',
        coinDelta: -coinCost,
      );
      return HintChargeResult(
        paid: true,
        usedTicket: false,
        usedScore: false,
        amountPaid: coinCost,
      );
    }

    final scoreCost = HintPricingCurve.scoreCostFor(type, previousPaidUses);
    if (_profile.score >= scoreCost) {
      _profile = _profile.copyWith(score: _profile.score - scoreCost);
      notifyListeners();
      await _persistProfile(
        dedupeKey: 'hint_${type.name}',
        kind: SyncActionKind.hintUsed,
        summaryTr: 'İpucu kullanıldı (-$scoreCost puan)',
        scoreDelta: -scoreCost,
      );
      return HintChargeResult(
        paid: true,
        usedTicket: false,
        usedScore: true,
        amountPaid: scoreCost,
      );
    }

    return HintChargeResult(
      paid: false,
      usedTicket: false,
      usedScore: false,
      amountPaid: coinCost,
    );
  }

  /// Çözülen İngilizce kelimeleri otomatik "Kelime Defteri"ne kaydeder.
  Future<void> recordLearnedEnglishWords(List<PuzzleEntry> entries) async {
    if (entries.isEmpty) return;
    final updated = Map<String, LearnedWord>.from(_profile.learnedEnglishWords);
    final nowIso = DateTime.now().toIso8601String();
    var changed = false;

    for (final entry in entries) {
      final key = entry.answer.trim().toUpperCase();
      if (key.isEmpty) continue;
      final cleanedClue = entry.clue.replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
      final parsed = LearnedWord.parseClue(cleanedClue);
      final existing = updated[key];
      if (existing != null) {
        updated[key] = existing.copyWith(timesSolved: existing.timesSolved + 1);
      } else {
        updated[key] = LearnedWord(
          word: key,
          meaning: parsed.meaning,
          cefrLevel: parsed.cefr,
          timesSolved: 1,
          firstLearnedIso: nowIso,
        );
      }
      changed = true;
    }

    if (changed) {
      _profile = _profile.copyWith(learnedEnglishWords: updated);
      notifyListeners();
      await _persistProfile(
        dedupeKey: 'words_learned',
        kind: SyncActionKind.wordsLearned,
        summaryTr: 'Kelime Defteri (${updated.length} kelime)',
      );
    }
  }

  Future<void> toggleWordFavorite(String word) async {
    final key = word.toUpperCase();
    final existing = _profile.learnedEnglishWords[key];
    if (existing == null) return;
    final updated = Map<String, LearnedWord>.from(_profile.learnedEnglishWords);
    updated[key] = existing.copyWith(isFavorite: !existing.isFavorite);
    _profile = _profile.copyWith(learnedEnglishWords: updated);
    feedback.cellSelect();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'word_fav:$key',
      kind: SyncActionKind.wordFavorite,
      summaryTr: '$key favori güncellendi',
    );
  }

  /// Yalnızca yeni rekorla kazanılan kademeler cüzdana aktarılır.
  ({int coins, int score}) sprintRewardFor(int sprintScore) {
    final record = _profile.bestSprintScore;
    if (sprintScore <= record) return (coins: 0, score: 0);
    return (
      coins: (sprintScore ~/ 50 - record ~/ 50).clamp(0, 20),
      score: (sprintScore ~/ 4 - record ~/ 4).clamp(0, 80),
    );
  }

  final Map<String, int> _sprintLastSeen = {};
  int _sprintSeenSeq = 0;

  /// Mini Sprint tahtalarını, oyuncunun bu açılışta hiç görmedikleri önce,
  /// gördükleri en eskiden yeniye gelecek biçimde karıştırır.
  List<SprintPuzzleItem> shuffledSprintDeck(math.Random random) {
    final deck = List.of(_sprintBank?.items ?? const <SprintPuzzleItem>[])
      ..shuffle(random);
    // Listenin sort'u kararlı değil; karışık sıra eşitlikte korunmalı.
    final order = {for (final (i, item) in deck.indexed) item.puzzle.id: i};
    int seen(SprintPuzzleItem item) => _sprintLastSeen[item.puzzle.id] ?? 0;
    return deck
      ..sort((a, b) {
        final bySeen = seen(a).compareTo(seen(b));
        return bySeen != 0
            ? bySeen
            : order[a.puzzle.id]!.compareTo(order[b.puzzle.id]!);
      });
  }

  void markSprintBoardSeen(String puzzleId) =>
      _sprintLastSeen[puzzleId] = ++_sprintSeenSeq;

  /// 90 saniyelik Mini Sprint tur sonu rekor ve ödüllerini kaydeder.
  Future<bool> recordSprintResult({
    required int sprintScore,
    required int puzzlesSolved,
    required int maxCombo,
  }) async {
    final isNewRecord = sprintScore > _profile.bestSprintScore;
    final reward = sprintRewardFor(sprintScore);
    _profile = _profile.copyWith(
      coins: _profile.coins + reward.coins,
      score: _profile.score + reward.score,
      bestSprintScore:
          isNewRecord ? sprintScore : _profile.bestSprintScore,
      bestSprintPuzzles: puzzlesSolved > _profile.bestSprintPuzzles
          ? puzzlesSolved
          : _profile.bestSprintPuzzles,
      bestCombo: maxCombo > _profile.bestCombo ? maxCombo : _profile.bestCombo,
    );
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'sprint:$todayDateKey',
      kind: SyncActionKind.sprintResult,
      summaryTr: 'Mini Sprint ($sprintScore puan)',
      coinDelta: reward.coins,
      scoreDelta: reward.score,
    );
    return isNewRecord;
  }

  /// Doğru çözülen her kelimede anında kombo altını ve puanı kazandırır.
  Future<void> awardComboWord({
    required int comboCount,
    required int coinsEarned,
    required int scoreEarned,
    String? storageKey,
    PuzzleSaveState? progress,
  }) async {
    final newBestCombo =
        comboCount > _profile.bestCombo ? comboCount : _profile.bestCombo;
    _profile = _profile.copyWith(
      coins: _profile.coins + coinsEarned,
      score: _profile.score + scoreEarned,
      bestCombo: newBestCombo,
      puzzleStates: storageKey != null &&
              progress != null &&
              !(_profile.puzzleStates[storageKey]?.completed ?? false)
          ? {..._profile.puzzleStates, storageKey: progress}
          : _profile.puzzleStates,
    );
    notifyListeners();
    await _persistProfile(
      dedupeKey: storageKey == null ? 'combo' : 'puzzle:$storageKey',
      kind: SyncActionKind.wordCombo,
      summaryTr: '$comboCount× kelime kombosu',
      coinDelta: coinsEarned,
      scoreDelta: scoreEarned,
    );
  }

  /// Oyuncunun seçtiği arka plan (koyu tema bunu geçersiz kılmaz).
  AppBackground get chosenBackground =>
      BackgroundCatalog.byId(_profile.selectedBackgroundId);

  /// Ekranda kullanılan arka plan: koyu temada açık renkli bir arka plan
  /// seçiliyse göz yormaması için "Gece Yarısı" kullanılır.
  AppBackground get selectedBackground {
    final chosen = chosenBackground;
    if (isDarkTheme && !chosen.isDark) {
      return BackgroundCatalog.byId(BackgroundCatalog.darkFallbackId);
    }
    return chosen;
  }


  // Saat geri alınarak aynı hediye tekrar alınamasın: yalnızca son hediye
  // gününden sonraki bir gün hak kazandırır (anahtarlar yyyy-MM-dd).
  bool get canClaimDailyGift =>
      todayDateKey.compareTo(_profile.lastDailyGiftDate ?? '') > 0;

  int get perfectThreeStarCount => _profile.puzzleStates.values
      .where((s) => s.completed && s.stars == 3)
      .length;

  int missionProgress(MissionItem mission) {
    switch (mission.metric) {
      case MissionMetric.solvedPuzzles:
        return totalSolvedPuzzles;
      case MissionMetric.totalStars:
        return totalStars;
      case MissionMetric.dailyStreak:
        return _achievedDailyStreak;
      case MissionMetric.perfectThreeStars:
        return perfectThreeStarCount;
      case MissionMetric.bestCombo:
        return bestCombo;
      case MissionMetric.megaSolved:
        return completedMegaCount;
      case MissionMetric.sprintScore:
        return bestSprintScore;
      case MissionMetric.englishLearned:
        return learnedEnglishCount;
      case MissionMetric.packYesilcam:
        final pack = _packs.where((p) => p.id == 'yesilcam').firstOrNull;
        return pack == null ? 0 : completedCountForPack(pack);
      case MissionMetric.packIngilizce:
        final pack = _packs.where((p) => p.id == 'ingilizce').firstOrNull;
        return pack == null ? 0 : completedCountForPack(pack);
    }
  }

  bool isMissionClaimed(MissionItem mission) =>
      _profile.claimedMissionIds.contains(mission.id);

  bool canClaimMission(MissionItem mission) =>
      !isMissionClaimed(mission) && missionProgress(mission) >= mission.target;

  int get claimableMissionCount =>
      MissionCatalog.all.where(canClaimMission).length;

  int get pendingRewardCount =>
      (canClaimDailyGift ? 1 : 0) + claimableMissionCount;

  Future<int> claimDailyGift() async {
    if (!canClaimDailyGift) return 0;
    const reward = MissionCatalog.dailyGiftCoins;
    _profile = _profile.copyWith(
      coins: _profile.coins + reward,
      lastDailyGiftDate: todayDateKey,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'daily_gift:$todayDateKey',
      kind: SyncActionKind.dailyGift,
      summaryTr: 'Günlük hediye (+$reward altın)',
      coinDelta: reward,
    );
    return reward;
  }

  Future<int> claimMission(MissionItem mission) async {
    if (!canClaimMission(mission)) return 0;
    final updated = Set<String>.from(_profile.claimedMissionIds)
      ..add(mission.id);
    _profile = _profile.copyWith(
      coins: _profile.coins + mission.rewardCoins,
      claimedMissionIds: updated,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'mission:${mission.id}',
      kind: SyncActionKind.missionClaimed,
      summaryTr: '${mission.title} ödülü (+${mission.rewardCoins} altın)',
      coinDelta: mission.rewardCoins,
    );
    return mission.rewardCoins;
  }

  Future<int> watchRewardedAdForCoins() async {
    if (!rewardAdService.isAvailable || !isOnline) return 0;
    final rewarded = await rewardAdService.showRewardedAd();
    if (!rewarded) return 0;
    const bonus = MissionCatalog.rewardedAdCoins;
    _profile = _profile.copyWith(coins: _profile.coins + bonus);
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'rewarded_ad',
      kind: SyncActionKind.dailyGift,
      summaryTr: 'Ödüllü video (+$bonus altın)',
      coinDelta: bonus,
    );
    return bonus;
  }

  Future<ActionOutcome> buyShopBundle(
    ShopBundle bundle, {
    required bool useScore,
  }) async {
    if (useScore) {
      if (_profile.score < bundle.scoreCost) {
        feedback.errorPulse();
        return ActionOutcome(
          success: false,
          message: 'Yeterli puanın yok (${bundle.scoreCost} puan gerekli).',
        );
      }
    } else {
      if (bundle.coinCost <= 0) {
        return const ActionOutcome(
          success: false,
          message: 'Bu takas yalnızca puan ile yapılır.',
        );
      }
      if (_profile.coins < bundle.coinCost) {
        feedback.errorPulse();
        return ActionOutcome(
          success: false,
          message: 'Yeterli altının yok (${bundle.coinCost} altın gerekli).',
        );
      }
    }

    if (bundle.type == ShopBundleType.streakFreeze &&
        _profile.streakFreezeCount >= maxStreakFreezes) {
      feedback.errorPulse();
      return const ActionOutcome(
        success: false,
        message: 'En fazla $maxStreakFreezes Seri Kalkanı taşıyabilirsin.',
      );
    }

    var newCoins = useScore ? _profile.coins : _profile.coins - bundle.coinCost;
    var newScore =
        useScore ? _profile.score - bundle.scoreCost : _profile.score;
    var letterT = _profile.letterHintTickets;
    var wordT = _profile.wordHintTickets;
    var checkT = _profile.checkHintTickets;
    var freezes = _profile.streakFreezeCount;
    var coinDelta = useScore ? 0 : -bundle.coinCost;
    final scoreDelta = useScore ? -bundle.scoreCost : 0;
    var letterDelta = 0;
    var wordDelta = 0;
    var checkDelta = 0;

    switch (bundle.type) {
      case ShopBundleType.letterPack:
        letterT += bundle.quantity;
        letterDelta += bundle.quantity;
      case ShopBundleType.wordPack:
        wordT += bundle.quantity;
        wordDelta += bundle.quantity;
      case ShopBundleType.checkPack:
        checkT += bundle.quantity;
        checkDelta += bundle.quantity;
      case ShopBundleType.streakFreeze:
        freezes = (freezes + bundle.quantity).clamp(0, maxStreakFreezes);
      case ShopBundleType.scoreToCoins:
        newCoins += bundle.quantity;
        coinDelta += bundle.quantity;
    }

    _profile = _profile.copyWith(
      coins: newCoins,
      score: newScore,
      letterHintTickets: letterT,
      wordHintTickets: wordT,
      checkHintTickets: checkT,
      streakFreezeCount: freezes,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'shop:${bundle.id}',
      kind: SyncActionKind.shopPurchase,
      summaryTr: '${bundle.title} alındı',
      coinDelta: coinDelta,
      scoreDelta: scoreDelta,
      letterTicketDelta: letterDelta,
      wordTicketDelta: wordDelta,
      checkTicketDelta: checkDelta,
    );
    return ActionOutcome(
      success: true,
      message: '${bundle.title} alındı.',
    );
  }

  Future<ActionOutcome> unlockMegaEarly(
    MegaPuzzleItem item, {
    required bool useScore,
  }) async {
    if (isMegaUnlocked(item)) {
      return const ActionOutcome(
        success: true,
        message: 'Bu dev bulmaca zaten açık.',
      );
    }
    if (useScore) {
      if (_profile.score < item.earlyUnlockScore) {
        feedback.errorPulse();
        return ActionOutcome(
          success: false,
          message: 'Yeterli puanın yok (${item.earlyUnlockScore} puan gerekli).',
        );
      }
    } else {
      if (_profile.coins < item.earlyUnlockCoins) {
        feedback.errorPulse();
        return ActionOutcome(
          success: false,
          message: 'Yeterli altının yok (${item.earlyUnlockCoins} altın gerekli).',
        );
      }
    }

    final updated = Set<String>.from(_profile.unlockedMegaIds)
      ..add(item.puzzle.id);
    _profile = _profile.copyWith(
      coins: useScore ? _profile.coins : _profile.coins - item.earlyUnlockCoins,
      score: useScore ? _profile.score - item.earlyUnlockScore : _profile.score,
      unlockedMegaIds: updated,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'mega:${item.puzzle.id}',
      kind: SyncActionKind.unlockMega,
      summaryTr: '${item.puzzle.title} açıldı',
      coinDelta: useScore ? 0 : -item.earlyUnlockCoins,
      scoreDelta: useScore ? -item.earlyUnlockScore : 0,
    );
    return ActionOutcome(
      success: true,
      message: '${item.puzzle.title} açıldı.',
    );
  }

  int backgroundMetricValue(UnlockMetric metric) {
    switch (metric) {
      case UnlockMetric.none:
        return 0;
      case UnlockMetric.solvedPuzzles:
        return totalSolvedPuzzles;
      case UnlockMetric.totalStars:
        return totalStars;
      case UnlockMetric.dailyStreak:
        return _achievedDailyStreak;
    }
  }

  bool isBackgroundUnlocked(AppBackground bg) {
    if (bg.isFreeStarter) return true;
    if (_profile.unlockedBackgroundIds.contains(bg.id)) return true;
    if (bg.unlockMetric != UnlockMetric.none &&
        backgroundMetricValue(bg.unlockMetric) >= bg.unlockTarget) {
      return true;
    }
    return false;
  }

  int get unlockedBackgroundCount =>
      BackgroundCatalog.all.where(isBackgroundUnlocked).length;

  Future<bool> selectBackground(String id) async {
    final bg = BackgroundCatalog.byId(id);
    if (!isBackgroundUnlocked(bg)) return false;
    _profile = _profile.copyWith(selectedBackgroundId: bg.id);
    feedback.cellSelect();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'pref_bg',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Tema: ${bg.name}',
    );
    return true;
  }

  Future<ActionOutcome> unlockBackgroundWithCoins(AppBackground bg) async {
    if (isBackgroundUnlocked(bg)) {
      await selectBackground(bg.id);
      return ActionOutcome(success: true, message: '${bg.name} seçildi.');
    }
    if (_profile.coins < bg.coinCost) {
      feedback.errorPulse();
      return ActionOutcome(
        success: false,
        message: 'Yeterli altının yok (${bg.coinCost} altın gerekli).',
      );
    }
    final updatedUnlocks = Set<String>.from(_profile.unlockedBackgroundIds)
      ..add(bg.id);
    _profile = _profile.copyWith(
      coins: _profile.coins - bg.coinCost,
      unlockedBackgroundIds: updatedUnlocks,
      selectedBackgroundId: bg.id,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'bg:${bg.id}',
      kind: SyncActionKind.unlockBackground,
      summaryTr: '${bg.name} teması açıldı',
      coinDelta: -bg.coinCost,
    );
    return ActionOutcome(
      success: true,
      message: '${bg.name} açıldı.',
    );
  }

  Future<ActionOutcome> unlockBackgroundWithScore(AppBackground bg) async {
    if (isBackgroundUnlocked(bg)) {
      await selectBackground(bg.id);
      return ActionOutcome(success: true, message: '${bg.name} seçildi.');
    }
    if (_profile.score < bg.scoreCost) {
      feedback.errorPulse();
      return ActionOutcome(
        success: false,
        message: 'Yeterli puanın yok (${bg.scoreCost} puan gerekli).',
      );
    }
    final updatedUnlocks = Set<String>.from(_profile.unlockedBackgroundIds)
      ..add(bg.id);
    _profile = _profile.copyWith(
      score: _profile.score - bg.scoreCost,
      unlockedBackgroundIds: updatedUnlocks,
      selectedBackgroundId: bg.id,
    );
    feedback.wordSolved();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'bg:${bg.id}',
      kind: SyncActionKind.unlockBackground,
      summaryTr: '${bg.name} teması açıldı',
      scoreDelta: -bg.scoreCost,
    );
    return ActionOutcome(
      success: true,
      message: '${bg.name} açıldı.',
    );
  }

  Future<CompletionReward> completePuzzle({
    required String storageKey,
    required PuzzleSaveState finalState,
    required bool isDaily,
    String? dailyDateKey,
    int rewardMultiplier = 1,
    int sessionComboCoins = 0,
    int sessionComboScore = 0,
    int maxComboInSession = 0,
  }) async {
    final beforeUnlocked = BackgroundCatalog.all
        .where(isBackgroundUnlocked)
        .map((b) => b.id)
        .toSet();

    final existing = _profile.puzzleStates[storageKey];
    final wasCompleted = existing?.completed ?? false;

    final stars = calculateStars(
      hintsUsed: finalState.hintsUsed,
      mistakesCount: finalState.mistakesCount,
    );

    final mult = isDaily ? 2 : rewardMultiplier;
    final baseReward = (stars * 2 + 8) * mult;
    var coinsEarned = 0;
    if (!wasCompleted) {
      coinsEarned = baseReward;
    } else if (stars > (existing?.stars ?? 0)) {
      coinsEarned = 5;
    }

    // Tekrar oynamada puan yalnızca yıldız rekoru kırılınca verilir;
    // aksi halde küçük bir bölümü tekrar tekrar çözüp puan biriktirilebilir.
    final completionBonusScore = !wasCompleted
        ? (stars * 15 * mult)
        : (stars > (existing?.stars ?? 0) ? 10 : 0);

    final bestTime = existing?.bestTimeSeconds == null
        ? finalState.elapsedSeconds
        : (finalState.elapsedSeconds < existing!.bestTimeSeconds!
            ? finalState.elapsedSeconds
            : existing.bestTimeSeconds!);

    final bestStars =
        stars > (existing?.stars ?? 0) ? stars : (existing?.stars ?? stars);

    final completedState = finalState.copyWith(
      completed: true,
      firstSolveUsedHints: !isDaily
          ? null
          : wasCompleted
              ? existing!.firstSolveUsedHints ?? (existing.hintsUsed > 0)
              : finalState.hintsUsed > 0,
      completedWordCount: existing?.completedWordCount ??
          finalState.completedWordCount ??
          (finalState.awardedEntryIds.isEmpty ? null : finalState.awardedEntryIds.length),
      stars: bestStars,
      bestTimeSeconds: bestTime,
      letters: const {},
      lockedCells: const {},
    );

    final updatedMap = Map<String, PuzzleSaveState>.from(_profile.puzzleStates);
    updatedMap[storageKey] = completedState;

    var newStreak = _profile.dailyStreak;
    String? newLastDaily = _profile.lastDailyDate;
    final updatedDailyDates = Set<String>.from(_profile.completedDailyDates);
    int? streakAwarded;

    if (isDaily) {
      final today = todayDateKey;
      final targetDate = dailyDateKey ?? today;
      if (!updatedDailyDates.contains(targetDate)) {
        updatedDailyDates.add(targetDate);
        final yesterday = TurkishText.dateKey(
          _calendarDay(-1),
        );
        final lastDaily = _profile.lastDailyDate;
        if (targetDate == yesterday &&
            (lastDaily == null || lastDaily.compareTo(yesterday) < 0)) {
          // Dünün bulmacası gece yarısından sonra (ya da arşivden) bitirildi:
          // seri dünü de sayar; bugünün bulmacası çözülünce devam eder.
          final dayBefore = TurkishText.dateKey(
            _calendarDay(-2),
          );
          newStreak = lastDaily == dayBefore ? _profile.dailyStreak + 1 : 1;
          newLastDaily = yesterday;
          streakAwarded = newStreak;
        } else if (targetDate == today) {
          if (_profile.lastDailyDate == yesterday) {
            newStreak = _profile.dailyStreak + 1;
          } else {
            newStreak = 1;
          }
          newLastDaily = today;
          streakAwarded = newStreak;
          unawaited(Future<void>(() => _rescheduleReminders()));
          _maybeSubmitDailyScore(
            dateKey: targetDate,
            state: finalState,
            stars: stars,
          );
        }
      }
    }

    final newBestCombo = maxComboInSession > _profile.bestCombo
        ? maxComboInSession
        : _profile.bestCombo;

    _profile = _profile.copyWith(
      coins: _profile.coins + coinsEarned,
      score: _profile.score + completionBonusScore,
      bestCombo: newBestCombo,
      dailyStreak: newStreak,
      lastDailyDate: newLastDaily,
      completedDailyDates: updatedDailyDates,
      puzzleStates: updatedMap,
    );

    final newlyUnlocked = <AppBackground>[];
    final updatedUnlocks = Set<String>.from(_profile.unlockedBackgroundIds);
    for (final bg in BackgroundCatalog.all) {
      if (!beforeUnlocked.contains(bg.id) && isBackgroundUnlocked(bg)) {
        newlyUnlocked.add(bg);
        updatedUnlocks.add(bg.id);
      }
    }
    if (newlyUnlocked.isNotEmpty) {
      _profile = _profile.copyWith(unlockedBackgroundIds: updatedUnlocks);
    }

    notifyListeners();
    await _persistProfile(
      dedupeKey: 'complete:$storageKey',
      kind: SyncActionKind.puzzleCompleted,
      summaryTr: isDaily
          ? 'Günün Bulmacası ($stars yıldız)'
          : 'Bulmaca tamamlandı ($stars yıldız)',
      coinDelta: coinsEarned,
      scoreDelta: completionBonusScore,
    );

    return CompletionReward(
      stars: stars,
      coinsEarned: coinsEarned,
      comboCoinsEarned: sessionComboCoins,
      scoreEarned: completionBonusScore + sessionComboScore,
      maxCombo: maxComboInSession,
      elapsedSeconds: finalState.elapsedSeconds,
      isFirstCompletion: !wasCompleted,
      newDailyStreak: streakAwarded,
      newlyUnlockedBackgrounds: newlyUnlocked,
    );
  }

  static int calculateStars({
    required int hintsUsed,
    required int mistakesCount,
  }) {
    if (hintsUsed == 0 && mistakesCount <= 1) return 3;
    if (hintsUsed <= 2) return 2;
    return 1;
  }

  Future<void> toggleSound(bool enabled) async {
    _profile = _profile.copyWith(soundEnabled: enabled);
    _syncFeedbackPrefs();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'prefs_feedback',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Ses / titreşim ayarı',
    );
  }

  Future<void> toggleKeySounds(bool enabled) async {
    _profile = _profile.copyWith(keySoundsEnabled: enabled);
    _syncFeedbackPrefs();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'prefs_feedback',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Ses / titreşim ayarı',
    );
  }

  /// Kaydırıcı sürüklenirken anlık uygular; kaydı [persist] true iken yapar.
  Future<void> setSoundVolume(double volume, {bool persist = true}) async {
    _profile = _profile.copyWith(soundVolume: volume.clamp(0.0, 1.0));
    _syncFeedbackPrefs();
    notifyListeners();
    if (!persist) return;
    await _persistProfile(
      dedupeKey: 'prefs_feedback',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Ses / titreşim ayarı',
    );
  }

  Future<void> toggleHaptics(bool enabled) async {
    _profile = _profile.copyWith(hapticsEnabled: enabled);
    _syncFeedbackPrefs();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'prefs_feedback',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Ses / titreşim ayarı',
    );
  }

  Future<void> toggleInstantWrongAlert(bool enabled) async {
    _profile = _profile.copyWith(instantWrongAlertEnabled: enabled);
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_gameplay',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Anında hata uyarısı açık' : 'Klasik gazete modu',
    );
  }

  Future<void> toggleShowTimer(bool enabled) async {
    _profile = _profile.copyWith(showTimerEnabled: enabled);
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_gameplay',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Kronometre açık' : 'Kronometre gizli',
    );
  }

  Future<void> toggleTurkishFKeyboard(bool useF) async {
    _profile = _profile.copyWith(useTurkishFKeyboard: useF);
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_keyboard',
      kind: SyncActionKind.settingsChanged,
      summaryTr: useF ? 'Türkçe F klavye' : 'Türkçe Q klavye',
    );
  }

  Future<void> updateDisplayName(String? rawName) async {
    final cleaned = rawName?.trim();
    _profile = (cleaned == null || cleaned.isEmpty)
        ? _profile.copyWith(clearDisplayName: true)
        : _profile.copyWith(displayName: cleaned);
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'profile_name',
      kind: SyncActionKind.settingsChanged,
      summaryTr: 'Oyuncu adı güncellendi',
    );
  }

  /// Çevrimdışı Mod açıldığında tüm otomatik bulut çağrıları durdurulur;
  /// ilerleme cihazda ve Senkronizasyon Sepeti'nde güvenle birikmeye devam eder.
  Future<void> toggleOfflineOnlyMode(bool enabled) async {
    _profile = _profile.copyWith(offlineOnlyMode: enabled);
    if (enabled) {
      _cloudPushTimer?.cancel();
      _connectivity.stopReconnectWatch();
    }
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_connectivity',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Çevrimdışı mod açıldı' : 'Çevrimiçi mod açıldı',
    );
    if (!enabled && _auth.isCloudAvailable) {
      unawaited(_refreshConnectivityAndInitialSync());
    }
  }

  /// Otomatik bulut yedeklemeyi açar veya kapatır (kapalıyken yalnızca manuel eşitlenir).
  Future<void> toggleAutoCloudSync(bool enabled) async {
    _profile = _profile.copyWith(autoCloudSyncEnabled: enabled);
    if (!enabled) {
      _cloudPushTimer?.cancel();
      _connectivity.stopReconnectWatch();
    }
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_connectivity',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Otomatik eşitleme açık' : 'Manuel eşitleme modu',
    );
    if (enabled && !offlineOnlyMode && _signedInUser != null && hasPendingSync) {
      unawaited(flushSyncBasket(silent: true));
    }
  }

  /// İnternet bağlıyken Firestore'daki canlı Günün Bulmacası kaynağını kullanır.
  Future<void> toggleLiveDaily(bool enabled) async {
    _profile = _profile.copyWith(liveDailyEnabled: enabled);
    _notifySafe();
    await _persistProfile(
      dedupeKey: 'prefs_daily_source',
      kind: SyncActionKind.settingsChanged,
      summaryTr: enabled ? 'Canlı günlük bulmaca açık' : 'Yerel günlük havuz',
    );
    if (enabled && !offlineOnlyMode && _auth.isCloudAvailable) {
      unawaited(_refreshLiveDailySilently());
    }
  }

  /// Kullanıcının isteğiyle internet bağlantısını ve canlı günün bulmacasını yeniler.
  Future<ActionOutcome> refreshConnectivityAndDaily() async {
    if (offlineOnlyMode) {
      return const ActionOutcome(
        success: false,
        message: 'Çevrimdışı moddasın.',
      );
    }
    final online = await _connectivity.checkOnline();
    if (_disposed) {
      return const ActionOutcome(success: false, message: 'Oturum kapandı.');
    }
    _isOnline = online;
    _notifySafe();
    if (!online) {
      return const ActionOutcome(
        success: false,
        message: 'İnternet yok. Paketleri internetsiz oynayabilirsin.',
      );
    }
    if (liveDailyEnabled && _auth.isCloudAvailable) {
      await _refreshLiveDailySilently();
    }
    if (_signedInUser != null && autoCloudSyncEnabled && hasPendingSync) {
      await flushSyncBasket(silent: true, forcePull: true);
    }
    final ready = todayDailyPuzzle != null;
    return ActionOutcome(
      success: ready,
      message: !ready
          ? 'Kayıtlı bulmaca yüklenemedi. İlerlemen korundu.'
          : isLiveDailyActive
              ? 'Günün bulmacası yüklendi.'
              : 'İnternet bağlantısı var.',
    );
  }

  Future<void> resetAllProgress() async {
    _profile = PlayerProfile(
      displayName: _profile.displayName,
      soundEnabled: _profile.soundEnabled,
      keySoundsEnabled: _profile.keySoundsEnabled,
      soundVolume: _profile.soundVolume,
      hapticsEnabled: _profile.hapticsEnabled,
      instantWrongAlertEnabled: _profile.instantWrongAlertEnabled,
      showTimerEnabled: _profile.showTimerEnabled,
      useTurkishFKeyboard: _profile.useTurkishFKeyboard,
      offlineOnlyMode: _profile.offlineOnlyMode,
      autoCloudSyncEnabled: _profile.autoCloudSyncEnabled,
      liveDailyEnabled: _profile.liveDailyEnabled,
      themeMode: _profile.themeMode,
      textSize: _profile.textSize,
      reminderEnabled: _profile.reminderEnabled,
      reminderHour: _profile.reminderHour,
      reminderMinute: _profile.reminderMinute,
      // Katılım açık kalmalı: sessizce kapanırsa herkese açık kayıtlar
      // silinmeden "kapalı" görünürdü. Kayıtları kapatma düğmesi siler.
      leaderboardOptIn: _profile.leaderboardOptIn,
    );
    // Misafirken yapılan sıfırlama yalnızca bu cihazı ilgilendirir. Sepet
    // önceki hesaba bağlı kalırsa tekrar girişte o hesabın yedeği silinirdi.
    if (!isSignedIn) _syncBasket = const SyncBasket();
    notifyListeners();
    await _persistProfile(
      dedupeKey: 'reset_all',
      kind: SyncActionKind.progressReset,
      summaryTr: 'Tüm ilerleme sıfırlandı',
      markExplicitReset: isSignedIn,
    );
  }

  void dismissCloudBackupBanner() {
    _backupBannerDismissed = true;
    notifyListeners();
  }

  Future<void> _persistProfile({
    required String dedupeKey,
    required SyncActionKind kind,
    required String summaryTr,
    int coinDelta = 0,
    int scoreDelta = 0,
    int letterTicketDelta = 0,
    int wordTicketDelta = 0,
    int checkTicketDelta = 0,
    bool markExplicitReset = false,
  }) async {
    _localMutationSeq++;
    _syncBasket = _syncBasket.record(
      dedupeKey: dedupeKey,
      kind: kind,
      summaryTr: summaryTr,
      activeUid: _signedInUser?.uid,
      coinDelta: coinDelta,
      scoreDelta: scoreDelta,
      letterTicketDelta: letterTicketDelta,
      wordTicketDelta: wordTicketDelta,
      checkTicketDelta: checkTicketDelta,
      markExplicitReset: markExplicitReset,
    );
    await Future.wait([
      _storage.saveProfile(_profile),
      _storage.saveSyncBasket(_syncBasket),
    ]);
    if (_disposed) return;
    _notifySafe();
    _scheduleCloudPush();
  }

  void _scheduleCloudPush() {
    final user = _signedInUser;
    if (_disposed ||
        user == null ||
        !_auth.isCloudAvailable ||
        offlineOnlyMode ||
        !autoCloudSyncEnabled) {
      return;
    }
    _cloudPushTimer?.cancel();
    _cloudPushTimer = Timer(cloudPushDebounce, () {
      if (!_disposed && !offlineOnlyMode && autoCloudSyncEnabled) {
        unawaited(flushSyncBasket(silent: true));
      }
    });
  }

  /// Senkronizasyon Sepeti'ni bulutla güvenli biçimde (Çek -> Birleştir -> Gönder -> Sepeti Boşalt)
  /// eşitler. Çevrimdışıysa veya sunucuya ulaşılamazsa sepeti ASLA silmez; bağlantı
  /// geri geldiğinde otomatik tekrar dener.
  Future<ActionOutcome> flushSyncBasket({
    bool silent = false,
    bool forcePull = false,
  }) async {
    if (offlineOnlyMode) {
      return const ActionOutcome(
        success: false,
        message:
            'Çevrimdışı moddasın, yedekleme yapılamıyor.',
      );
    }
    final user = _signedInUser;
    if (user == null) {
      return const ActionOutcome(
        success: false,
        message: 'Önce Google hesabını bağla.',
      );
    }
    if (!_auth.isCloudAvailable) {
      return const ActionOutcome(
        success: false,
        message: 'Yedekleme şu an kullanılamıyor.',
      );
    }
    if (!forcePull && !hasPendingSync && !_lastSyncFailed) {
      return const ActionOutcome(
        success: true,
        message: 'İlerlemen zaten yedekli.',
      );
    }
    if (_syncing) {
      return const ActionOutcome(
        success: false,
        message: 'Yedekleniyor...',
      );
    }

    _syncing = true;
    if (!silent) _notifySafe();
    try {
      final online = await _connectivity.checkOnline();
      if (_disposed) {
        return const ActionOutcome(success: false, message: 'Oturum kapandı.');
      }
      _isOnline = online;
      if (!online) {
        _lastSyncFailed = true;
        _connectivity.startReconnectWatch();
        return ActionOutcome(
          success: false,
          message: hasPendingSync
              ? 'İnternet yok. Değişikliklerin bağlanınca yedeklenecek.'
              : 'İnternet yok. Paketleri internetsiz oynayabilirsin.',
        );
      }

      final fetchResult = await _cloudSync.fetchProfileResult(user.uid);
      if (_disposed) {
        return const ActionOutcome(success: false, message: 'Oturum kapandı.');
      }
      if (!fetchResult.isReachable) {
        _lastSyncFailed = true;
        _connectivity.startReconnectWatch();
        return const ActionOutcome(
          success: false,
          message:
              'Sunucuya ulaşılamadı. Değişikliklerin daha sonra yedeklenecek.',
        );
      }

      if (fetchResult.status == CloudFetchStatus.found &&
          fetchResult.profile != null) {
        _profile = ProfileMerger.merge(
          local: _profile,
          cloud: fetchResult.profile!,
          basket: _syncBasket,
          activeUid: user.uid,
        );
        _syncFeedbackPrefs();
        await _storage.saveProfile(_profile);
      }

      final postMergeSeq = _localMutationSeq;
      final pushedBasket = _syncBasket;
      final pushed = await _cloudSync.pushProfile(user.uid, _profile);
      if (_disposed) {
        return const ActionOutcome(success: false, message: 'Oturum kapandı.');
      }
      if (!pushed) {
        _lastSyncFailed = true;
        _connectivity.startReconnectWatch();
        return const ActionOutcome(
          success: false,
          message:
              'Yedekleme yapılamadı. Daha sonra tekrar denenecek.',
        );
      }

      _lastSyncFailed = false;
      final syncedNow = DateTime.now();
      _lastCloudSync = syncedNow;
      if (_localMutationSeq == postMergeSeq) {
        _syncBasket = _syncBasket.clearedAfterSync(
          uid: user.uid,
          syncedAt: syncedNow,
        );
        await _storage.saveSyncBasket(_syncBasket);
        _connectivity.stopReconnectWatch();
      } else {
        // Gönderim sırasında yeni hamle yapıldı: gönderilen kısmı sepetten düş
        // (çift sayılmasın), kalan yeni hamleleri hemen yeniden planla.
        _syncBasket = _syncBasket.afterPartialSync(
          pushed: pushedBasket,
          uid: user.uid,
          syncedAt: syncedNow,
        );
        await _storage.saveSyncBasket(_syncBasket);
        _scheduleCloudPush();
      }

      if (!silent) {
        feedback.wordSolved();
      }
      return const ActionOutcome(
        success: true,
        message: 'İlerlemen yedeklendi.',
      );
    } finally {
      _syncing = false;
      _notifySafe();
    }
  }

  /// İsteğe bağlı Google ile Giriş + akıllı yerel–bulut ilerleme birleştirme.
  Future<ActionOutcome> signInWithGoogleAndSync() async {
    if (_authBusy) {
      return const ActionOutcome(
        success: false,
        message: 'Biraz bekle...',
      );
    }
    _authBusy = true;
    _notifySafe();
    try {
      if (offlineOnlyMode) {
        return const ActionOutcome(
          success: false,
          message:
              'Hesap bağlamak için internet gerekli.',
        );
      }
      if (_auth.isCloudAvailable) {
        final online = await _connectivity.checkOnline();
        if (_disposed) {
          return const ActionOutcome(success: false, message: 'Oturum kapandı.');
        }
        _isOnline = online;
        if (!online) {
          return const ActionOutcome(
            success: false,
            message:
                'Hesap bağlamak için internet gerekli. İlerlemen kaybolmaz, sonra bağlayabilirsin.',
          );
        }
      }

      final res = await _auth.signInWithGoogle();
      if (!res.success || res.user == null) {
        return ActionOutcome(
          success: false,
          message: res.message,
          cancelled: res.cancelled,
        );
      }

      _signedInUser = res.user;
      final fetchResult = await _cloudSync.fetchProfileResult(res.user!.uid);
      if (!fetchResult.isReachable) {
        _lastSyncFailed = true;
        _connectivity.startReconnectWatch();
        return const ActionOutcome(
          success: true,
          message:
              'Google hesabın bağlandı. İnternet gelince ilerlemen yedeklenecek.',
        );
      }

      final hasRemote = fetchResult.status == CloudFetchStatus.found &&
          fetchResult.profile != null;
      if (hasRemote) {
        _profile = ProfileMerger.merge(
          local: _profile,
          cloud: fetchResult.profile!,
          basket: _syncBasket,
          activeUid: res.user!.uid,
        );
        _syncFeedbackPrefs();
        await _storage.saveProfile(_profile);
      }

      final postMergeSeq = _localMutationSeq;
      final pushedBasket = _syncBasket;
      final pushed = await _cloudSync.pushProfile(res.user!.uid, _profile);
      if (pushed) {
        _lastSyncFailed = false;
        final syncedNow = DateTime.now();
        _lastCloudSync = syncedNow;
        if (_localMutationSeq == postMergeSeq) {
          _syncBasket = _syncBasket.clearedAfterSync(
            uid: res.user!.uid,
            syncedAt: syncedNow,
          );
          await _storage.saveSyncBasket(_syncBasket);
        } else {
          _syncBasket = _syncBasket.afterPartialSync(
            pushed: pushedBasket,
            uid: res.user!.uid,
            syncedAt: syncedNow,
          );
          await _storage.saveSyncBasket(_syncBasket);
          _scheduleCloudPush();
        }
        _connectivity.stopReconnectWatch();
      } else {
        _lastSyncFailed = true;
        _connectivity.startReconnectWatch();
      }

      feedback.wordSolved();
      return ActionOutcome(
        success: true,
        message: hasRemote
            ? 'Google hesabın bağlandı ve ilerlemen birleştirildi.'
            : 'Google hesabın bağlandı ve ilerlemen yedeklendi.',
      );
    } finally {
      _authBusy = false;
      _notifySafe();
    }
  }

  /// Manuel tek dokunuş bulut yedekleme (Sepeti hemen bulutla eşitler).
  Future<ActionOutcome> syncCloudNow() async {
    if (_authBusy) {
      return const ActionOutcome(
        success: false,
        message: 'İşlem devam ediyor...',
      );
    }
    return flushSyncBasket(silent: false, forcePull: true);
  }

  /// Hesaptan çıkış yapar; cihazdaki mevcut ilerleme ve sepet korunur (misafir olarak devam eder).
  Future<ActionOutcome> signOutAccount() => signOutGoogle();

  Future<ActionOutcome> signOutGoogle() async {
    _cloudPushTimer?.cancel();
    _connectivity.stopReconnectWatch();
    await _auth.signOut();
    _signedInUser = null;
    _lastCloudSync = null;
    _lastSyncFailed = false;
    if (_profile.leaderboardOptIn) {
      // Aynı cihazda başka hesap açılırsa otomatik sıralamaya girmesin.
      _profile = _profile.copyWith(leaderboardOptIn: false);
      await _storage.saveProfile(_profile);
    }
    notifyListeners();
    return const ActionOutcome(
      success: true,
      message:
          'Çıkış yapıldı. İlerlemen bu cihazda duruyor.',
    );
  }

  /// Google Play politikasına tam uyumlu kalıcı hesap ve bulut verisi silme.
  Future<ActionOutcome> deleteAccountAndCloudData() async {
    if (_authBusy) {
      return const ActionOutcome(
        success: false,
        message: 'İşlem devam ediyor...',
      );
    }
    _authBusy = true;
    notifyListeners();
    try {
      if (_auth.isCloudAvailable && _signedInUser != null) {
        final online = await _connectivity.checkOnline();
        _isOnline = online;
        if (!online) {
          return const ActionOutcome(
            success: false,
            message: 'Hesap ve bulut verilerini silmek için internet bağlantısı gerekli.',
          );
        }
      }

      _cloudPushTimer?.cancel();
      _connectivity.stopReconnectWatch();
      final uid = _signedInUser?.uid;
      if (uid != null) {
        // Hesap gittikten sonra bu kayıtlar artık silinemez; ikisi de
        // doğrulanmadan hesabı silme.
        final cleared = await _leaderboard.deleteAllFor(uid) &&
            await _cloudSync.deleteCloudProfile(uid);
        if (!cleared) {
          return const ActionOutcome(
            success: false,
            message:
                'Bulut verilerin silinemedi, hesabın duruyor. Bağlantını kontrol edip tekrar dene.',
          );
        }
      }
      final res = await _auth.deleteCurrentUser();
      if (!res.success) {
        // Silme iptal edildiyse veya başarısız olduysa bulut yedeğini geri yükle
        if (uid != null) {
          await _cloudSync.pushProfile(uid, _profile);
        }
        return ActionOutcome(success: false, message: res.message);
      }
      _signedInUser = null;
      _lastCloudSync = null;
      _lastSyncFailed = false;
      _syncBasket = const SyncBasket();
      _profile = PlayerProfile(
        themeMode: _profile.themeMode,
        textSize: _profile.textSize,
        soundEnabled: _profile.soundEnabled,
        keySoundsEnabled: _profile.keySoundsEnabled,
        soundVolume: _profile.soundVolume,
        hapticsEnabled: _profile.hapticsEnabled,
      );
      await _storage.clearAll();
      return const ActionOutcome(
        success: true,
        message: 'Hesabın, bulut yedeğin ve yerel verilerin kalıcı olarak silindi.',
      );
    } finally {
      _authBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cloudPushTimer?.cancel();
    _connectivitySub?.cancel();
    _connectivity.dispose();
    feedback.dispose();
    super.dispose();
  }
}
