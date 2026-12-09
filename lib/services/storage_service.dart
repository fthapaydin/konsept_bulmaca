import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/sync_basket.dart';
import '../models/puzzle_models.dart';

class StorageService {
  static const String _profileKey = 'konsept_bulmaca_profile_v1';
  static const String _syncBasketKey = 'konsept_bulmaca_sync_basket_v1';
  static const String _cachedLiveDailyKey = 'konsept_bulmaca_live_daily_v1';
  static const String _corruptProfileBackupKey =
      'konsept_bulmaca_profile_corrupt_backup';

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

  Future<void> saveProfile(PlayerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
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

  /// Firestore'dan indirilen bugüne özel canlı günlük bulmacayı çevrimdışı
  /// oynamak üzere cihaz önbelleğinde saklar.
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
    await prefs.remove(_syncBasketKey);
    await prefs.remove(_cachedLiveDailyKey);
    await prefs.remove(_corruptProfileBackupKey);
  }
}
