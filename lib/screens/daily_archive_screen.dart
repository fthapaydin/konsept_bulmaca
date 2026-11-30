import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../services/cloud_sync_service.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import '../widgets/rewards_center_sheet.dart';
import 'game_screen.dart';

/// Yalnızca çevrimiçi çalışan Günlük Bulmaca Arşivi.
/// İnternet bağlantısı yokken günlük bulmacalar ve geçmiş günler kilitlidir.
class DailyArchiveScreen extends StatefulWidget {
  const DailyArchiveScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<DailyArchiveScreen> createState() => _DailyArchiveScreenState();
}

class _DailyArchiveScreenState extends State<DailyArchiveScreen> {
  bool _checking = false;

  Future<void> _refresh() async {
    if (_checking) return;
    setState(() => _checking = true);
    final res = await widget.appState.refreshConnectivityAndDaily();
    if (!mounted) return;
    setState(() => _checking = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            res.message,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: res.success ? AppPalette.ink : AppPalette.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _formatDateTitle(String dateKey) {
    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null) return dateKey;
    final label = TurkishText.formatTurkishDate(parsed);
    if (dateKey == widget.appState.todayDateKey) {
      return '$label • Bugün';
    }
    return label;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final appState = widget.appState;
        final online = appState.canAccessDailyOnline;
        final entries = appState.dailyArchiveEntries;
        final solvedCount = entries
            .where((e) => appState.isDailyDateCompleted(e.dateKey))
            .length;

        return Scaffold(
          backgroundColor: AppPalette.paper,
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 8, 14, 10),
                  decoration: const BoxDecoration(
                    color: AppPalette.paper,
                    border: Border(
                      bottom: BorderSide(color: AppPalette.hairline),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 19,
                          color: AppPalette.ink,
                        ),
                        tooltip: 'Geri',
                      ),
                      const Expanded(
                        child: Text(
                          'Günlük Arşiv',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppPalette.ink,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      if (online)
                        Text(
                          '$solvedCount/${entries.length} Çözüldü',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.brass,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: !online
                      ? _OfflineLockedBody(
                          checking: _checking,
                          onRetry: _refresh,
                        )
                      : ListView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                          children: [
                            _ArchiveSummaryCard(
                              streak: appState.dailyStreak,
                              freezeCount: appState.streakFreezeCount,
                              solvedCount: solvedCount,
                              totalCount: entries.length,
                              freezeNotice: appState.lastStreakFreezeNotice,
                              onOpenShop: () => showRewardsCenterSheet(
                                context,
                                appState,
                                initialTab: 1,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ...entries.map(
                              (entry) => _ArchiveDayTile(
                                entry: entry,
                                dateLabel: _formatDateTitle(entry.dateKey),
                                isToday: entry.dateKey == appState.todayDateKey,
                                completed: appState.isDailyDateCompleted(
                                  entry.dateKey,
                                ),
                                savedState: appState.stateFor(
                                  appState.dailyStorageKeyFor(entry.dateKey),
                                ),
                                onOpen: () {
                                  if (!appState.canAccessDailyOnline) return;
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => GameScreen(
                                        puzzle: entry.puzzle,
                                        storageKey: appState.dailyStorageKeyFor(
                                          entry.dateKey,
                                        ),
                                        language: 'tr',
                                        packTitle: entry.dateKey ==
                                                appState.todayDateKey
                                            ? 'Günün Bulmacası'
                                            : 'Günlük Arşiv',
                                        primaryColor: AppPalette.brass,
                                        secondaryColor: AppPalette.ink,
                                        surfaceColor: AppPalette.paper,
                                        isDaily: true,
                                        dailyDateKey: entry.dateKey,
                                        appState: appState,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OfflineLockedBody extends StatelessWidget {
  const _OfflineLockedBody({
    required this.checking,
    required this.onRetry,
  });

  final bool checking;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppPalette.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.hairline),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 32,
                color: AppPalette.brass,
              ),
              const SizedBox(height: 12),
              const Text(
                'İnternet Bağlantısı Gerekli',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Günün Bulmacası ve geçmiş günler arşivi yalnızca çevrimiçiyken buluttan yüklenir. Konsept paketlerini çevrimdışı oynamaya devam edebilirsin.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.inkSoft,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: checking ? null : onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.ink,
                  foregroundColor: AppPalette.brassBright,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  checking ? 'Kontrol Ediliyor...' : 'Tekrar Dene',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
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

class _ArchiveSummaryCard extends StatelessWidget {
  const _ArchiveSummaryCard({
    required this.streak,
    required this.freezeCount,
    required this.solvedCount,
    required this.totalCount,
    required this.freezeNotice,
    required this.onOpenShop,
  });

  final int streak;
  final int freezeCount;
  final int solvedCount;
  final int totalCount;
  final String? freezeNotice;
  final VoidCallback onOpenShop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppPalette.ink,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GÜNLÜK SERİ & KALKAN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        color: AppPalette.brassBright,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$streak Gün Seri • $freezeCount Seri Kalkanı',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: onOpenShop,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppPalette.brassBright,
                  side: BorderSide(
                    color: AppPalette.brassBright.withValues(alpha: 0.45),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Kalkan Al',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            freezeNotice ??
                'Kaçırdığın geçmiş günleri istediğin zaman çözüp 2× altın kazanabilirsin.',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.74),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveDayTile extends StatelessWidget {
  const _ArchiveDayTile({
    required this.entry,
    required this.dateLabel,
    required this.isToday,
    required this.completed,
    required this.savedState,
    required this.onOpen,
  });

  final DailyArchiveEntry entry;
  final String dateLabel;
  final bool isToday;
  final bool completed;
  final dynamic savedState;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final stars = savedState?.stars as int? ?? 0;
    final bestSec = savedState?.bestTimeSeconds as int?;
    final hasProgress = savedState?.hasProgress as bool? ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isToday ? AppPalette.brass : AppPalette.hairline,
                width: isToday ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.puzzle.gridSizeLabel} • ${entry.puzzle.entries.length} kelime • ${entry.puzzle.difficulty}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppPalette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (completed)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.correctSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      bestSec != null
                          ? '${'★' * stars.clamp(1, 3)} • ${TurkishText.formatDuration(bestSec)}'
                          : 'Çözüldü',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.correct,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isToday ? AppPalette.ink : AppPalette.brassSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: isToday
                          ? null
                          : Border.all(color: AppPalette.brassBorder),
                    ),
                    child: Text(
                      hasProgress ? 'Devam Et' : 'Çöz',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isToday
                            ? AppPalette.brassBright
                            : AppPalette.brass,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
