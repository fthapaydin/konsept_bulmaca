import 'package:in_app_review/in_app_review.dart';

/// Google Play'in uygulama içi puan penceresi.
///
/// Pencerenin gerçekten görünüp görünmediğini Play söylemez; kotası dolan
/// oyuncuya hiç göstermeyebilir. Bu yüzden bir düğmeye bağlanmaz.
abstract class StoreReviewService {
  /// Pencere istenebiliyor mu (internet ve Play Store var mı)?
  Future<bool> isAvailable();

  Future<void> request();
}

class PlayStoreReviewService implements StoreReviewService {
  const PlayStoreReviewService();

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> request() => InAppReview.instance.requestReview();
}
