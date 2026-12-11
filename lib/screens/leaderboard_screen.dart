import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../services/leaderboard_service.dart';
import '../state/app_state.dart';
import '../widgets/screen_header.dart';

/// Günün Bulmacası'nı ipucusuz en hızlı çözenler.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<LeaderboardEntry>? _entries;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final res = await widget.appState.fetchTodayLeaderboard();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _entries = res;
      _failed = res == null;
    });
  }

  static String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final entries = _entries ?? const <LeaderboardEntry>[];
        return Scaffold(
          backgroundColor: AppPalette.paper,
          body: SafeArea(
            child: Column(
              children: [
                ScreenHeader(
                  title: 'Günün Sıralaması',
                  subtitle: 'İpucusuz çözenler, süreye göre',
                  showDivider: true,
                  trailing: [
                    IconButton(
                      tooltip: 'Yenile',
                      onPressed: _loading ? null : _load,
                      icon: Icon(Icons.refresh_rounded, color: AppPalette.ink),
                    ),
                  ],
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppPalette.brass,
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      children: [
                        _StatusBanner(appState: widget.appState),
                        const SizedBox(height: 14),
                        if (_loading)
                          Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppPalette.brass,
                              ),
                            ),
                          )
                        else if (_failed)
                          _EmptyMessage(
                            icon: Icons.cloud_off_rounded,
                            text: widget.appState.canAccessDailyOnline
                                ? 'Sıralama şu an yüklenemedi. Biraz sonra yenilemeyi dene.'
                                : 'Sıralamayı görmek için internet bağlantısı gerekli.',
                          )
                        else if (entries.isEmpty)
                          const _EmptyMessage(
                            icon: Icons.emoji_events_outlined,
                            text: 'Bugün henüz kimse sıralamaya girmedi. İlk sen ol!',
                          )
                        else
                          for (var i = 0; i < entries.length; i++)
                            _RankRow(
                              rank: i + 1,
                              entry: entries[i],
                              isMe: entries[i].uid ==
                                  widget.appState.myLeaderboardUid,
                              time: _formatTime(entries[i].seconds),
                            ),
                      ],
                    ),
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    String text;
    Widget? action;
    if (!appState.isSignedIn) {
      text = 'Sıralamaya girmek için Profil ekranından Google ile giriş yap.';
    } else if (!appState.leaderboardOptIn) {
      text = 'Katılırsan, ipucusuz çözdüğün günlük bulmacalar süresiyle '
          'burada "${appState.leaderboardName}" adıyla görünür.';
      action = FilledButton(
        onPressed: appState.canUseLeaderboard
            ? () => appState.setLeaderboardOptIn(true)
            : null,
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.brass,
          foregroundColor: AppPalette.onInk,
          visualDensity: VisualDensity.compact,
        ),
        child: const Text(
          'Katıl',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      );
    } else if (appState.isTodayDailyCompleted) {
      text = appState.todayDailyUsedHints
          ? 'Bugün ipucu kullandığın için sıralamaya girmedin. Yarın ipucusuz dene!'
          : 'Bugünkü süren gönderildi. Adın: ${appState.leaderboardName}';
    } else {
      text = 'Günün Bulmacası\'nı ipucusuz çözünce adın burada '
          '"${appState.leaderboardName}" olarak görünür.';
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events_rounded, color: AppPalette.brass),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppPalette.inkSoft,
              ),
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action],
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.isMe,
    required this.time,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool isMe;
  final String time;

  @override
  Widget build(BuildContext context) {
    final medal = rank <= 3;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: isMe ? AppPalette.brass.withValues(alpha: 0.14) : AppPalette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe ? AppPalette.brass : AppPalette.hairline,
          width: isMe ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medal ? AppPalette.brass : AppPalette.cardMuted,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: medal ? AppPalette.onInk : AppPalette.inkSoft,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isMe ? '${entry.name} (sen)' : entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: AppPalette.ink,
              ),
            ),
          ),
          Text(
            '★' * entry.stars,
            style: TextStyle(fontSize: 12, color: AppPalette.brass),
          ),
          const SizedBox(width: 10),
          Text(
            time,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: AppPalette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppPalette.inkMuted),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
