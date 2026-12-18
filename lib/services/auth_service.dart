import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Giriş yapmış kullanıcının sade profil özeti.
class AuthUserInfo {
  const AuthUserInfo({
    required this.uid,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  final String uid;
  final String? displayName;
  final String? email;
  final String? photoUrl;

  String get label {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    if (email != null && email!.trim().isNotEmpty) {
      return email!.trim();
    }
    return 'Google Oyuncusu';
  }

  String get initials {
    final source = label.trim();
    if (source.isEmpty) return 'G';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return source[0].toUpperCase();
  }
}

class AuthResult {
  const AuthResult({
    required this.success,
    required this.message,
    this.user,
    this.cancelled = false,
  });

  final bool success;
  final String message;
  final AuthUserInfo? user;
  final bool cancelled;
}

/// İsteğe bağlı Google ile Giriş + Hesap Silme soyutlaması.
/// İlk açılışı asla kilitlemez; misafir modunu 1. sınıf destekler.
abstract class AuthService {
  bool get isCloudAvailable;
  AuthUserInfo? get currentUser;

  Future<void> initialize();
  Future<AuthResult> signInWithGoogle();
  Future<void> signOut();
  Future<AuthResult> deleteCurrentUser();
}

/// Firebase Auth + Google Sign-In v7 gerçek implementasyonu.
/// google-services.json henüz eklenmemişse çökmeden çevrimdışı misafir modunda kalır.
class FirebaseGoogleAuthService implements AuthService {
  bool _cloudAvailable = false;
  bool _googleInitialized = false;

  @override
  bool get isCloudAvailable => _cloudAvailable;

  @override
  AuthUserInfo? get currentUser {
    if (!_cloudAvailable) return null;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      return AuthUserInfo(
        uid: user.uid,
        displayName: user.displayName,
        email: user.email,
        photoUrl: user.photoURL,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _cloudAvailable = true;
    } catch (e, st) {
      // google-services.json eklenmediyse veya test ortamındaysa güvenle misafir moduna düş
      debugPrint('Firebase.initializeApp atlandı: $e\n$st');
      _cloudAvailable = false;
    }
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }

  String _googleSignInErrorMessage(GoogleSignInException e) {
    final desc = (e.description ?? '').toLowerCase();
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return 'Google girişi iptal edildi.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Google girişi yarıda kesildi. Tekrar dene.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Google giriş penceresi açılamadı. Tekrar dene.';
      case GoogleSignInExceptionCode.clientConfigurationError:
        return 'Google girişi yapılandırma hatası. Güncel sürümü kontrol et.';
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google Play Hizmetleri güncel değil veya cihazda kullanılamıyor.';
      case GoogleSignInExceptionCode.unknownError:
        if (desc.contains('no credential')) {
          return 'Cihazda kullanılabilir Google hesabı bulunamadı veya uygulama imzası doğrulanamadı.';
        }
        return 'Google girişi tamamlanamadı. İnternetini ve Google hesabını kontrol edip tekrar dene.';
      default:
        return 'Google girişi başarısız oldu (${e.code.name}).';
    }
  }

  String _firebaseAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'network-request-failed':
        return 'İnternet bağlantısı kurulamadı. Bağlantını kontrol edip tekrar dene.';
      case 'operation-not-allowed':
        return 'Google ile giriş sunucu ayarlarında etkin değil.';
      case 'user-disabled':
        return 'Bu hesap devre dışı bırakılmış.';
      case 'invalid-credential':
      case 'invalid-verification-code':
        return 'Google kimlik doğrulaması geçersiz. Tekrar dene.';
      case 'account-exists-with-different-credential':
        return 'Bu e-posta başka bir giriş yöntemiyle kayıtlı.';
      case 'user-mismatch':
        return 'Doğrulama için bu cihazda bağlı olan Google hesabını seçmelisin.';
      case 'requires-recent-login':
        return 'Güvenlik için yeniden giriş yapman gerekiyor. Tekrar dene.';
      default:
        return 'Hesap bağlanamadı (${e.code}). Tekrar dene.';
    }
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    if (!_cloudAvailable) {
      return const AuthResult(
        success: false,
        message: 'Google ile giriş şu an kullanılamıyor.',
      );
    }

    try {
      await _ensureGoogleSignInInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        return const AuthResult(
          success: false,
          message: 'Bu cihazda Google ile giriş desteklenmiyor.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        debugPrint('GoogleSignIn: idToken boş döndü.');
        return const AuthResult(
          success: false,
          message: 'Google kimlik doğrulaması alınamadı. Tekrar dene.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final fbUser = userCred.user;
      if (fbUser == null) {
        return const AuthResult(
          success: false,
          message: 'Giriş tamamlanamadı. Tekrar dene.',
        );
      }

      return AuthResult(
        success: true,
        message: 'Google hesabın bağlandı. İlerlemen yedeklenecek.',
        user: AuthUserInfo(
          uid: fbUser.uid,
          displayName: fbUser.displayName ?? account.displayName,
          email: fbUser.email ?? account.email,
          photoUrl: fbUser.photoURL ?? account.photoUrl,
        ),
      );
    } on GoogleSignInException catch (e) {
      debugPrint(
        'GoogleSignInException: code=${e.code.name}, '
        'desc=${e.description}, details=${e.details}',
      );
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult(
          success: false,
          cancelled: true,
          message: 'Google girişi iptal edildi.',
        );
      }
      return AuthResult(
        success: false,
        message: _googleSignInErrorMessage(e),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'FirebaseAuthException: code=${e.code}, message=${e.message}',
      );
      return AuthResult(
        success: false,
        message: _firebaseAuthErrorMessage(e),
      );
    } catch (e, st) {
      debugPrint('Google girişi beklenmeyen hata: $e\n$st');
      return const AuthResult(
        success: false,
        message: 'Giriş yapılamadı. Tekrar dene.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (!_cloudAvailable) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('FirebaseAuth.signOut hata: $e');
    }
    try {
      // Uygulama yeniden açıldıktan sonra da Credential Manager önbelleğini temizle.
      await _ensureGoogleSignInInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('GoogleSignIn.signOut hata: $e');
    }
  }

  @override
  Future<AuthResult> deleteCurrentUser() async {
    if (!_cloudAvailable) {
      return const AuthResult(
        success: true,
        message: 'Yerel veriler temizlendi.',
      );
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return const AuthResult(
          success: true,
          message: 'Bağlı bir hesap yok.',
        );
      }

      try {
        await user.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          await _ensureGoogleSignInInitialized();
          final account = await GoogleSignIn.instance.authenticate();
          final idToken = account.authentication.idToken;
          if (idToken != null && idToken.isNotEmpty) {
            final cred = GoogleAuthProvider.credential(idToken: idToken);
            await user.reauthenticateWithCredential(cred);
            await user.delete();
          } else {
            return const AuthResult(
              success: false,
              message: 'Doğrulama yapılamadı. Tekrar dene.',
            );
          }
        } else {
          rethrow;
        }
      }

      try {
        await _ensureGoogleSignInInitialized();
        await GoogleSignIn.instance.disconnect();
      } catch (e) {
        debugPrint('GoogleSignIn.disconnect hata: $e');
      }

      return const AuthResult(
        success: true,
        message: 'Hesabın ve bulut verilerin kalıcı olarak silindi.',
      );
    } on GoogleSignInException catch (e) {
      debugPrint(
        'Delete account GoogleSignInException: code=${e.code.name}, '
        'desc=${e.description}',
      );
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult(
          success: false,
          cancelled: true,
          message: 'Hesap silme doğrulaması iptal edildi.',
        );
      }
      return AuthResult(
        success: false,
        message: _googleSignInErrorMessage(e),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'Delete account FirebaseAuthException: code=${e.code}, message=${e.message}',
      );
      return AuthResult(
        success: false,
        message: e.code == 'network-request-failed' ||
                e.code == 'user-mismatch' ||
                e.code == 'requires-recent-login'
            ? _firebaseAuthErrorMessage(e)
            : 'Hesap silinemedi (${e.code}). Tekrar dene.',
      );
    } catch (e, st) {
      debugPrint('Hesap silme beklenmeyen hata: $e\n$st');
      return const AuthResult(
        success: false,
        message: 'Hesap silinemedi. İnternet bağlantını kontrol edip tekrar dene.',
      );
    }
  }
}

/// Testler veya tamamen çevrimdışı oturumlar için sessiz misafir servisi.
class OfflineAuthService implements AuthService {
  const OfflineAuthService();

  @override
  bool get isCloudAvailable => false;

  @override
  AuthUserInfo? get currentUser => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthResult> signInWithGoogle() async => const AuthResult(
        success: false,
        message: 'Çevrimdışı modda Google girişi kullanılamıyor.',
      );

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthResult> deleteCurrentUser() async => const AuthResult(
        success: true,
        message: 'Yerel veriler silindi.',
      );
}
