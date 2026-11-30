import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/brand/brand_config.dart';
import '../core/models/sync_basket.dart';
import '../core/theme/app_theme.dart';
import '../state/app_state.dart';

/// eKare Bulmaca tam ekran Profil, Hesap, Çevrimiçi/Çevrimdışı Ayarlar ve İstatistikler sayfası.
/// DESIGN_SPEC.md editoryal palet ve ikon kurallarına %100 uyumludur.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.appState});

  final AppState appState;

  void _showToast(BuildContext context, String msg, {bool isError = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
          backgroundColor: isError ? AppPalette.error : AppPalette.ink,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _editPlayerName(BuildContext context) async {
    final controller = TextEditingController(
      text: appState.profile.displayName ?? '',
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Oyuncu Adı'),
        content: TextField(
          controller: controller,
          maxLength: 24,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Ör. Fatih',
            helperText: 'Boş bırakırsan hesap adın veya Misafir Oyuncu görünür.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dCtx).pop(controller.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null) {
      await appState.updateDisplayName(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final rank = appState.currentRank;
        final nextStars = rank.nextStars;
        final rankProgress = rank.progressFor(appState.totalStars);
        final onlineNow = appState.isOnline;

        return Scaffold(
          backgroundColor: AppPalette.paper,
          body: SafeArea(
            child: Column(
              children: [
                // Üst gezinme çubuğu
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
                        tooltip: 'Kapat',
                      ),
                      const Expanded(
                        child: Text(
                          'Profil ve Ayarlar',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppPalette.ink,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () async {
                          final res =
                              await appState.refreshConnectivityAndDaily();
                          if (context.mounted) {
                            _showToast(
                              context,
                              res.message,
                              isError: !res.success,
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: onlineNow
                                ? AppPalette.card
                                : AppPalette.brassSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: onlineNow
                                  ? AppPalette.hairline
                                  : AppPalette.brassBorder,
                            ),
                          ),
                          child: Text(
                            appState.offlineOnlyMode
                                ? 'Çevrimdışı Mod'
                                : (onlineNow ? 'Çevrimiçi' : 'Çevrimdışı'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: onlineNow
                                  ? AppPalette.correct
                                  : AppPalette.brass,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. PROFİL ÜST KARTI (Deep Ink)
                        _ProfileHeroCard(
                          appState: appState,
                          rankLevel: rank.level,
                          rankTitle: rank.title,
                          nextStars: nextStars,
                          rankProgress: rankProgress,
                          onEditName: () => _editPlayerName(context),
                        ),
                        const SizedBox(height: 14),

                        // 2. HESAP & İLERLEME KORUMA (Opsiyonel Google + Senkronizasyon Sepeti)
                        const _SectionHeader(
                          title: 'Hesap ve İlerleme Koruma',
                          trailing: 'Opsiyonel',
                        ),
                        const SizedBox(height: 8),
                        _AccountCloudCard(
                          appState: appState,
                          onToast: (msg, {isError = false}) =>
                              _showToast(context, msg, isError: isError),
                        ),
                        const SizedBox(height: 16),

                        // 3. ÇEVRİMDIŞI & ÇEVRİMİÇİ BAĞLANTI AYARLARI
                        Row(
                          children: [
                            const Expanded(
                              child: _SectionHeader(
                                title: 'Çevrimdışı ve Çevrimiçi Ayarlar',
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                final res = await appState
                                    .refreshConnectivityAndDaily();
                                if (context.mounted) {
                                  _showToast(
                                    context,
                                    res.message,
                                    isError: !res.success,
                                  );
                                }
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppPalette.brass,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Bağlantıyı Yenile',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _ConnectivitySettingsCard(appState: appState),
                        const SizedBox(height: 16),

                        // 4. KONSEPT PAKETLERİ İLERLEMESİ
                        const _SectionHeader(title: 'Konsept İlerlemesi'),
                        const SizedBox(height: 8),
                        _PackProgressCard(appState: appState),
                        const SizedBox(height: 16),

                        // 5. DETAYLI İSTATİSTİKLER
                        const _SectionHeader(title: 'Oyun İstatistikleri'),
                        const SizedBox(height: 8),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.7,
                          children: [
                            _MetricTile(
                              label: 'Çözülen Bulmaca',
                              value: '${appState.totalSolvedPuzzles}',
                            ),
                            _MetricTile(
                              label: 'Toplam Yıldız',
                              value: '${appState.totalStars}',
                              highlight: true,
                            ),
                            _MetricTile(
                              label: 'Günlük Seri',
                              value: '${appState.dailyStreak} gün',
                            ),
                            _MetricTile(
                              label: 'Toplam Puan',
                              value: '${appState.score}',
                              highlight: true,
                            ),
                            _MetricTile(
                              label: 'En İyi Kombo',
                              value: '${appState.bestCombo}×',
                            ),
                            _MetricTile(
                              label: 'Dev Bulmaca',
                              value: '${appState.completedMegaCount}',
                            ),
                            _MetricTile(
                              label: 'Sprint Rekoru',
                              value: '${appState.bestSprintScore}',
                              highlight: true,
                            ),
                            _MetricTile(
                              label: 'EN Sözlük',
                              value: '${appState.learnedEnglishCount}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 6. SES & TİTREŞİM TERCİHLERİ
                        const _SectionHeader(title: 'Oyun Tercihleri'),
                        const SizedBox(height: 8),
                        Material(
                          color: AppPalette.card,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: AppPalette.hairline),
                          ),
                          child: Column(
                            children: [
                              SwitchListTile(
                                dense: true,
                                activeThumbColor: AppPalette.brass,
                                value: appState.hapticsEnabled,
                                onChanged: appState.toggleHaptics,
                                title: const Text(
                                  'Titreşim (Haptik)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.ink,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Tuş ve kutu seçiminde hafif titreşim',
                                  style: TextStyle(color: AppPalette.inkMuted),
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: AppPalette.hairline,
                              ),
                              SwitchListTile(
                                dense: true,
                                activeThumbColor: AppPalette.brass,
                                value: appState.soundEnabled,
                                onChanged: appState.toggleSound,
                                title: const Text(
                                  'Ses Efektleri',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.ink,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Tuş, kombo, ipucu ve kutlama sesleri',
                                  style: TextStyle(color: AppPalette.inkMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 7. HAKKINDA & İLETİŞİM (3. ve son izinli logo konumu)
                        const _SectionHeader(title: 'Uygulama Hakkında'),
                        const SizedBox(height: 8),
                        _AboutCard(
                          onCopied: () => _showToast(
                            context,
                            '${BrandConfig.contactEmail} panoya kopyalandı!',
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 8. YEREL İLERLEMEYİ SIFIRLA
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dCtx) => AlertDialog(
                                  title: const Text('İlerlemeyi Sıfırla?'),
                                  content: const Text(
                                    'Tüm çözülen seviyeler, yıldızlar ve günlük seri başlangıç durumuna dönecektir.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(dCtx).pop(false),
                                      child: const Text('Vazgeç'),
                                    ),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppPalette.error,
                                      ),
                                      onPressed: () =>
                                          Navigator.of(dCtx).pop(true),
                                      child: const Text('Sıfırla'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                await appState.resetAllProgress();
                                if (context.mounted) {
                                  _showToast(
                                    context,
                                    'Yerel ilerleme sıfırlandı.',
                                  );
                                }
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppPalette.error,
                            ),
                            child: const Text(
                              'Tüm İlerlemeyi Sıfırla',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: AppPalette.ink,
              letterSpacing: -0.1,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppPalette.inkMuted,
            ),
          ),
      ],
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.appState,
    required this.rankLevel,
    required this.rankTitle,
    required this.nextStars,
    required this.rankProgress,
    required this.onEditName,
  });

  final AppState appState;
  final int rankLevel;
  final String rankTitle;
  final int? nextStars;
  final double rankProgress;
  final VoidCallback onEditName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.ink,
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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: AppPalette.brassBright.withValues(alpha: 0.45),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  appState.playerInitials,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppPalette.brassBright,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            appState.playerDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: onEditName,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Düzenle',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.brassBright,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'S$rankLevel • $rankTitle • ${appState.isSignedIn ? "Bulut Bağlı" : "Misafir"}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                nextStars == null
                    ? 'En üst rütbe'
                    : 'Sonraki rütbe: ${appState.totalStars}/$nextStars Yıldız',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.74),
                ),
              ),
              const Spacer(),
              Text(
                '${(rankProgress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.brassBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: rankProgress,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppPalette.brassBright,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  value: '${appState.coins}',
                  label: 'Altın',
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Expanded(
                child: _HeroStat(
                  value: '${appState.score}',
                  label: 'Puan',
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Expanded(
                child: _HeroStat(
                  value: '${appState.totalSolvedPuzzles}',
                  label: 'Çözülen',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w900,
            color: AppPalette.brassBright,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.68),
          ),
        ),
      ],
    );
  }
}

class _AccountCloudCard extends StatelessWidget {
  const _AccountCloudCard({
    required this.appState,
    required this.onToast,
  });

  final AppState appState;
  final void Function(String msg, {bool isError}) onToast;

  @override
  Widget build(BuildContext context) {
    final user = appState.signedInUser;
    final busy = appState.isAuthBusy || appState.isSyncing;
    final status = appState.syncStatus;
    final pendingItems = appState.syncBasket.recentItems(limit: 3);

    final statusColor = switch (status) {
      SyncStatus.synced => AppPalette.correct,
      SyncStatus.offlinePending ||
      SyncStatus.pendingOnline ||
      SyncStatus.syncing =>
        AppPalette.brass,
      _ => AppPalette.inkMuted,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: user != null ? AppPalette.brassBorder : AppPalette.hairline,
        ),
      ),
      child: user == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Misafir Modu',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  appState.syncStatusLabelTr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
                if (appState.hasPendingSync) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.paper,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppPalette.hairline),
                    ),
                    child: Text(
                      'Cihazda ${appState.pendingSyncCount} yerel kayıt saklanıyor. Google ile bağlandığında tüm ilerlemen kaybolmadan buluta aktarılır.',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.inkSoft,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final res =
                                await appState.signInWithGoogleAndSync();
                            onToast(res.message, isError: !res.success);
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.ink,
                      foregroundColor: AppPalette.brassBright,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppPalette.brassBright,
                            ),
                          )
                        : const Text(
                            'Google ile Bağla & Yedekle',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
                if (BrandConfig.enableFacebookSignIn) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: busy
                          ? null
                          : () async {
                              final res =
                                  await appState.signInWithFacebookAndSync();
                              onToast(res.message, isError: !res.success);
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppPalette.ink,
                        backgroundColor: AppPalette.paper,
                        side: const BorderSide(
                          color: AppPalette.hairlineStrong,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Facebook ile Bağla & Yedekle',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppPalette.ink,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.initials,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.brassBright,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppPalette.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppPalette.cardMuted,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  user.provider.labelTr,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.inkSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            appState.syncStatusLabelTr,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (appState.hasPendingSync) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                    decoration: BoxDecoration(
                      color: AppPalette.brassSoft,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AppPalette.brassBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SENKRONİZASYON SEPETİ • ${appState.pendingSyncCount} BEKLEYEN',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: AppPalette.brass,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...pendingItems.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '• ${item.summaryTr}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'İnternet bağlantısı sağlandığında ilerlemen kaybolmadan otomatik buluta aktarılır.',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppPalette.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 11),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final res = await appState.syncCloudNow();
                                onToast(res.message, isError: !res.success);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppPalette.ink,
                          side: const BorderSide(
                            color: AppPalette.hairlineStrong,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          appState.hasPendingSync
                              ? 'Sepeti Eşitle'
                              : 'Şimdi Yedekle',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final res = await appState.signOutAccount();
                                onToast(res.message);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppPalette.inkSoft,
                          side: const BorderSide(color: AppPalette.hairline),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Çıkış Yap',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Hesabı Kalıcı Olarak Sil?'),
                                content: const Text(
                                  'Hesap bağlantın, buluttaki oyun yedeğin ve cihazdaki verilerin kalıcı olarak silinecek. Bu işlem geri alınamaz.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dCtx).pop(false),
                                    child: const Text('Vazgeç'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppPalette.error,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(dCtx).pop(true),
                                    child: const Text('Kalıcı Sil'),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true) {
                              final res =
                                  await appState.deleteAccountAndCloudData();
                              onToast(res.message, isError: !res.success);
                            }
                          },
                    style: TextButton.styleFrom(
                      foregroundColor: AppPalette.error,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text(
                      'Hesabı ve Bulut Verilerini Sil',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ConnectivitySettingsCard extends StatelessWidget {
  const _ConnectivitySettingsCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final offlineLocked = appState.offlineOnlyMode;

    return Material(
      color: AppPalette.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppPalette.hairline),
      ),
      child: Column(
        children: [
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: appState.offlineOnlyMode,
            onChanged: appState.toggleOfflineOnlyMode,
            title: const Text(
              'Çevrimdışı Mod (Yalnız Yerel)',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppPalette.ink,
              ),
            ),
            subtitle: const Text(
              'Tüm bulut isteklerini durdur; ilerleme cihazdaki sepette birikir',
              style: TextStyle(color: AppPalette.inkMuted),
            ),
          ),
          const Divider(height: 1, color: AppPalette.hairline),
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: appState.autoCloudSyncEnabled,
            onChanged: offlineLocked ? null : appState.toggleAutoCloudSync,
            title: Text(
              'Otomatik Bulut Eşitleme',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: offlineLocked ? AppPalette.inkMuted : AppPalette.ink,
              ),
            ),
            subtitle: const Text(
              'İnternet gelince Senkronizasyon Sepeti otomatik buluta gönderilir',
              style: TextStyle(color: AppPalette.inkMuted),
            ),
          ),
          const Divider(height: 1, color: AppPalette.hairline),
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: appState.liveDailyEnabled,
            onChanged: offlineLocked ? null : appState.toggleLiveDaily,
            title: Text(
              'Canlı Günün Bulmacası',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: offlineLocked ? AppPalette.inkMuted : AppPalette.ink,
              ),
            ),
            subtitle: Text(
              'Aktif kaynak: ${appState.dailySourceLabelTr} (çevrimdışıysa yerel havuz kullanılır)',
              style: const TextStyle(color: AppPalette.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackProgressCard extends StatelessWidget {
  const _PackProgressCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Column(
        children: List.generate(appState.packs.length, (index) {
          final pack = appState.packs[index];
          final done = appState.completedCountForPack(pack);
          final total = pack.levels.length;
          final stars = appState.starsForPack(pack);
          final maxStars = appState.maxStarsForPack(pack);
          final progress = total == 0 ? 0.0 : done / total;
          final numLabel = (index + 1).toString().padLeft(2, '0');

          return Padding(
            padding: EdgeInsets.only(
              bottom: index == appState.packs.length - 1 ? 0 : 11,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      numLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: AppPalette.brass,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pack.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.ink,
                        ),
                      ),
                    ),
                    Text(
                      '$done/$total • $stars/$maxStars Yıldız',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4.5,
                    backgroundColor: AppPalette.cardMuted,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppPalette.brass,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.onCopied});

  final VoidCallback onCopied;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppPalette.ink, width: 1.0),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.asset(
                    BrandConfig.iconAssetPath,
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${BrandConfig.appName} ${BrandConfig.versionLabel}',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: AppPalette.ink,
                      ),
                    ),
                    Text(
                      'Geliştirici: ${BrandConfig.developerName}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppPalette.hairline),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'İLETİŞİM & DESTEK',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppPalette.inkMuted,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      BrandConfig.contactEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.ink,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: BrandConfig.contactEmail),
                  );
                  onCopied();
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppPalette.brass,
                  backgroundColor: AppPalette.brassSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppPalette.brassBorder),
                  ),
                ),
                child: const Text(
                  'Kopyala',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: highlight ? AppPalette.brassBorder : AppPalette.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: highlight ? AppPalette.brass : AppPalette.ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppPalette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
