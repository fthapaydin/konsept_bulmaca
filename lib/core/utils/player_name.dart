/// Sıralamada herkese görünen oyuncu adını denetler.
///
/// Süzgeç cihazda çalışır; hem ad gönderilirken hem de başkalarının adları
/// listelenirken uygulanır. Böylece değiştirilmiş bir istemcinin yazdığı ad da
/// diğer oyunculara gösterilmez.
class PlayerName {
  const PlayerName._();

  static const int maxLength = 24;

  /// Kelimenin içinde geçmesi yeterli olan kökler (sadeleştirilmiş harflerle).
  static const _blockedRoots = [
    'orospu', 'orspu', 'siktir', 'sikeyim', 'sikerim', 'sikik', 'yarrak',
    'yarak', 'amcik', 'amina', 'pezevenk', 'gavat', 'kahpe', 'serefsiz',
    'gotveren', 'ibne', 'fuck', 'bitch', 'nigger', 'hitler',
  ];

  /// Başka kelimelerin içinde masumca geçebildiği için yalnızca tek başına
  /// yazıldığında engellenenler.
  static const _blockedWords = {
    'amk', 'aq', 'mk', 'sik', 'got', 'pic', 'pust', 'oc', 'am', 'nazi', 'shit',
  };

  static final _invisible = RegExp(r'\p{C}', unicode: true);
  static final _spaces = RegExp(r'\s+');
  static final _contact = RegExp(
    r'https?:|www\.|@|\.(com|net|org|tr|io|me|gg)\b|(\d[\s.-]*){7,}',
    caseSensitive: false,
  );
  static final _notLetter = RegExp(r'[^a-z]+');

  static String _simplify(String text) {
    const map = {
      'İ': 'i', 'I': 'i', 'ı': 'i', 'ş': 's', 'Ş': 's', 'ç': 'c', 'Ç': 'c',
      'â': 'a', 'Â': 'a', 'î': 'i', 'Î': 'i', 'û': 'u', 'Û': 'u',
      'ğ': 'g', 'Ğ': 'g', 'ö': 'o', 'Ö': 'o', 'ü': 'u', 'Ü': 'u',
      '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't',
      r'$': 's', '!': 'i',
    };
    return text.split('').map((c) => map[c] ?? c).join().toLowerCase();
  }

  static String _clean(String raw) {
    final text =
        raw.replaceAll(_spaces, ' ').replaceAll(_invisible, '').trim();
    final out = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      if (out.length + ch.length > maxLength) break;
      out.write(ch);
    }
    return out.toString().trim();
  }

  static bool isAcceptable(String name) {
    if (_contact.hasMatch(name)) return false;
    final simple = _simplify(name);
    final joined = simple.replaceAll(_notLetter, '');
    if (_blockedRoots.any(joined.contains)) return false;
    if (_blockedWords.contains(joined)) return false;
    return !simple.split(_notLetter).any(_blockedWords.contains);
  }

  /// [raw] uygunsa temizlenmiş hâlini, değilse "Oyuncu XXXX" takma adını verir.
  static String forPublic(String? raw, {required String uid}) {
    final cleaned = _clean(raw ?? '');
    if (cleaned.isNotEmpty && isAcceptable(cleaned)) return cleaned;
    final tag = uid.length >= 4 ? uid.substring(0, 4).toUpperCase() : 'MİSA';
    return 'Oyuncu $tag';
  }
}
