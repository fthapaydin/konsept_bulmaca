import '../brand/brand_config.dart';

/// Güncellemeden sonra bir kez gösterilen "Yenilikler" ekranının içeriği.
///
/// Yeni sürüm hazırlarken:
///  1. `pubspec.yaml` içindeki `version:` değerini artır (ör. `1.0.7+8`).
///  2. [BrandConfig.versionLabel] ve [BrandConfig.buildNumber] değerlerini
///     aynı sayılara getir (uyuşmazsa testler hata verir).
///  3. [kReleaseNotes] listesinin EN BAŞINA yeni sürümü ekle.
///
/// Oyuncuya anlatılacak bir şey yoksa 3. adımı atla: ekran hiç çıkmaz.
class ReleaseNote {
  const ReleaseNote({
    required this.build,
    required this.version,
    required this.items,
  });

  /// `pubspec.yaml` sürümündeki `+` işaretinden sonraki sayı.
  final int build;

  /// Oyuncunun gördüğü sürüm (ör. `1.0.6`).
  final String version;

  final List<ReleaseItem> items;
}

class ReleaseItem {
  const ReleaseItem(this.title, this.body);

  final String title;
  final String body;
}

/// En yeni sürüm en üstte.
const List<ReleaseNote> kReleaseNotes = [
  ReleaseNote(
    build: 7,
    version: '1.0.6',
    items: [
      ReleaseItem(
        'Yeni mod: Anagram',
        'Karışık harflerden kelime türet. 20 seviye seni bekliyor.',
      ),
      ReleaseItem(
        'Daha dolu bulmacalar',
        'Paketlerde çok daha fazla kelime var, zorluk da dengelendi.',
      ),
      ReleaseItem(
        'Takılınca diğerine geç',
        'Her pakette en az iki bölüm hep açık.',
      ),
      ReleaseItem(
        'Mini Sprint 40 tahta',
        'Tahtalar artık çok daha geç tekrar ediyor.',
      ),
      ReleaseItem(
        'Düzeltmeler',
        'İpucu okları çözülmüş soruları atlıyor. Seri, altın, bulut yedeği ve '
            'sıralama hataları giderildi.',
      ),
    ],
  ),
];

/// Oyuncunun en son gördüğü sürümden sonra gelen notlar, en yenisi başta.
/// Henüz yayınlanmamış (yüklü sürümden yeni) notlar gösterilmez.
List<ReleaseNote> unseenReleaseNotes({
  required int lastSeenBuild,
  required int currentBuild,
  List<ReleaseNote> notes = kReleaseNotes,
}) =>
    notes
        .where((n) => n.build > lastSeenBuild && n.build <= currentBuild)
        .toList()
      ..sort((a, b) => b.build.compareTo(a.build));
