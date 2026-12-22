import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../models/background_models.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import 'game_rules_sheet.dart';

class CompletionDialog extends StatelessWidget {
  const CompletionDialog({
    super.key,
    required this.title,
    required this.wordCount,
    required this.reward,
    required this.primaryColor,
    required this.hasNextLevel,
    required this.onNextLevel,
    required this.onBackToMap,
    this.hasMistakeCheck = true,
    this.onShare,
    this.onApplyBackground,
  });

  final String title;
  final int wordCount;
  final CompletionReward reward;
  final Color primaryColor;
  final bool hasNextLevel;
  final VoidCallback onNextLevel;
  final VoidCallback onBackToMap;

  /// Anagramda Kontrol ipucu yoktur; yıldız yalnızca ipucuya bağlıdır.
  final bool hasMistakeCheck;
  final VoidCallback? onShare;
  final ValueChanged<AppBackground>? onApplyBackground;

  @override
  Widget build(BuildContext context) {
    final headline = reward.stars == 3
        ? 'Kusursuz'
        : reward.stars == 2
            ? 'Güzel çözüm'
            : 'Tamamlandı';

    final secondaryMeta = <String>[
      if (reward.newDailyStreak != null) '${reward.newDailyStreak} gün seri',
      if (reward.maxCombo >= 2) '${reward.maxCombo}× kombo',
      if (reward.scoreEarned > 0) '$wordCount kelime',
    ];
    final unlockedBg = reward.newlyUnlockedBackgrounds.isNotEmpty
        ? reward.newlyUnlockedBackgrounds.first
        : null;

    return Dialog(
      backgroundColor: AppPalette.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppPalette.hairline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        // Kısa ekran / büyük yazıda taşmak yerine kaydırılabilir.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sade üst etiket (kutu yok)
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppPalette.inkMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.ink,
                  letterSpacing: -0.6,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 14),

              // Yıldızlar
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final earned = i < reward.stars;
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.25, end: 1.0),
                    duration: Duration(milliseconds: 420 + i * 160),
                    curve: Curves.elasticOut,
                    builder: (_, scale, child) => Transform.scale(
                      scale: earned ? scale : 1.0,
                      child: child,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Icon(
                        earned ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: i == 1 ? 46 : 36,
                        color: earned
                            ? AppPalette.brassBright
                            : AppPalette.hairlineStrong,
                      ),
                    ),
                  );
                }),
              ),

              if (reward.stars < 3) ...[
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => showGameRulesSheet(context),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    child: Text(
                      hasMistakeCheck
                          ? '3★: 0 ipucu ve en fazla 1 kontrol hatası · 2★: 1–2 ipucu veya ipucusuz 2+ hata'
                          : '3★: 0 ipucu · 2★: 1–2 ipucu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.inkMuted,
                      ),
                    ),
                  ),
                ),
              ] else if (secondaryMeta.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  secondaryMeta.join(' · '),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: reward.newDailyStreak != null
                        ? AppPalette.brass
                        : AppPalette.inkMuted,
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Tek birleşik gazete skor şeridi (3 ayrı kutu yerine ince çizgiler)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: AppPalette.hairline),
                  ),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _EditorialStat(
                          value: TurkishText.formatDuration(
                            reward.elapsedSeconds,
                          ),
                          label: 'Süre',
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: AppPalette.hairline,
                      ),
                      Expanded(
                        child: _EditorialStat(
                          value: '+${reward.totalCoinsWon}',
                          label: 'Altın',
                          highlight: true,
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: AppPalette.hairline,
                      ),
                      Expanded(
                        child: _EditorialStat(
                          value: reward.scoreEarned > 0
                              ? '+${reward.scoreEarned}'
                              : '$wordCount',
                          label: reward.scoreEarned > 0 ? 'Puan' : 'Kelime',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (unlockedBg != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.brassSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.palette_outlined,
                        size: 16,
                        color: AppPalette.brass,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Yeni tema: ${unlockedBg.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.ink,
                          ),
                        ),
                      ),
                      if (onApplyBackground != null) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => onApplyBackground!(unlockedBg),
                          child: Text(
                            'Kullan',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.brass,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // 1 ana buton + altında sade ikincil satır
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: hasNextLevel ? onNextLevel : onBackToMap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.inkFill,
                    foregroundColor: AppPalette.brassBright,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    hasNextLevel ? 'Sonraki Seviye' : 'Ana Menüye Dön',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              if (hasNextLevel || onShare != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (hasNextLevel)
                      Expanded(
                        child: TextButton(
                          onPressed: onBackToMap,
                          style: TextButton.styleFrom(
                            foregroundColor: AppPalette.inkSoft,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Seviyeler',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    if (hasNextLevel && onShare != null)
                      Container(
                        width: 1,
                        height: 18,
                        color: AppPalette.hairline,
                      ),
                    if (onShare != null)
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onShare,
                          icon: const Icon(Icons.share_rounded, size: 16),
                          label: const Text(
                            'Paylaş',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppPalette.brass,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialStat extends StatelessWidget {
  const _EditorialStat({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: highlight ? AppPalette.brass : AppPalette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppPalette.inkMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
