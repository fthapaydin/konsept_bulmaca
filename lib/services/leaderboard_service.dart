import 'package:cloud_firestore/cloud_firestore.dart';

/// Günün Bulmacası liderlik tablosundaki tek bir satır.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.name,
    required this.seconds,
    required this.stars,
  });

  final String uid;
  final String name;
  final int seconds;
  final int stars;
}

/// Günün Bulmacası'nı en hızlı çözenler.
///
/// Firestore yapısı: `daily_scores/{boardId}/entries/{uid}`.
/// `boardId` = `YYYY-MM-DD_<puzzleId>`; böylece canlı bulut bulmacasını
/// oynayanlarla yerel bulmacayı oynayanlar aynı listede karışmaz.
/// Her oyuncu bir bulmacaya yalnızca bir kez (ilk çözümüyle) yazabilir.
abstract class LeaderboardService {
  static String boardIdFor(String dateKey, String puzzleId) =>
      '${dateKey}_$puzzleId';

  Future<bool> submit({
    required String boardId,
    required String uid,
    required String name,
    required int seconds,
    required int stars,
  });

  /// En hızlıdan yavaşa; çevrimdışı/hata durumunda `null`.
  Future<List<LeaderboardEntry>?> fetchTop(String boardId, {int limit = 50});

  /// Oyuncunun tüm liderlik kayıtlarını siler (katılımı kapatma / hesap silme).
  /// Hepsi silindiyse (ya da hiç yoksa) true.
  Future<bool> deleteAllFor(String uid);
}

class NoOpLeaderboardService implements LeaderboardService {
  const NoOpLeaderboardService();

  @override
  Future<bool> submit({
    required String boardId,
    required String uid,
    required String name,
    required int seconds,
    required int stars,
  }) async =>
      false;

  @override
  Future<List<LeaderboardEntry>?> fetchTop(String boardId, {int limit = 50}) async =>
      null;

  @override
  Future<bool> deleteAllFor(String uid) async => true;
}

class FirestoreLeaderboardService implements LeaderboardService {
  const FirestoreLeaderboardService();

  static const String _collection = 'daily_scores';
  static const String _entries = 'entries';
  static const Duration _timeout = Duration(seconds: 6);

  CollectionReference<Map<String, dynamic>> _board(String boardId) =>
      FirebaseFirestore.instance
          .collection(_collection)
          .doc(boardId)
          .collection(_entries);

  @override
  Future<bool> submit({
    required String boardId,
    required String uid,
    required String name,
    required int seconds,
    required int stars,
  }) async {
    try {
      await _board(boardId).doc(uid).set({
        'uid': uid,
        'name': name,
        'seconds': seconds,
        'stars': stars,
        'submittedAt': FieldValue.serverTimestamp(),
      }).timeout(_timeout);
      return true;
    } catch (_) {
      // Zaten kaydı varsa (kurallar güncellemeye izin vermez) ya da
      // çevrimdışıysa sessizce geç.
      return false;
    }
  }

  @override
  Future<List<LeaderboardEntry>?> fetchTop(String boardId, {int limit = 50}) async {
    try {
      final snap = await _board(boardId)
          .orderBy('seconds')
          .limit(limit)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      return [
        for (final doc in snap.docs)
          LeaderboardEntry(
            uid: doc.id,
            name: (doc.data()['name'] as String?) ?? 'Oyuncu',
            seconds: (doc.data()['seconds'] as num?)?.toInt() ?? 0,
            stars: (doc.data()['stars'] as num?)?.toInt() ?? 0,
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> deleteAllFor(String uid) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collectionGroup(_entries)
          .where('uid', isEqualTo: uid)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      for (final doc in snap.docs) {
        await doc.reference.delete().timeout(_timeout);
      }
      return true;
    } on FirebaseException catch (e) {
      // Sıralama kuralları sunucuya hiç yüklenmediyse kayıt da yazılamamıştır;
      // bu durumda hesap silme engellenmez.
      return e.code == 'permission-denied';
    } catch (_) {
      return false;
    }
  }
}
