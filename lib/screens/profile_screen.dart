import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand/brand_config.dart';
import '../core/models/sync_basket.dart';
import '../core/theme/app_theme.dart';
import '../services/external_url_service.dart';
import '../state/app_state.dart';
import '../utils/turkish_text.dart';
import '../widgets/game_rules_sheet.dart';
import '../widgets/screen_header.dart';

/// Kareli tam ekran Profil, Hesap, Oyun Tercihleri ve İstatistikler sayfası.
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
          content: Text(
            msg,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: isError ? AppPalette.error : AppPalette.inkFill,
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
            helperText:
                'Boş bırakırsan hesap adın veya Misafir Oyuncu görünür.',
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
        return Scaffold(
          backgroundColor: AppPalette.paper,
          body: SafeArea(
            child: Column(
              children: [
                const ScreenHeader(
                  title: 'Profil ve Ayarlar',
                  showDivider: true,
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
                          onEditName: () => _editPlayerName(context),
                        ),
                        const SizedBox(height: 14),

                        // 2. HESAP & İLERLEME KORUMA (Opsiyonel Google + Senkronizasyon Sepeti)
                        _SectionHeader(
                          title: appState.isSignedIn
                              ? 'Bağlı Hesap'
                              : 'Hesabını Bağla',
                          trailing: null,
                        ),
                        const SizedBox(height: 8),
                        _AccountCloudCard(
                          appState: appState,
                          onToast: (msg, {isError = false}) =>
                              _showToast(context, msg, isError: isError),
                        ),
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
                          mainAxisExtent: 28 +
                              MediaQuery.textScalerOf(context).scale(36),
                          children: [
                            _MetricTile(
                              label: 'Günlük seri',
                              value: '${appState.dailyStreak} gün',
                            ),
                            _MetricTile(
                              label: 'En iyi kombo',
                              value: '${appState.bestCombo}×',
                            ),
                            _MetricTile(
                              label: 'Sprint rekoru',
                              value: '${appState.bestSprintScore}',
                            ),
                            _MetricTile(
                              label: 'İngilizce kelime',
                              value: '${appState.learnedEnglishCount}',
                            ),
                            _MetricTile(
                              label: 'Çözülen kelime',
                              value: '${appState.totalWordsSolved}',
                            ),
                            _MetricTile(
                              label: 'En hızlı çözüm',
                              value: appState.fastestSolveSeconds == null
                                  ? '—'
                                  : TurkishText.formatDuration(
                                      appState.fastestSolveSeconds!,
                                    ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // OYUN KURALLARI & YILDIZ SİSTEMİ
                        Material(
                          color: AppPalette.card,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: AppPalette.hairline),
                          ),
                          child: ListTile(
                            onTap: () => showGameRulesSheet(context),
                            title: Text(
                              'Oyun Kuralları & Yıldız Sistemi',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.ink,
                              ),
                            ),
                            subtitle: Text(
                              'Yıldız hesabı, kombo ve kategori kuralları',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppPalette.inkMuted,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: AppPalette.inkMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 5. OYUN TERCİHLERİ (Klavye, Klasik Gazete Modu, Kronometre)
                        const _SectionHeader(title: 'Oyun Tercihleri'),
                        const SizedBox(height: 8),
                        Material(
                          color: AppPalette.card,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: AppPalette.hairline),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Türkçe Klavye',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: AppPalette.ink,
                                            ),
                                          ),
                                          SizedBox(height: 1),
                                          Text(
                                            'Türkçe bulmacalarda Q veya F düzeni',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppPalette.inkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    _KeyboardLayoutToggle(
                                      useF: appState.useTurkishFKeyboard,
                                      onChanged:
                                          appState.toggleTurkishFKeyboard,
                                    ),
                                  ],
                                ),
                              ),
                              Divider(
                                height: 1,
                                color: AppPalette.hairline,
                              ),
                              SwitchListTile(
                                dense: true,
                                activeThumbColor: AppPalette.brass,
                                value: appState.instantWrongAlertEnabled,
                                onChanged: appState.toggleInstantWrongAlert,
                                title: Text(
                                  'Anında Hata Uyarısı',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.ink,
                                  ),
                                ),
                                subtitle: Text(
                                  'Kapalıysa hatalar yalnızca Kontrol ile gösterilir',
                                  style: TextStyle(color: AppPalette.inkMuted),
                                ),
                              ),
                              Divider(
                                height: 1,
                                color: AppPalette.hairline,
                              ),
                              SwitchListTile(
                                dense: true,
                                activeThumbColor: AppPalette.brass,
                                value: appState.showTimerEnabled,
                                onChanged: appState.toggleShowTimer,
                                title: Text(
                                  'Kronometreyi Göster',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.ink,
                                  ),
                                ),
                                subtitle: Text(
                                  'Oynarken süreyi göster',
                                  style: TextStyle(color: AppPalette.inkMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 6. GÖRÜNÜM (Tema & Yazı Boyutu)
                        const _SectionHeader(title: 'Görünüm'),
                        const SizedBox(height: 8),
                        _AppearanceCard(appState: appState),
                        const SizedBox(height: 16),

                        // 6. SES VE TİTREŞİM
                        const _SectionHeader(title: 'Ses ve Titreşim'),
                        const SizedBox(height: 8),
                        _SoundSettingsCard(appState: appState),
                        const SizedBox(height: 16),

                        // 6b. BİLDİRİMLER
                        const _SectionHeader(title: 'Bildirimler'),
                        const SizedBox(height: 8),
                        _ReminderCard(
                          appState: appState,
                          onToast: (msg) =>
                              _showToast(context, msg, isError: true),
                        ),
                        const SizedBox(height: 16),

                        // 6c. LİDERLİK TABLOSU
                        if (appState.isCloudAvailable) ...[
                          const _SectionHeader(title: 'Liderlik Tablosu'),
                          const SizedBox(height: 8),
                          _LeaderboardCard(appState: appState),
                          const SizedBox(height: 16),
                        ],

                        // 7. HAKKINDA, GİZLİLİK & İLETİŞİM
                        const _SectionHeader(title: 'Uygulama Hakkında'),
                        const SizedBox(height: 8),
                        _AboutCard(onToast: (msg) => _showToast(context, msg)),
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
                                    'Çözdüğün seviyeler, yıldızların ve serin silinecek.',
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
                                  _showToast(context, 'İlerleme sıfırlandı.');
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
            style: TextStyle(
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
            style: TextStyle(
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
  const _ProfileHeroCard({required this.appState, required this.onEditName});

  final AppState appState;
  final VoidCallback onEditName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroStat(value: '${appState.coins}', label: 'Altın'),
              ),
              Container(
                width: 1,
                height: 24,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Expanded(
                child: _HeroStat(value: '${appState.score}', label: 'Puan'),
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
  const _AccountCloudCard({required this.appState, required this.onToast});

  final AppState appState;
  final void Function(String msg, {bool isError}) onToast;

  @override
  Widget build(BuildContext context) {
    final user = appState.signedInUser;
    final busy = appState.isAuthBusy || appState.isSyncing;
    final status = appState.syncStatus;

    final statusColor = switch (status) {
      SyncStatus.synced => AppPalette.correct,
      SyncStatus.offlinePending ||
      SyncStatus.pendingOnline ||
      SyncStatus.syncing => AppPalette.brass,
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
                Text(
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
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final res = await appState
                                .signInWithGoogleAndSync();
                            if (res.cancelled) return;
                            onToast(res.message, isError: !res.success);
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.inkFill,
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
                            'Google ile Bağla',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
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
                        color: AppPalette.inkFill,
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
                                  style: TextStyle(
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
                                  'Google',
                                  style: TextStyle(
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
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final res = await appState.signOutAccount();
                            onToast(res.message);
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppPalette.ink,
                      side: BorderSide(color: AppPalette.hairlineStrong),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Çıkış Yap',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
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
                              final res = await appState
                                  .deleteAccountAndCloudData();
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

class _KeyboardLayoutToggle extends StatelessWidget {
  const _KeyboardLayoutToggle({required this.useF, required this.onChanged});

  final bool useF;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppPalette.cardMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LayoutOption(
            label: 'Q Klavye',
            selected: !useF,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 3),
          _LayoutOption(
            label: 'F Klavye',
            selected: useF,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _LayoutOption extends StatelessWidget {
  const _LayoutOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppPalette.inkFill : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? AppPalette.brassBright : AppPalette.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.onToast});

  final ValueChanged<String> onToast;

  Future<void> _openLegalLink(String title, String url) async {
    final opened = await ExternalUrlService.openOrCopy(url);
    if (!opened) {
      onToast('$title bağlantısı panoya kopyalandı.');
    }
  }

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
          Divider(height: 18, color: AppPalette.hairline),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'İletişim',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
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
                  onToast('E-posta adresi kopyalandı.');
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
                    side: BorderSide(color: AppPalette.brassBorder),
                  ),
                ),
                child: const Text(
                  'Kopyala',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          Divider(height: 18, color: AppPalette.hairline),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openLegalLink(
                    'Gizlilik Politikası',
                    BrandConfig.privacyPolicyUrl,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppPalette.ink,
                    side: BorderSide(color: AppPalette.hairlineStrong),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Gizlilik Politikası',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openLegalLink(
                    'Hesap ve Veri Silme',
                    BrandConfig.deleteAccountUrl,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppPalette.inkSoft,
                    side: BorderSide(color: AppPalette.hairline),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Hesap ve Veri Silme',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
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
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppPalette.hairline),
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
              color: AppPalette.ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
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

/// Ana ses, tuş sesleri, ses seviyesi ve titreşim ayarları.
class _SoundSettingsCard extends StatelessWidget {
  const _SoundSettingsCard({required this.appState});

  final AppState appState;

  static TextStyle get _titleStyle => TextStyle(
    fontWeight: FontWeight.w800,
    color: AppPalette.ink,
  );
  static TextStyle get _subtitleStyle =>
      TextStyle(color: AppPalette.inkMuted);

  @override
  Widget build(BuildContext context) {
    final soundOn = appState.soundEnabled;
    final volume = appState.soundVolume;
    return Material(
      color: AppPalette.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppPalette.hairline),
      ),
      child: Column(
        children: [
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: soundOn,
            onChanged: appState.toggleSound,
            secondary: Icon(
              soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: soundOn ? AppPalette.brass : AppPalette.inkMuted,
            ),
            title: Text('Sesler', style: _titleStyle),
            subtitle: Text(
              'Tüm oyun seslerini aç veya kapat',
              style: _subtitleStyle,
            ),
          ),
          Divider(height: 1, color: AppPalette.hairline),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
            child: Row(
              children: [
                Icon(
                  Icons.volume_down_rounded,
                  size: 20,
                  color: soundOn ? AppPalette.inkSoft : AppPalette.inkMuted,
                ),
                Expanded(
                  child: Slider(
                    value: volume,
                    divisions: 10,
                    label: '%${(volume * 100).round()}',
                    activeColor: AppPalette.brass,
                    onChanged: soundOn
                        ? (v) => appState.setSoundVolume(v, persist: false)
                        : null,
                    onChangeEnd: soundOn
                        ? (v) {
                            appState.setSoundVolume(v);
                            appState.feedback.previewSound();
                          }
                        : null,
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Text(
                    '%${(volume * 100).round()}',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: soundOn ? AppPalette.ink : AppPalette.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ses seviyesi',
                style: TextStyle(fontSize: 12, color: AppPalette.inkMuted),
              ),
            ),
          ),
          Divider(height: 1, color: AppPalette.hairline),
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: soundOn && appState.keySoundsEnabled,
            onChanged: soundOn ? appState.toggleKeySounds : null,
            title: Text('Tuş Sesleri', style: _titleStyle),
            subtitle: Text(
              'Harf yazarken ve silerken çıkan tık sesi',
              style: _subtitleStyle,
            ),
          ),
          Divider(height: 1, color: AppPalette.hairline),
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: appState.hapticsEnabled,
            onChanged: appState.toggleHaptics,
            title: Text('Titreşim', style: _titleStyle),
            subtitle: Text(
              'Tuşa basınca, kelime bulunca ve hata yapınca titreşim',
              style: _subtitleStyle,
            ),
          ),
        ],
      ),
    );
  }
}


/// Günün Bulmacası sıralamasına katılım (varsayılan kapalı).
class _LeaderboardCard extends StatelessWidget {
  const _LeaderboardCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final canUse = appState.canUseLeaderboard;
    final optIn = appState.leaderboardOptIn && canUse;
    final subtitle = !appState.isSignedIn
        ? 'Katılmak için Google ile giriş yapman gerekir'
        : !canUse
            ? 'Çevrimdışı modda sıralamaya katılamazsın'
            : optIn
                ? 'Görünen adın: ${appState.leaderboardName}. Kapatırsan tüm kayıtların silinir.'
                : 'İpucusuz çözdüğün günlük bulmacaların süresi, "${appState.leaderboardName}" adıyla listelenir';
    return Material(
      color: AppPalette.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppPalette.hairline),
      ),
      child: Column(
        children: [
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: optIn,
            onChanged: canUse ? appState.setLeaderboardOptIn : null,
            title: Text(
              'Sıralamaya Katıl',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: canUse ? AppPalette.ink : AppPalette.inkMuted,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(color: AppPalette.inkMuted),
            ),
          ),
          if (optIn && appState.profile.displayName == null) ...[
            Divider(height: 1, color: AppPalette.hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Text(
                'İpucu: Yukarıdan bir oyuncu adı belirlersen sıralamada o görünür.',
                style: TextStyle(fontSize: 12, color: AppPalette.inkMuted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Günlük hatırlatma bildirimi: aç/kapat ve saat seçimi.
class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.appState, required this.onToast});

  final AppState appState;
  final ValueChanged<String> onToast;

  Future<void> _toggle(bool value) async {
    final ok = await appState.setReminderEnabled(value);
    if (!ok) {
      onToast(
        'Bildirim izni verilmedi. Telefon ayarlarından Kareli için '
        'bildirimlere izin verebilirsin.',
      );
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: appState.reminderHour,
        minute: appState.reminderMinute,
      ),
      helpText: 'Hatırlatma saati',
      cancelText: 'Vazgeç',
      confirmText: 'Kaydet',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      await appState.setReminderTime(picked.hour, picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = appState.reminderEnabled;
    final titleStyle = TextStyle(
      fontWeight: FontWeight.w800,
      color: AppPalette.ink,
    );
    final subtitleStyle = TextStyle(color: AppPalette.inkMuted);
    return Material(
      color: AppPalette.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppPalette.hairline),
      ),
      child: Column(
        children: [
          SwitchListTile(
            dense: true,
            activeThumbColor: AppPalette.brass,
            value: enabled,
            onChanged: _toggle,
            secondary: Icon(
              enabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_rounded,
              color: enabled ? AppPalette.brass : AppPalette.inkMuted,
            ),
            title: Text('Günlük Hatırlatma', style: titleStyle),
            subtitle: Text(
              'Günün Bulmacası\'nı çözmediysen seçtiğin saatte haber verir',
              style: subtitleStyle,
            ),
          ),
          Divider(height: 1, color: AppPalette.hairline),
          ListTile(
            dense: true,
            enabled: enabled,
            onTap: enabled ? () => _pickTime(context) : null,
            title: Text(
              'Hatırlatma Saati',
              style: titleStyle.copyWith(
                color: enabled ? AppPalette.ink : AppPalette.inkMuted,
              ),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: enabled ? AppPalette.cardMuted : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppPalette.hairline),
              ),
              child: Text(
                appState.reminderTimeLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: enabled ? AppPalette.ink : AppPalette.inkMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tema (Açık / Koyu / Sistem) ve yazı boyutu seçimi.
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _settingTitle('Tema', 'Koyu tema akşam oynarken gözü yormaz'),
          const SizedBox(height: 8),
          _SegmentToggle(
            options: const {
              'light': 'Açık',
              'dark': 'Koyu',
              'system': 'Telefona Göre',
            },
            value: appState.themeModeSetting,
            onChanged: appState.setThemeMode,
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppPalette.hairline),
          const SizedBox(height: 12),
          _settingTitle(
            'Yazı Boyutu',
            'Sorular, menüler ve butonlar büyür; bulmaca kareleri aynı kalır',
          ),
          const SizedBox(height: 8),
          _SegmentToggle(
            options: const {
              'normal': 'Normal',
              'large': 'Büyük',
              'xlarge': 'Çok Büyük',
            },
            value: appState.textSizeSetting,
            onChanged: appState.setTextSize,
          ),
        ],
      ),
    );
  }

  Widget _settingTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: AppPalette.inkMuted),
        ),
      ],
    );
  }
}

/// Eşit genişlikte seçeneklerden oluşan basit segment seçici.
class _SegmentToggle extends StatelessWidget {
  const _SegmentToggle({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppPalette.cardMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Row(
        children: [
          for (final entry in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: entry.key == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(entry.key),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: entry.key == value
                          ? AppPalette.inkFill
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: entry.key == value
                            ? AppPalette.brassBright
                            : AppPalette.inkSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
