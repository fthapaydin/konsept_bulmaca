import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/sync_basket.dart';
import '../models/puzzle_models.dart';

/// Bu telefonda hangi tek seferlik ekranların gösterildiği.
class LaunchRecord {
  const LaunchRecord({
    required this.introSeen,
    required this.lastSeenBuild,
  });

  final bool introSeen;

  /// Yeniliklerini gördüğü son sürüm. Bu kaydı tutmayan eski bir sürümden
  /// güncelleyen oyuncuda 0'dır.
  final int lastSeenBuild;
}

class StorageService {
  static const String _profileKey = 'konsept_bulmaca_profile_v1';
  static const String _syncBasketKey = 'konsept_bulmaca_sync_basket_v1';
  static const String _cachedLiveDailyKey = 'konsept_bulmaca_live_daily_v1';
  static const String _corruptProfileBackupKey =
      'konsept_bulmaca_profile_corrupt_backup';

  static const String _pendingLeaderboardDeleteKey =
      'konsept_bulmaca_pending_leaderboard_delete_v1';

  /// Tek seferlik ekranların kaydı. İlerlemeden ayrı durur: sıfırlama, hesap
  /// silme ve bulut yedeği bunlara dokunmaz.
  static const String introSeenKey = 'konsept_bulmaca_intro_seen_v1';
  static const String lastSeenBuildKey = 'konsept_bulmaca_last_seen_build_v1';

  /// Play puan penceresi bu telefonda istendi mi. O da ilerlemeden ayrıdır.
  static const String reviewAskedKey = 'konsept_bulmaca_review_asked_v1';

  PlayerProfile? _queuedProfile;
  Future<void>? _profileWriter;

  Future<PlayerProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) {
      return const PlayerProfile();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return PlayerProfile.fromJson(decoded);
    } catch (_) {
      // Okunamayan kaydı silmeden önce yedekle: bir sonraki kayıt bozuk
      // profilin üzerine yazacağı için oyuncunun ilerlemesi kurtarılabilsin.
      await prefs.setString(_corruptProfileBackupKey, raw);
      return const PlayerProfile();
    }
  }

  /// Hızlı yazarken her harf ayrı bir kayıt ister. Yazma sürerken gelen
  /// istekler tek kayıtta birleşir; son hâl her zaman diske iner ve dönen
  /// Future o kayıt bitince tamamlanır.
  Future<void> saveProfile(PlayerProfile profile) {
    _queuedProfile = profile;
    return _profileWriter ??= _writeQueuedProfiles();
  }

  Future<void> _writeQueuedProfiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      while (_queuedProfile != null) {
        final profile = _queuedProfile!;
        _queuedProfile = null;
        await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
      }
    } finally {
      _profileWriter = null;
    }
  }

  /// Kaydı olmayan ama oyun profili bulunan oyuncu eski bir sürümden
  /// güncelliyordur: tanıtımı görmüş sayılır, yenilikleri görür. Karar ilk
  /// açılışta yazılır; turda tema seçmek profil oluşturur ama yeni oyuncuyu
  /// eski oyuncuya çevirmez.
  Future<LaunchRecord> loadLaunchRecord() async {
    final prefs = await SharedPreferences.getInstance();
    var introSeen = prefs.getBool(introSeenKey);
    if (introSeen == null) {
      introSeen = prefs.containsKey(_profileKey);
      await prefs.setBool(introSeenKey, introSeen);
    }
    return LaunchRecord(
      introSeen: introSeen,
      lastSeenBuild: prefs.getInt(lastSeenBuildKey) ?? 0,
    );
  }

  Future<void> saveLaunchRecord(LaunchRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(introSeenKey, record.introSeen);
    await prefs.setInt(lastSeenBuildKey, record.lastSeenBuild);
  }

  Future<bool> loadReviewAsked() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(reviewAskedKey) ?? false;
  }

  Future<void> saveReviewAsked() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(reviewAskedKey, true);
  }

  /// Sıralama kayıtları silinmeyi bekleyen hesap (yoksa null).
  Future<String?> loadPendingLeaderboardDelete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pendingLeaderboardDeleteKey);
  }

  Future<void> savePendingLeaderboardDelete(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    if (uid == null) {
      await prefs.remove(_pendingLeaderboardDeleteKey);
    } else {
      await prefs.setString(_pendingLeaderboardDeleteKey, uid);
    }
  }

  Future<SyncBasket> loadSyncBasket() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_syncBasketKey);
    if (raw == null || raw.isEmpty) {
      return const SyncBasket();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return SyncBasket.fromJson(decoded);
    } catch (_) {
      return const SyncBasket();
    }
  }

  Future<void> saveSyncBasket(SyncBasket basket) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_syncBasketKey, jsonEncode(basket.toJson()));
  }

  /// Önbellekteki canlı bulmacayı yalnızca istenen güne aitse okur.
  Future<CrosswordPuzzle?> loadCachedLiveDaily(String dateKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedLiveDailyKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['dateKey'] != dateKey) return null;
      final puzzleJson = decoded['puzzle'] as Map<String, dynamic>?;
      if (puzzleJson == null) return null;
      return CrosswordPuzzle.fromJson(puzzleJson);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedLiveDaily(
    String dateKey,
    Map<String, dynamic> puzzleJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cachedLiveDailyKey,
      jsonEncode({'dateKey': dateKey, 'puzzle': puzzleJson}),
    );
  }

  Future<void> clearAll() async {
    // Süren kayıt silinen profili geri yazmasın.
    _queuedProfile = null;
    await _profileWriter;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
    await prefs.remove(_syncBasketKey);
    await prefs.remove(_cachedLiveDailyKey);
    await prefs.remove(_corruptProfileBackupKey);
    await prefs.remove(_pendingLeaderboardDeleteKey);
  }
}
