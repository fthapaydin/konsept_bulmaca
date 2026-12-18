/// Çevrimdışı oynanan hamleleri ve ekonomi değişimlerini kalıcı olarak biriktiren
/// "Senkronizasyon Sepeti" (Offline-First Outbox) veri modelleri.
enum SyncActionKind {
  puzzleProgress,
  puzzleCompleted,
  wordCombo,
  sprintResult,
  dailyGift,
  missionClaimed,
  shopPurchase,
  unlockBackground,
  unlockMega,
  hintUsed,
  wordsLearned,
  wordFavorite,
  settingsChanged,
  progressReset,
}

enum SyncStatus {
  guestLocal,
  guestOffline,
  synced,
  syncing,
  pendingOnline,
  offlinePending,
  cloudNotConfigured,
}

class SyncBasketItem {
  const SyncBasketItem({
    required this.dedupeKey,
    required this.kind,
    required this.summaryTr,
    required this.updatedAtIso,
  });

  final String dedupeKey;
  final SyncActionKind kind;
  final String summaryTr;
  final String updatedAtIso;

  Map<String, dynamic> toJson() => {
        'dedupeKey': dedupeKey,
        'kind': kind.name,
        'summaryTr': summaryTr,
        'updatedAtIso': updatedAtIso,
      };

  factory SyncBasketItem.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? SyncActionKind.puzzleProgress.name;
    final kind = SyncActionKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => SyncActionKind.puzzleProgress,
    );
    return SyncBasketItem(
      dedupeKey: json['dedupeKey'] as String? ?? 'unknown',
      kind: kind,
      summaryTr: json['summaryTr'] as String? ?? 'İlerleme güncellemesi',
      updatedAtIso: json['updatedAtIso'] as String? ?? '',
    );
  }
}

/// Çevrimdışı biriken değişiklikleri, harcama/kazanç deltalarını ve son yedek
/// zamanını cihazda kalıcı olarak tutan senkronizasyon sepeti.
///
/// Aynı `dedupeKey`'e sahip aksiyonlar tek satırda birleştirilir (ör. aynı
/// bulmacada 40 harf girilmesi sepeti şişirmez), ancak tüm altın/puan/bilet
/// deltaları eksiksiz toplanır.
class SyncBasket {
  const SyncBasket({
    this.ownerUid,
    this.lastSyncedUid,
    this.lastSyncedAtIso,
    this.items = const [],
    this.coinDelta = 0,
    this.scoreDelta = 0,
    this.letterTicketDelta = 0,
    this.wordTicketDelta = 0,
    this.checkTicketDelta = 0,
    this.hasExplicitReset = false,
  });

  /// Bu sepetteki deltaların hangi Google hesabının son eşitlenmiş yedeğine
  /// göre biriktiğini gösterir (`null` ise misafir oturumunda birikmiştir).
  final String? ownerUid;
  final String? lastSyncedUid;
  final String? lastSyncedAtIso;
  final List<SyncBasketItem> items;

  /// Son bulut eşitlemesinden bu yana biriken net ekonomi değişimleri.
  /// Çevrimdışı harcama ve kazançları çoklu cihazda kayıpsız birleştirmek için kullanılır.
  final int coinDelta;
  final int scoreDelta;
  final int letterTicketDelta;
  final int wordTicketDelta;
  final int checkTicketDelta;

  /// Kullanıcı çevrimdışıyken bilerek "Tüm İlerlemeyi Sıfırla" yaptıysa true olur.
  final bool hasExplicitReset;

  bool get isEmpty => items.isEmpty && !hasExplicitReset;
  bool get hasPendingChanges => !isEmpty;
  int get pendingCount =>
      items.length + (hasExplicitReset && items.isEmpty ? 1 : 0);

  DateTime? get lastSyncedAt {
    if (lastSyncedAtIso == null || lastSyncedAtIso!.isEmpty) return null;
    return DateTime.tryParse(lastSyncedAtIso!);
  }

  /// Yeni bir çevrimdışı / yerel değişikliği sepete ekler veya mevcut anahtarı günceller.
  SyncBasket record({
    required String dedupeKey,
    required SyncActionKind kind,
    required String summaryTr,
    String? activeUid,
    int coinDelta = 0,
    int scoreDelta = 0,
    int letterTicketDelta = 0,
    int wordTicketDelta = 0,
    int checkTicketDelta = 0,
    bool markExplicitReset = false,
    DateTime? timestamp,
  }) {
    final nowIso = (timestamp ?? DateTime.now()).toIso8601String();
    final effectiveOwner = ownerUid ?? activeUid ?? lastSyncedUid;

    if (markExplicitReset) {
      return SyncBasket(
        ownerUid: effectiveOwner,
        lastSyncedUid: lastSyncedUid,
        lastSyncedAtIso: lastSyncedAtIso,
        items: [
          SyncBasketItem(
            dedupeKey: dedupeKey,
            kind: kind,
            summaryTr: summaryTr,
            updatedAtIso: nowIso,
          ),
        ],
        coinDelta: 0,
        scoreDelta: 0,
        letterTicketDelta: 0,
        wordTicketDelta: 0,
        checkTicketDelta: 0,
        hasExplicitReset: true,
      );
    }

    final updatedItems = List<SyncBasketItem>.from(items);
    final newItem = SyncBasketItem(
      dedupeKey: dedupeKey,
      kind: kind,
      summaryTr: summaryTr,
      updatedAtIso: nowIso,
    );
    final idx = updatedItems.indexWhere((e) => e.dedupeKey == dedupeKey);
    if (idx >= 0) {
      updatedItems[idx] = newItem;
    } else {
      updatedItems.add(newItem);
    }

    // Sepeti en güncel 40 özet kalemle sınırlı tut (deltalar her zaman eksiksiz kalır)
    const maxItems = 40;
    final trimmed = updatedItems.length > maxItems
        ? updatedItems.sublist(updatedItems.length - maxItems)
        : updatedItems;

    return SyncBasket(
      ownerUid: effectiveOwner,
      lastSyncedUid: lastSyncedUid,
      lastSyncedAtIso: lastSyncedAtIso,
      items: trimmed,
      coinDelta: this.coinDelta + coinDelta,
      scoreDelta: this.scoreDelta + scoreDelta,
      letterTicketDelta: this.letterTicketDelta + letterTicketDelta,
      wordTicketDelta: this.wordTicketDelta + wordTicketDelta,
      checkTicketDelta: this.checkTicketDelta + checkTicketDelta,
      hasExplicitReset: hasExplicitReset,
    );
  }

  /// Başarılı bulut eşitlemesi sonrasında sepeti temizler ve yeni tabanı işaretler.
  SyncBasket clearedAfterSync({
    required String uid,
    DateTime? syncedAt,
  }) {
    return SyncBasket(
      ownerUid: uid,
      lastSyncedUid: uid,
      lastSyncedAtIso: (syncedAt ?? DateTime.now()).toIso8601String(),
      items: const [],
      coinDelta: 0,
      scoreDelta: 0,
      letterTicketDelta: 0,
      wordTicketDelta: 0,
      checkTicketDelta: 0,
      hasExplicitReset: false,
    );
  }

  /// Gönderim sürerken yeni hamle kaydedildiyse sepet tamamen temizlenemez.
  /// Buluta giden profil [pushed] anındaki tüm deltaları zaten içerdiği için
  /// yalnızca o andan sonra eklenenler kalır; aksi halde bir sonraki
  /// birleştirmede aynı altın/puan ikinci kez eklenir.
  SyncBasket afterPartialSync({
    required SyncBasket pushed,
    required String uid,
    DateTime? syncedAt,
  }) {
    final syncedIso = (syncedAt ?? DateTime.now()).toIso8601String();
    if (hasExplicitReset && !pushed.hasExplicitReset) {
      // Gönderim sırasında sıfırlama yapıldı: sepet zaten yeniden kuruldu.
      return SyncBasket(
        ownerUid: uid,
        lastSyncedUid: uid,
        lastSyncedAtIso: syncedIso,
        items: items,
        hasExplicitReset: true,
      );
    }
    final pushedKeys = {
      for (final i in pushed.items) '${i.dedupeKey}|${i.updatedAtIso}',
    };
    return SyncBasket(
      ownerUid: uid,
      lastSyncedUid: uid,
      lastSyncedAtIso: syncedIso,
      items: [
        for (final i in items)
          if (!pushedKeys.contains('${i.dedupeKey}|${i.updatedAtIso}')) i,
      ],
      coinDelta: coinDelta - pushed.coinDelta,
      scoreDelta: scoreDelta - pushed.scoreDelta,
      letterTicketDelta: letterTicketDelta - pushed.letterTicketDelta,
      wordTicketDelta: wordTicketDelta - pushed.wordTicketDelta,
      checkTicketDelta: checkTicketDelta - pushed.checkTicketDelta,
    );
  }

  /// En güncel özet kalemleri ters kronolojik sırayla döndürür.
  List<SyncBasketItem> recentItems({int limit = 3}) {
    if (items.isEmpty) return const [];
    final reversed = items.reversed.toList();
    return reversed.take(limit).toList();
  }

  Map<String, dynamic> toJson() => {
        'ownerUid': ownerUid,
        'lastSyncedUid': lastSyncedUid,
        'lastSyncedAtIso': lastSyncedAtIso,
        'items': items.map((e) => e.toJson()).toList(),
        'coinDelta': coinDelta,
        'scoreDelta': scoreDelta,
        'letterTicketDelta': letterTicketDelta,
        'wordTicketDelta': wordTicketDelta,
        'checkTicketDelta': checkTicketDelta,
        'hasExplicitReset': hasExplicitReset,
      };

  factory SyncBasket.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return SyncBasket(
      ownerUid: json['ownerUid'] as String?,
      lastSyncedUid: json['lastSyncedUid'] as String?,
      lastSyncedAtIso: json['lastSyncedAtIso'] as String?,
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(SyncBasketItem.fromJson)
          .toList(),
      coinDelta: json['coinDelta'] as int? ?? 0,
      scoreDelta: json['scoreDelta'] as int? ?? 0,
      letterTicketDelta: json['letterTicketDelta'] as int? ?? 0,
      wordTicketDelta: json['wordTicketDelta'] as int? ?? 0,
      checkTicketDelta: json['checkTicketDelta'] as int? ?? 0,
      hasExplicitReset: json['hasExplicitReset'] as bool? ?? false,
    );
  }
}
