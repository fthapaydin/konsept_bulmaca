import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/puzzle_models.dart';

/// Bir bulmaca paketinin adı, kısa açıklaması ve ilerleme çubuğu.
class PackCard extends StatelessWidget {
  const PackCard({
    super.key,
    required this.pack,
    required this.isDark,
    required this.completedLevels,
    required this.onTap,
  });

  final ConceptPack pack;
  final bool isDark;
  final int completedLevels;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalLevels = pack.levels.length;
    final progress = totalLevels == 0 ? 0.0 : completedLevels / totalLevels;

    return Material(
      color: isDark ? Colors.white.withValues(alpha: 0.1) : AppPalette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white12 : AppPalette.hairline,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                pack.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark ? Colors.white : AppPalette.ink,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pack.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:
                                isDark ? Colors.white60 : AppPalette.inkMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Sade ilerleme: tek sayı + çubuk (boyut, açık kota ve
                  // yıldız detayları seviye haritasında).
                  Text(
                    '$completedLevels/$totalLevels',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isDark ? Colors.white : AppPalette.inkSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4.5,
                  backgroundColor:
                      isDark ? Colors.white12 : AppPalette.cardMuted,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppPalette.brass,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
