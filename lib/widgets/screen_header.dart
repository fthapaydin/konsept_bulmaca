import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Alt ekranların ortak üst çubuğu: geri butonu, başlık, isteğe bağlı kısa
/// alt satır ve sağda birkaç eylem.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing = const <Widget>[],
    this.isDark = false,
    this.showDivider = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> trailing;
  final bool isDark;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? Colors.white : AppPalette.ink;
    final subColor = isDark ? Colors.white70 : AppPalette.inkMuted;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
      decoration: showDivider
          ? const BoxDecoration(
              color: AppPalette.paper,
              border: Border(bottom: BorderSide(color: AppPalette.hairline)),
            )
          : null,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            color: titleColor,
            tooltip: 'Geri',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: titleColor,
                    letterSpacing: -0.3,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: subColor,
                    ),
                  ),
              ],
            ),
          ),
          for (final w in trailing) ...[const SizedBox(width: 6), w],
        ],
      ),
    );
  }
}

/// Bakiyeyi gösteren tek, sade çip. Her ekranda en fazla bir kez kullanılır.
class CoinBalanceChip extends StatelessWidget {
  const CoinBalanceChip({
    super.key,
    required this.coins,
    this.isDark = false,
    this.onTap,
  });

  final int coins;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : AppPalette.brassSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppPalette.brassBright.withValues(alpha: 0.38)
              : AppPalette.brassBorder,
        ),
      ),
      child: Text(
        '$coins Altın',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          color: isDark ? AppPalette.brassBright : AppPalette.ink,
        ),
      ),
    );
    if (onTap == null) return chip;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: chip,
    );
  }
}
