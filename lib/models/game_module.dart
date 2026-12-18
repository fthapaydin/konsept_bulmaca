/// Ana sayfadaki üst düzey oyun bölümleri. Her bulmaca paketi JSON'daki
/// `module` alanıyla bunlardan birine bağlanır.
class GameModule {
  const GameModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.label,
    this.comingSoon = false,
  });

  final String id;
  final String title;
  final String subtitle;
  /// Kartta amblem yerine gösterilen sade tipografik etiket (`01`..`03`).
  final String label;

  /// Henüz içeriği olmayan modül: kartı görünür ama açılmaz.
  final bool comingSoon;

  static const konsept = GameModule(
    id: 'konsept',
    title: 'Konsept Bulmaca',
    subtitle: 'Yeşilçam, Türkiye, genel kültür',
    label: '01',
  );

  static const ingilizce = GameModule(
    id: 'ingilizce',
    title: 'İngilizce Bulmaca',
    subtitle: 'A1–B1 kelimeler, Türkçe sorular',
    label: '02',
  );

  static const anagram = GameModule(
    id: 'anagram',
    title: 'Anagram',
    subtitle: 'Karışık harflerden kelimeyi bul',
    label: '03',
    comingSoon: true,
  );

  static const all = <GameModule>[konsept, ingilizce, anagram];
}
