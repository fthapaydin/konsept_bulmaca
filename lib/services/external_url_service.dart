import 'package:flutter/services.dart';

/// Harici web sayfalarını (Gizlilik Politikası, Hesap Silme) Android tarayıcısında açar;
/// desteklenmeyen ortamlarda adresi panoya kopyalayarak kullanıcıyı bilgilendirir.
class ExternalUrlService {
  const ExternalUrlService._();

  static const MethodChannel _channel =
      MethodChannel('fatalsoft.kbulmaca/external_url');

  /// Tarayıcı açıldıysa `true`, panoya kopyalanarak yedek akışa düşüldüyse `false` döner.
  static Future<bool> openOrCopy(String url) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openUrl',
        <String, String>{'url': url},
      );
      if (opened == true) return true;
    } catch (_) {
      // Masaüstü veya test ortamında kanal mevcut değilse panoya kopyala
    }
    await Clipboard.setData(ClipboardData(text: url));
    return false;
  }
}
