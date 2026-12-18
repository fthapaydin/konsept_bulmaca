import 'dart:math' as math;

import '../../models/puzzle_models.dart';
import 'notebook_models.dart';
import 'sync_basket.dart';

/// Yerel misafir/çevrimdışı ilerlemesi ile Google hesabındaki bulut ilerlemesini
/// hiçbir kazanımı kaybetmeden akıllıca birleştirir:
///
/// 1) Aynı hesap (`activeUid == basket.ownerUid`) çevrimdışı oynayıp tekrar
///    bağlandığında: sepette biriken net altın/puan/bilet deltaları bulutun
///    güncel bakiyesine eklenir (çoklu cihazda kazançlar toplanır, çevrimdışı
///    harcamalar tutarlı işlenir).
/// 2) İlk kez misafir oturumundan hesaba bağlanıldığında (`ownerUid != activeUid`):
///    tüm çözülen bölümler, yıldızlar, temalar ve sözlük kelimeleri birleştirilir,
///    bakiye ve rekorlarda yüksek olan korunur.
class ProfileMerger {
  const ProfileMerger._();

  static PlayerProfile merge({
    required PlayerProfile local,
    required PlayerProfile cloud,
    SyncBasket? basket,
    String? activeUid,
  }) {
    final isSameAccountBaseline = activeUid != null &&
        basket != null &&
        basket.ownerUid == activeUid;

    // Kullanıcı çevrimdışıyken açıkça "Tüm İlerlemeyi Sıfırla" dediyse eski bulutu geri diriltme
    if (isSameAccountBaseline && basket.hasExplicitReset) {
      return local;
    }

    final mergedDailyDates = <String>{
      ...local.completedDailyDates,
      ...cloud.completedDailyDates,
    };

    final mergedBgs = <String>{
      ...local.unlockedBackgroundIds,
      ...cloud.unlockedBackgroundIds,
    };

    final mergedMegas = <String>{
      ...local.unlockedMegaIds,
      ...cloud.unlockedMegaIds,
    };

    final mergedUnlockedLevels = <String>{
      ...local.unlockedLevelIds,
      ...cloud.unlockedLevelIds,
    };

    final mergedMissions = <String>{
      ...local.claimedMissionIds,
      ...cloud.claimedMissionIds,
    };

    // İngilizce Kelime Defteri birleşimi (çözülme sayısı max, favori OR)
    final mergedWords = Map<String, LearnedWord>.from(cloud.learnedEnglishWords);
    for (final entry in local.learnedEnglishWords.entries) {
      final existing = mergedWords[entry.key];
      if (existing == null) {
        mergedWords[entry.key] = entry.value;
      } else {
        mergedWords[entry.key] = existing.copyWith(
          timesSolved: math.max(existing.timesSolved, entry.value.timesSolved),
          isFavorite: existing.isFavorite || entry.value.isFavorite,
        );
      }
    }

    // Bulmaca durumları birleşimi
    final mergedPuzzles = Map<String, PuzzleSaveState>.from(cloud.puzzleStates);
    for (final entry in local.puzzleStates.entries) {
      final existing = mergedPuzzles[entry.key];
      if (existing == null) {
        mergedPuzzles[entry.key] = entry.value;
      } else {
        mergedPuzzles[entry.key] = _mergePuzzleState(entry.value, existing);
      }
    }

    final int mergedCoins;
    final int mergedScore;
    final int mergedLetterTickets;
    final int mergedWordTickets;
    final int mergedCheckTickets;

    if (isSameAccountBaseline) {
      // Aynı hesaba ait çevrimdışı sepet deltalarını buluta eksiksiz uygula
      mergedCoins = math.max(0, cloud.coins + basket.coinDelta);
      mergedScore = math.max(0, cloud.score + basket.scoreDelta);
      mergedLetterTickets =
          math.max(0, cloud.letterHintTickets + basket.letterTicketDelta);
      mergedWordTickets =
          math.max(0, cloud.wordHintTickets + basket.wordTicketDelta);
      mergedCheckTickets =
          math.max(0, cloud.checkHintTickets + basket.checkTicketDelta);
    } else {
      mergedCoins = math.max(local.coins, cloud.coins);
      mergedScore = math.max(local.score, cloud.score);
      mergedLetterTickets =
          math.max(local.letterHintTickets, cloud.letterHintTickets);
      mergedWordTickets =
          math.max(local.wordHintTickets, cloud.wordHintTickets);
      mergedCheckTickets =
          math.max(local.checkHintTickets, cloud.checkHintTickets);
    }

    return PlayerProfile(
      displayName: (local.displayName != null && local.displayName!.trim().isNotEmpty)
          ? local.displayName
          : cloud.displayName,
      coins: mergedCoins,
      score: mergedScore,
      bestCombo: math.max(local.bestCombo, cloud.bestCombo),
      bestSprintScore: math.max(local.bestSprintScore, cloud.bestSprintScore),
      bestSprintPuzzles:
          math.max(local.bestSprintPuzzles, cloud.bestSprintPuzzles),
      letterHintTickets: mergedLetterTickets,
      wordHintTickets: mergedWordTickets,
      checkHintTickets: mergedCheckTickets,
      // Seri, en son günlük çözülen taraftan alınır; büyük olanı almak
      // kırılmış bir seriyi buluttan geri diriltiyordu.
      dailyStreak: _byLaterDate(
        local.lastDailyDate,
        cloud.lastDailyDate,
        local.dailyStreak,
        cloud.dailyStreak,
      ),
      // Kalkan sayısı en son kalkan kullanılan taraftan alınır; aksi halde
      // harcanan kalkan bir sonraki birleştirmede geri gelir.
      streakFreezeCount: _byLaterDate(
        local.lastStreakFreezeDate,
        cloud.lastStreakFreezeDate,
        local.streakFreezeCount,
        cloud.streakFreezeCount,
      ),
      lastStreakFreezeDate: _latestIsoDate(
        local.lastStreakFreezeDate,
        cloud.lastStreakFreezeDate,
      ),
      lastDailyDate: _latestIsoDate(local.lastDailyDate, cloud.lastDailyDate),
      lastDailyGiftDate:
          _latestIsoDate(local.lastDailyGiftDate, cloud.lastDailyGiftDate),
      completedDailyDates: mergedDailyDates,
      // Aktif cihazın ses/titreşim/oyun/tema ve bağlantı tercihleri korunur
      soundEnabled: local.soundEnabled,
      keySoundsEnabled: local.keySoundsEnabled,
      soundVolume: local.soundVolume,
      hapticsEnabled: local.hapticsEnabled,
      instantWrongAlertEnabled: local.instantWrongAlertEnabled,
      showTimerEnabled: local.showTimerEnabled,
      useTurkishFKeyboard: local.useTurkishFKeyboard,
      offlineOnlyMode: local.offlineOnlyMode,
      autoCloudSyncEnabled: local.autoCloudSyncEnabled,
      liveDailyEnabled: local.liveDailyEnabled,
      themeMode: local.themeMode,
      textSize: local.textSize,
      reminderEnabled: local.reminderEnabled,
      reminderHour: local.reminderHour,
      reminderMinute: local.reminderMinute,
      leaderboardOptIn: local.leaderboardOptIn,
      selectedBackgroundId: local.selectedBackgroundId,
      unlockedBackgroundIds: mergedBgs,
      unlockedMegaIds: mergedMegas,
      unlockedLevelIds: mergedUnlockedLevels,
      claimedMissionIds: mergedMissions,
      learnedEnglishWords: mergedWords,
      puzzleStates: mergedPuzzles,
    );
  }

  static PuzzleSaveState _mergePuzzleState(
    PuzzleSaveState a,
    PuzzleSaveState b,
  ) {
    final completed = a.completed || b.completed;
    final stars = math.max(a.stars, b.stars);

    int? bestTime;
    if (a.bestTimeSeconds != null && b.bestTimeSeconds != null) {
      bestTime = math.min(a.bestTimeSeconds!, b.bestTimeSeconds!);
    } else {
      bestTime = a.bestTimeSeconds ?? b.bestTimeSeconds;
    }

    if (completed) {
      final preferred = a.completed ? a : b;
      return preferred.copyWith(
        completed: true,
        stars: stars,
        bestTimeSeconds: bestTime,
      );
    }

    // İkisi de devam ediyorsa daha çok harf girilmiş tahtayı koru
    return a.letters.length >= b.letters.length ? a : b;
  }

  /// Tarihleri farklıysa daha yeni tarihli tarafın değerini, eşitse büyüğünü verir.
  static int _byLaterDate(
    String? localDate,
    String? cloudDate,
    int localValue,
    int cloudValue,
  ) {
    final l = localDate ?? '';
    final c = cloudDate ?? '';
    final cmp = l.compareTo(c);
    if (cmp > 0) return localValue;
    if (cmp < 0) return cloudValue;
    return math.max(localValue, cloudValue);
  }

  static String? _latestIsoDate(String? a, String? b) {
    if (a == null || a.isEmpty) return b;
    if (b == null || b.isEmpty) return a;
    return a.compareTo(b) >= 0 ? a : b;
  }
}
