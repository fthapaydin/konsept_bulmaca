import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/brand/brand_config.dart';
import '../models/puzzle_models.dart';

enum CloudFetchStatus { found, notFound, offlineOrError }

class CloudFetchResult {
  const CloudFetchResult({
    required this.status,
    this.profile,
    this.errorMessage,
  });

  final CloudFetchStatus status;
  final PlayerProfile? profile;
  final String? errorMessage;

  bool get isReachable => status != CloudFetchStatus.offlineOrError;
}

/// Cloud Firestore üzerinde kullanıcı profilini (`users/{uid}`) yedekleyen
/// ve isteğe bağlı canlı Günün Bulmacası (`daily_puzzles/{YYYY-MM-DD}`) çeken servis.
abstract class CloudSyncService {
  Future<CloudFetchResult> fetchProfileResult(String uid);
  Future<bool> pushProfile(String uid, PlayerProfile profile);

  /// Yedek silindiyse (ya da zaten yoksa) true.
  Future<bool> deleteCloudProfile(String uid);

  /// Firestore `daily_puzzles/{dateKey}` belgesinde o güne özel canlı bulmaca varsa
  /// ham JSON olarak döndürür; yoksa veya çevrimdışıysa `null` döner.
  Future<Map<String, dynamic>?> fetchLiveDailyPuzzleJson(String dateKey);

  /// Firestore `daily_puzzles` koleksiyonundan `upToDateKey` tarihine kadar
  /// yayınlanmış günlük bulmacaları en yeniden eskiye döndürür (çevrimdışıysa `null`).
  Future<Map<String, Map<String, dynamic>>?> fetchDailyArchiveJson({
    required String upToDateKey,
    int limit = 31,
  });
}

class FirestoreCloudSyncService implements CloudSyncService {
  static const String _collection = 'users';
  static const String _dailyCollection = 'daily_puzzles';
  static const Duration _timeout = Duration(seconds: 6);
  static const Duration _dailyTimeout = Duration(seconds: 4);

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection(_collection).doc(uid);

  @override
  Future<CloudFetchResult> fetchProfileResult(String uid) async {
    try {
      final snap = await _doc(uid)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      if (!snap.exists) {
        return const CloudFetchResult(status: CloudFetchStatus.notFound);
      }
      final data = snap.data();
      if (data == null) {
        return const CloudFetchResult(status: CloudFetchStatus.notFound);
      }
      final rawProfile = data['profile'];
      if (rawProfile is Map<String, dynamic>) {
        return CloudFetchResult(
          status: CloudFetchStatus.found,
          profile: PlayerProfile.fromJson(rawProfile),
        );
      }
      return const CloudFetchResult(status: CloudFetchStatus.notFound);
    } catch (e) {
      return CloudFetchResult(
        status: CloudFetchStatus.offlineOrError,
        errorMessage: e.toString(),
      );
    }
  }

  @override
  Future<bool> pushProfile(String uid, PlayerProfile profile) async {
    try {
      await _doc(uid)
          .set(
            {
              'profile': profile.toJson(),
              'appVersion': BrandConfig.versionLabel,
              'packageId': BrandConfig.androidPackageId,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            // `profile` alanı her seferinde bütün olarak yazılır. `merge: true`
            // iç içe haritaları anahtar anahtar birleştirdiği için yerelde
            // silinen harfler/kelimeler bulutta kalıp geri geliyordu.
            SetOptions(
              mergeFields: const [
                'profile',
                'appVersion',
                'packageId',
                'updatedAt',
              ],
            ),
          )
          .timeout(_timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteCloudProfile(String uid) async {
    try {
      await _doc(uid).delete().timeout(_timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>?> fetchLiveDailyPuzzleJson(String dateKey) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection(_dailyCollection)
          .doc(dateKey)
          .get(const GetOptions(source: Source.server))
          .timeout(_dailyTimeout);
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;
      final raw = data['puzzle'];
      if (raw is Map<String, dynamic>) {
        return raw;
      }
      if (data.containsKey('rows') && data.containsKey('entries')) {
        return data;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, Map<String, dynamic>>?> fetchDailyArchiveJson({
    required String upToDateKey,
    int limit = 31,
  }) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection(_dailyCollection)
          .where('dateKey', isLessThanOrEqualTo: upToDateKey)
          .orderBy('dateKey', descending: true)
          .limit(limit)
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      final out = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        final data = doc.data();
        final dateKey = (data['dateKey'] as String?) ?? doc.id;
        final raw = data['puzzle'];
        if (raw is Map<String, dynamic>) {
          out[dateKey] = raw;
        } else if (data.containsKey('rows') && data.containsKey('entries')) {
          out[dateKey] = data;
        }
      }
      return out;
    } catch (_) {
      return null;
    }
  }
}

class NoOpCloudSyncService implements CloudSyncService {
  const NoOpCloudSyncService();

  @override
  Future<CloudFetchResult> fetchProfileResult(String uid) async =>
      const CloudFetchResult(status: CloudFetchStatus.offlineOrError);

  @override
  Future<bool> pushProfile(String uid, PlayerProfile profile) async => false;

  @override
  Future<bool> deleteCloudProfile(String uid) async => true;

  @override
  Future<Map<String, dynamic>?> fetchLiveDailyPuzzleJson(String dateKey) async =>
      null;

  @override
  Future<Map<String, Map<String, dynamic>>?> fetchDailyArchiveJson({
    required String upToDateKey,
    int limit = 31,
  }) async =>
      null;
}

class DailyArchiveEntry {
  const DailyArchiveEntry({
    required this.dateKey,
    required this.puzzle,
    required this.isFromCloud,
  });

  final String dateKey;
  final CrosswordPuzzle puzzle;
  final bool isFromCloud;
}
