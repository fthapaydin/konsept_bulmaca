import 'package:material_ui/material_ui.dart';

/// Merkezi marka ve modül yapılandırması.
/// Yeni oyun modları veya marka güncellemeleri tek bir dosyadan yönetilir.
class BrandConfig {
  const BrandConfig._();

  static const String appName = 'Kareli';
  static const String shortName = 'Kareli';
  static const String versionLabel = 'v1.0.7';

  /// `pubspec.yaml` sürümündeki `+` işaretinden sonraki sayı. Yenilikler
  /// ekranı buna bakar (bkz. `core/releases/release_notes.dart`).
  static const int buildNumber = 8;
  static const String developerName = 'FatalSoft Inc.';
  static const String contactEmail = 'fatalsoft.inc@gmail.com';
  static const String androidPackageId = 'fatalsoft.kbulmaca';
  static const String iconAssetPath = 'assets/branding/kareli_icon.png';
  static const String privacyPolicyUrl =
      'https://fthapaydin.github.io/konsept_bulmaca/privacy-policy.html';
  static const String deleteAccountUrl =
      'https://fthapaydin.github.io/konsept_bulmaca/delete-account.html';

  static const Color newsprintPaper = Color(0xFFF3EEE2);
  static const Color newsprintInk = Color(0xFF141210);
  static const Color primaryAmber = Color(0xFFA85513);
  static const Color warmPaper = Color(0xFFF6F2EA);
}
