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
                      icon: Icons.star_rounded,
                      title: 'Yıldız Sistemi (İpucuya Göre)',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StarRuleRow(
                            stars: 3,
                            text: '0 ipucu ve en fazla 1 Kontrol hatası',
                          ),
                          const SizedBox(height: 6),
                          _StarRuleRow(
                            stars: 2,
                            text: '1 veya 2 ipucu',
                          ),
                          const SizedBox(height: 6),
                          _StarRuleRow(
                            stars: 1,
                            text: '3 veya daha fazla ipucu',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Harf açma 1, Kelime açma 2 ipucu sayılır. '
                            'Süre yıldızı değil yalnızca en iyi süreni günceller. '
                            'Bitirdiğin bir bulmacayı tekrar ve daha az ipucuyla '
                            'çözersen yıldızın yükselir ve +10 Altın kazanırsın.',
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
                      icon: Icons.bolt_rounded,
                      title: 'Kombo & Altın',
                      child: Text(
                        'İpucu kullanmadan art arda doğru bildiğin kelimelerde '
                        'ödüller katlanarak artar (1× → 2× → 3× → 4×+). '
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
                      icon: Icons.grid_view_rounded,
                      title: 'Kategori Kotası & Kilit Açma',
                      child: Text(
                        'Her pakette aynı anda en fazla 3 açık (çözülmemiş) '
                        'bulmaca bulunabilir. Birini tamamladığında yeni kontenjan '
                        'açılır; kilitli bölümleri Altın veya Puanla erkenden '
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
                      icon: Icons.calendar_today_rounded,
                      title: 'Günün Bulmacası, Pazar Eki & Sıralama',
                      child: Text(
                        'Günün Bulmacası 2×, her Pazar açılan 10×10 Pazar Eki '
                        '4× ödül verir. Bir gün kaçırırsan Seri Kalkanı günlük '
                        'serini otomatik korur. Günün Sıralaması’na yalnızca ilk '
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
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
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
          Row(
            children: [
              Icon(icon, size: 18, color: AppPalette.brass),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppPalette.ink,
                  ),
                ),
              ),
            ],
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
