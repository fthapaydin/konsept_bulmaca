import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Kareli'nin yıldız, kombo, kategori kotası ve günlük bulmaca kurallarını
/// tek yerde özetleyen sade alt sayfa.
Future<void> showGameRulesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppPalette.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _GameRulesSheet(),
  );
}

class _GameRulesSheet extends StatelessWidget {
  const _GameRulesSheet();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppPalette.hairlineStrong,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Oyun Kuralları',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.ink,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Yıldızlar, kombolar ve günlük modlar nasıl işler?',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppPalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      color: AppPalette.inkSoft,
                      tooltip: 'Kapat',
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppPalette.hairline),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                  children: [
                    _RuleCard(
                      title: 'Yıldızlar nasıl kazanılır?',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StarRuleRow(
                            stars: 3,
                            text: '0 ipucu ve en fazla 1 kontrol hatası',
                          ),
                          const SizedBox(height: 6),
                          _StarRuleRow(
                            stars: 2,
                            text: '1–2 ipucu veya ipucusuz en az 2 kontrol hatası',
                          ),
                          const SizedBox(height: 6),
                          _StarRuleRow(
                            stars: 1,
                            text: '3 veya daha fazla ipucu',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Harf açmak 1, kelime açmak 2 ipucu sayılır. '
                            'Kontrol, her yanlış harfi bir hata olarak sayar. '
                            'Düğmedeki P, ödemenin puanla yapılacağını gösterir. '
                            'Süre yıldızını etkilemez. Tekrar oynarken yıldız '
                            'rekorunu yükseltirsen 5 altın ve 10 puan kazanırsın.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: AppPalette.inkSoft,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _RuleCard(
                      title: 'Kombo & Altın',
                      child: Text(
                        'Art arda ipucusuz çözdüğün ilk dört kelime için sırasıyla '
                        '1, 2, 3 ve 4 altın kazanırsın. Seri uzadıkça ödül kelime başına 5 altına kadar çıkar. '
                        'Daha önce tamamladığın bir bölümü tekrar çözmek yeni '
                        'kombo altını vermez.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppPalette.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _RuleCard(
                      title: 'Anagram & Mini Sprint',
                      child: Text(
                        'Anagramda ortak harf havuzundan en az üç harfli kelimeler türet. '
                        'Her harfi havuzdaki adedi kadar kullan. Gönderdiğin kelime bulmacadaki yerine yerleşir. Mini Sprintte her tur '
                        'skorunu görebilirsin. Cüzdan ödülü yalnızca kişisel '
                        'rekorun yükseldiğinde kazanılır.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppPalette.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _RuleCard(
                      title: 'Kategori Kotası & Kilit Açma',
                      child: Text(
                        'Her pakette sıradaki iki bulmaca hep açıktır, aynı '
                        'anda en fazla 3 çözülmemiş bulmaca açık kalabilir. Birini tamamladığında yeni bir yer '
                        'açılır. Kilitli bölümleri altın veya puanla erkenden '
                        'açabilirsin.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppPalette.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _RuleCard(
                      title: 'Günün Bulmacası, Pazar Eki & Sıralama',
                      child: Text(
                        'Günün Bulmacası 2×, her pazar açılan 10×10 Pazar Eki '
                        '4× bitirme ödülü verir. Bir günü kaçırdığında kullanılabilir '
                        'Seri Kalkanın varsa serin korunur. Günün Sıralaması’na yalnızca ilk '
                        've ipucusuz çözümler kaydedilir.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppPalette.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _StarRuleRow extends StatelessWidget {
  const _StarRuleRow({required this.stars, required this.text});

  final int stars;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            3,
            (i) => Icon(
              i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 16,
              color: i < stars
                  ? AppPalette.brassBright
                  : AppPalette.hairlineStrong,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
        ),
      ],
    );
  }
}
