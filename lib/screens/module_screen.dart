import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/notebook/word_notebook_screen.dart';
import '../models/game_module.dart';
import '../state/app_state.dart';
import '../widgets/background_canvas.dart';
import '../widgets/pack_card.dart';
import '../widgets/screen_header.dart';
import 'pack_levels_screen.dart';

/// Bir modülün paketlerini listeler (ör. Konsept Bulmaca → Yeşilçam,
/// Türkiye, Genel Kültür).
class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key, required this.module, required this.appState});

  final GameModule module;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final activeBg = appState.selectedBackground;
        final isDark = activeBg.isDark;
        final packs = appState.packsForModule(module.id);
        final showNotebook = module.id == GameModule.ingilizce.id;
        final enCount = appState.learnedEnglishCount;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: BackgroundCanvas(
              background: activeBg,
              child: SafeArea(
                child: Column(
                  children: [
                    ScreenHeader(
                      title: module.title,
                      subtitle: module.subtitle,
                      isDark: isDark,
                      trailing: [
                        CoinBalanceChip(coins: appState.coins, isDark: isDark),
                      ],
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          for (final pack in packs) ...[
                            PackCard(
                              pack: pack,
                              isDark: isDark,
                              completedLevels:
                                  appState.completedCountForPack(pack),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PackLevelsScreen(
                                      pack: pack,
                                      appState: appState,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 11),
                          ],
                          if (showNotebook)
                            _NotebookTile(
                              isDark: isDark,
                              subtitle: enCount > 0
                                  ? 'Çözdüğün $enCount kelime'
                                  : 'Çözdüğün kelimeler burada birikir',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        WordNotebookScreen(appState: appState),
                                  ),
                                );
                              },
                            ),
                          if (packs.isEmpty && !showNotebook)
                            Padding(
                              padding: const EdgeInsets.only(top: 40),
                              child: Text(
                                'Bu bölümde henüz bulmaca yok.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white70
                                      : AppPalette.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NotebookTile extends StatelessWidget {
  const _NotebookTile({
    required this.isDark,
    required this.subtitle,
    required this.onTap,
  });

  final bool isDark;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
          child: Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 22,
                color: isDark ? Colors.white70 : AppPalette.inkSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kelime Defteri',
                      style: TextStyle(
                        color: isDark ? Colors.white : AppPalette.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? Colors.white60 : AppPalette.inkMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark ? Colors.white54 : AppPalette.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
