import 'package:material_ui/material_ui.dart';

/// Ana sayfadaki üst düzey oyun bölümleri. Her bulmaca paketi JSON'daki
/// `module` alanıyla bunlardan birine bağlanır.
class GameModule {
  const GameModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.comingSoon = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  /// Henüz içeriği olmayan modül: kartı görünür ama açılmaz.
  final bool comingSoon;

  static const konsept = GameModule(
    id: 'konsept',
    title: 'Konsept Bulmaca',
    subtitle: 'Yeşilçam, Türkiye, genel kültür',
    icon: Icons.grid_on_rounded,
  );

  static const ingilizce = GameModule(
    id: 'ingilizce',
    title: 'İngilizce Bulmaca',
    subtitle: 'A1–B1 kelimeler, Türkçe sorular',
    icon: Icons.translate_rounded,
  );

  static const anagram = GameModule(
    id: 'anagram',
    title: 'Anagram',
    subtitle: 'Karışık harflerden kelimeyi bul',
    icon: Icons.shuffle_rounded,
    comingSoon: true,
  );

  static const all = <GameModule>[konsept, ingilizce, anagram];
}
