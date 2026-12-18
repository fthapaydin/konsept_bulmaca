import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/brand/brand_config.dart';
import '../core/theme/app_theme.dart';
import '../features/notebook/word_notebook_screen.dart';
import '../features/sprint/mini_sprint_screen.dart';
import '../models/game_module.dart';
import '../models/puzzle_models.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import '../widgets/background_canvas.dart';
import '../widgets/rewards_center_sheet.dart';
import '../widgets/stats_settings_sheet.dart';
import 'background_gallery_screen.dart';
import 'daily_archive_screen.dart';
import 'game_screen.dart';
import 'leaderboard_screen.dart';
import 'mega_puzzles_screen.dart';
import 'module_screen.dart';
import '../widgets/screen_header.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final dailyPuzzle = appState.todayDailyPuzzle;
        final dailyDone = appState.isTodayDailyCompleted;
        final sundayPuzzle = appState.todaySundayPuzzle;
        final activeBg = appState.selectedBackground;
        final isDark = activeBg.isDark;
        final headingColor = isDark ? Colors.white : AppPalette.ink;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: BackgroundCanvas(
              background: activeBg,
              child: SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                        child: _buildHeader(context, isDark: isDark),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                        child: _DailyChallengeCard(
                          puzzle: dailyPuzzle,
                          isOnline: appState.canAccessDailyOnline,
                          completed: dailyDone,
                          streak: appState.dailyStreak,
                          freezeCount: appState.streakFreezeCount,
                          freezeNotice: appState.lastStreakFreezeNotice,
                          isLiveDaily: appState.isLiveDailyActive,
                          onPlay: dailyPuzzle == null
                              ? null
                              : () {
                                  // Gece yarısını geçen açık uygulamada dünkü
                                  // bulmaca bugünün sayılmasın: dokunuşta tazele.
                                  final todayPuzzle =
                                      appState.todayDailyPuzzle;
                                  if (todayPuzzle == null) return;
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => GameScreen(
                                        puzzle: todayPuzzle,
                                        storageKey:
                                            appState.todayDailyStorageKey,
                                        language: 'tr',
                                        packTitle: 'Günün Bulmacası',
                                        primaryColor: AppPalette.brass,
                                        secondaryColor: AppPalette.ink,
                                        surfaceColor: AppPalette.paper,
                                        isDaily: true,
                                        dailyDateKey: appState.todayDateKey,
                                        appState: appState,
                                      ),
                                    ),
                                  );
                                },
                          onOpenArchive: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    DailyArchiveScreen(appState: appState),
                              ),
                            );
                          },
                          onOpenLeaderboard: appState.isCloudAvailable
                              ? () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => LeaderboardScreen(
                                        appState: appState,
                                      ),
                                    ),
                                  );
                                }
                              : null,
                          onRetryOnline: () async {
                            final res =
                                await appState.refreshConnectivityAndDaily();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.message,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    backgroundColor: res.success
                                        ? AppPalette.ink
                                        : AppPalette.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                            }
                          },
                        ),
                      ),
                    ),
                    if (sundayPuzzle != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                          child: _SundayEditionCard(
                            puzzle: sundayPuzzle,
                            completed: appState.isTodaySundayCompleted,
                            onPlay: () {
                              final todayPuzzle = appState.todaySundayPuzzle;
                              if (todayPuzzle == null) return;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => GameScreen(
                                    puzzle: todayPuzzle,
                                    storageKey: appState.todaySundayStorageKey,
                                    language: 'tr',
                                    packTitle: 'Pazar Eki',
                                    primaryColor: AppPalette.brass,
                                    secondaryColor: AppPalette.ink,
                                    surfaceColor: AppPalette.paper,
                                    isDaily: false,
                                    isSunday: true,
                                    dailyDateKey: appState.todayDateKey,
                                    rewardMultiplier:
                                        AppState.sundayRewardMultiplier,
                                    appState: appState,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                        child: _RewardsStrip(
                          appState: appState,
                          isDark: isDark,
                          onTap: () => showRewardsCenterSheet(context, appState),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                        child: _QuickModulesRow(
                          appState: appState,
                          isDark: isDark,
                          onOpenSprint: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    MiniSprintScreen(appState: appState),
                              ),
                            );
                          },
                          onOpenNotebook: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    WordNotebookScreen(appState: appState),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                'Bulmacalar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: headingColor,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                      sliver: SliverList.separated(
                        itemCount: GameModule.all.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 11),
                        itemBuilder: (context, index) {
                          final module = GameModule.all[index];
                          final packs = appState.packsForModule(module.id);
                          var done = 0;
                          var total = 0;
                          for (final p in packs) {
                            done += appState.completedCountForPack(p);
                            total += p.levels.length;
                          }
                          return _ModuleCard(
                            module: module,
                            isDark: isDark,
                            completed: done,
                            total: total,
                            onTap: module.comingSoon
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ModuleScreen(
                                          module: module,
                                          appState: appState,
                                        ),
                                      ),
                                    );
                                  },
                          );
                        },
                      ),
                    ),
                    if (appState.shouldShowCloudBackupBanner &&
                        appState.isCloudAvailable &&
                        appState.isOnline)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                          child: _GentleBackupStrip(
                            isDark: isDark,
                            onConnect: () async {
                              if (appState.isAuthBusy) return;
                              final res =
                                  await appState.signInWithGoogleAndSync();
                              if (res.cancelled || !context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.message,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    backgroundColor: res.success
                                        ? AppPalette.inkFill
                                        : AppPalette.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                            },
                            onDismiss: appState.dismissCloudBackupBanner,
                          ),
                        ),
                      ),
                    if (appState.megaBank != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
                          child: _MegaArenaBanner(
                            appState: appState,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      MegaPuzzlesScreen(appState: appState),
                                ),
                              );
                            },
                          ),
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

  Widget _buildHeader(BuildContext context, {required bool isDark}) {
    final titleColor = isDark ? Colors.white : AppPalette.ink;
    final btnBg =
        isDark ? Colors.white.withValues(alpha: 0.1) : AppPalette.card;
    final btnBorder =
        isDark ? Colors.white24 : AppPalette.hairline;
    final btnFg = isDark ? Colors.white : AppPalette.ink;

    return Row(
      children: [
        Expanded(
          child: Text(
            BrandConfig.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: titleColor,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(width: 6),
        CoinBalanceChip(
          coins: appState.coins,
          isDark: isDark,
          onTap: () => showRewardsCenterSheet(context, appState, initialTab: 1),
        ),
        const SizedBox(width: 6),
        _HeaderIconButton(
          icon: Icons.palette_outlined,
          tooltip: 'Arka Planlar',
          bg: btnBg,
          border: btnBorder,
          fg: btnFg,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BackgroundGalleryScreen(appState: appState),
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        _HeaderIconButton(
          icon: Icons.person_outline_rounded,
          tooltip: 'Profil ve Ayarlar',
          bg: btnBg,
          border: btnBorder,
          fg: btnFg,
          onTap: () => showStatsAndSettingsSheet(context, appState),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.bg,
    required this.border,
    required this.fg,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color bg;
  final Color border;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: fg),
          ),
        ),
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({
    required this.puzzle,
    required this.isOnline,
    required this.completed,
    required this.streak,
    required this.freezeCount,
    required this.freezeNotice,
    required this.isLiveDaily,
    required this.onPlay,
    required this.onOpenArchive,
    required this.onRetryOnline,
    this.onOpenLeaderboard,
  });

  final CrosswordPuzzle? puzzle;
  final bool isOnline;
  final bool completed;
  final int streak;
  final int freezeCount;
  final String? freezeNotice;
  final bool isLiveDaily;
  final VoidCallback? onPlay;
  final VoidCallback onOpenArchive;
  final VoidCallback onRetryOnline;
  final VoidCallback? onOpenLeaderboard;

  Widget _headerLink(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            decoration: TextDecoration.underline,
            decorationColor: Colors.white54,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayLabel = TurkishText.formatTurkishDate(DateTime.now());
    final canPlay = isOnline && puzzle != null && onPlay != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: canPlay ? onPlay : onRetryOnline,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(18, 15, 16, 15),
          decoration: BoxDecoration(
            color: AppPalette.inkFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppPalette.brassBright.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isOnline ? todayLabel : '$todayLabel · çevrimdışı',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppPalette.brassBright,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (streak > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      freezeCount > 0
                          ? '$streak gün seri, $freezeCount kalkan'
                          : '$streak gün seri',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (isOnline) ...[
                    const SizedBox(width: 6),
                    if (onOpenLeaderboard != null)
                      _headerLink('Sıralama', onOpenLeaderboard!),
                    _headerLink('Arşiv', onOpenArchive),
                  ],
                ],
              ),
              const SizedBox(height: 11),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Günün Bulmacası',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          canPlay
                              ? '${puzzle!.gridSizeLabel}, ${puzzle!.entries.length} kelime'
                              : !isOnline
                                  ? 'Günlük bulmaca için internet bağlantısı gerekli.'
                                  : 'Bugünün bulmacası hazırlanıyor. Yenilemek için dokun.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (canPlay && freezeNotice != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            freezeNotice!,
                            style: const TextStyle(
                              color: AppPalette.brassBright,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: !canPlay
                          ? Colors.white.withValues(alpha: 0.14)
                          : (completed
                              ? AppPalette.correctSoft
                              : AppPalette.brassBright),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      !canPlay
                          ? 'Yenile'
                          : (completed ? 'Çözüldü' : 'Başla'),
                      style: TextStyle(
                        color: !canPlay
                            ? Colors.white
                            : (completed ? AppPalette.correct : AppPalette.ink),
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yalnızca pazar günleri görünen, günlükten büyük haftalık bulmaca.
class _SundayEditionCard extends StatelessWidget {
  const _SundayEditionCard({
    required this.puzzle,
    required this.completed,
    required this.onPlay,
  });

  final CrosswordPuzzle puzzle;
  final bool completed;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPlay,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
          decoration: BoxDecoration(
            color: AppPalette.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.brass, width: 1.4),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.brass.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  color: AppPalette.brass,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PAZAR EKİ',
                      style: TextStyle(
                        color: AppPalette.brass,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Haftanın büyük bulmacası',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppPalette.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${puzzle.gridSizeLabel}, ${puzzle.entries.length} kelime · 2 kat altın',
                      maxLines: 2,
                      style: TextStyle(
                        color: AppPalette.inkMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: completed ? AppPalette.correctSoft : AppPalette.inkFill,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  completed ? 'Çözüldü' : 'Başla',
                  style: TextStyle(
                    color: completed ? AppPalette.correct : AppPalette.onInk,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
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

class _RewardsStrip extends StatelessWidget {
  const _RewardsStrip({
    required this.appState,
    required this.isDark,
    required this.onTap,
  });

  final AppState appState;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stars = appState.totalStars;
    final pending = appState.pendingRewardCount;

    return Material(
      color: isDark ? Colors.white.withValues(alpha: 0.1) : AppPalette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white12 : AppPalette.hairline,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Görevler ve Mağaza',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      pending > 0
                          ? 'Alınacak $pending ödül var'
                          : 'Toplam $stars yıldız',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? Colors.white60
                            : AppPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: pending > 0
                      ? AppPalette.inkFill
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : AppPalette.cardMuted),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  pending > 0 ? 'Ödül ($pending)' : 'Mağaza',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: pending > 0
                        ? AppPalette.brassBright
                        : (isDark ? Colors.white : AppPalette.ink),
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

class _QuickModulesRow extends StatelessWidget {
  const _QuickModulesRow({
    required this.appState,
    required this.isDark,
    required this.onOpenSprint,
    required this.onOpenNotebook,
  });

  final AppState appState;
  final bool isDark;
  final VoidCallback onOpenSprint;
  final VoidCallback onOpenNotebook;

  @override
  Widget build(BuildContext context) {
    final bestSprint = appState.bestSprintScore;
    final enCount = appState.learnedEnglishCount;

    return Row(
      children: [
        Expanded(
          child: _QuickModuleCard(
            title: 'Mini Sprint',
            subtitle: bestSprint > 0 ? 'Rekor: $bestSprint puan' : '90 saniye',
            isDark: isDark,
            onTap: onOpenSprint,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _QuickModuleCard(
            title: 'Kelime Defteri',
            subtitle: enCount > 0 ? '$enCount kelime' : 'İngilizce kelimeler',
            isDark: isDark,
            onTap: onOpenNotebook,
          ),
        ),
      ],
    );
  }
}

class _QuickModuleCard extends StatelessWidget {
  const _QuickModuleCard({
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isDark;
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
          padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white12 : AppPalette.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? Colors.white : AppPalette.ink,
                  fontSize: 15,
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
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.module,
    required this.isDark,
    required this.completed,
    required this.total,
    required this.onTap,
  });

  final GameModule module;
  final bool isDark;
  final int completed;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = module.comingSoon;
    final titleColor = isDark ? Colors.white : AppPalette.ink;
    final subColor = isDark ? Colors.white60 : AppPalette.inkMuted;
    final progress = total == 0 ? 0.0 : completed / total;

    return Opacity(
      opacity: muted ? 0.6 : 1,
      child: Material(
        color: isDark ? Colors.white.withValues(alpha: 0.1) : AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : AppPalette.cardMuted,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        module.icon,
                        size: 21,
                        color: isDark ? Colors.white : AppPalette.inkSoft,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            module.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            module.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (muted)
                      Text(
                        'Yakında',
                        style: TextStyle(
                          color: subColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    else
                      Text(
                        '$completed/$total',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: isDark ? Colors.white : AppPalette.inkSoft,
                        ),
                      ),
                  ],
                ),
                if (!muted && total > 0) ...[
                  const SizedBox(height: 11),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4.5,
                      backgroundColor:
                          isDark ? Colors.white12 : AppPalette.cardMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppPalette.brass,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GentleBackupStrip extends StatelessWidget {
  const _GentleBackupStrip({
    required this.isDark,
    required this.onConnect,
    required this.onDismiss,
  });

  final bool isDark;
  final VoidCallback onConnect;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 10, 8, 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.1) : AppPalette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : AppPalette.brassBorder,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'İlerlemeni Google ile yedekle',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppPalette.ink,
              ),
            ),
          ),
          TextButton(
            onPressed: onConnect,
            style: TextButton.styleFrom(
              foregroundColor: AppPalette.brassBright,
              backgroundColor: AppPalette.inkFill,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: const Text(
              'Bağla',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(
              Icons.close_rounded,
              size: 17,
              color: isDark ? Colors.white54 : AppPalette.inkMuted,
            ),
            visualDensity: VisualDensity.compact,
            tooltip: 'Kapat',
          ),
        ],
      ),
    );
  }
}

class _MegaArenaBanner extends StatelessWidget {
  const _MegaArenaBanner({
    required this.appState,
    required this.onTap,
  });

  final AppState appState;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = appState.megaBank?.items ?? const <MegaPuzzleItem>[];
    final unlockedCount = items.where(appState.isMegaUnlocked).length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
          decoration: BoxDecoration(
            color: AppPalette.inkFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppPalette.brassBright.withValues(alpha: 0.24),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dev Bulmacalar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '12×12 ile 20×20 arası • $unlockedCount/${items.length} açık',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white54,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
