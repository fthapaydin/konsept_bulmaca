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

/// Cloud Firestore üzerinde kullanıcı profilini (`users/{uid}`) yedekleyen servis.
abstract class CloudSyncService {
  Future<CloudFetchResult> fetchProfileResult(String uid);
  Future<bool> pushProfile(String uid, PlayerProfile profile);
  Future<void> deleteCloudProfile(String uid);
}

class FirestoreCloudSyncService implements CloudSyncService {
  static const String _collection = 'users';
  static const Duration _timeout = Duration(seconds: 6);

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
            SetOptions(merge: true),
          )
          .timeout(_timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> deleteCloudProfile(String uid) async {
    try {
      await _doc(uid).delete().timeout(_timeout);
    } catch (_) {
      // Belge zaten yoksa veya çevrimdışıysa hesap silmeyi bloklama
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
  Future<void> deleteCloudProfile(String uid) async {}
}
