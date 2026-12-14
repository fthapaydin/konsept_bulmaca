import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../models/puzzle_models.dart';
import '../state/game_controller.dart';

class ClueBanner extends StatelessWidget {
  const ClueBanner({
    super.key,
    required this.entry,
    required this.primaryColor,
    required this.onPrevious,
    required this.onNext,
    required this.onOpenAllClues,
    this.crossingEntry,
    this.letterPattern,
    this.solvedCount,
    this.totalCount,
    this.onSelectCrossing,
  });

  final PuzzleEntry? entry;
  final Color primaryColor;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onOpenAllClues;
  final PuzzleEntry? crossingEntry;
  final String? letterPattern;
  final int? solvedCount;
  final int? totalCount;
  final VoidCallback? onSelectCrossing;

  @override
  Widget build(BuildContext context) {
    final current = entry;
    final crossing = crossingEntry;
    final textScaler = MediaQuery.textScalerOf(context);
    // Soru kartı yüksekliği tüm kareler, soru uzunlukları ve kesişim durumları
    // boyunca sabit kalır; böylece her harf girişinde bulmaca tahtası büyümez
    // veya küçülmez.
    final headerHeight = (textScaler.scale(11.5) * 1.35 + 6).ceilToDouble();
    final clueAreaHeight = (textScaler.scale(15.0) * 1.3 * 3).ceilToDouble();
    final crossingLineHeight = (textScaler.scale(11.5) * 1.35).ceilToDouble();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final vx = details.primaryVelocity ?? 0;
        if (vx < -180) {
          onNext();
        } else if (vx > 180) {
          onPrevious();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppPalette.inkFill,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppPalette.brassBright.withValues(alpha: 0.36),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppPalette.ink.withValues(alpha: 0.16),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: onPrevious,
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppPalette.brassBright,
                    size: 26,
                  ),
                  tooltip: 'Önceki Soru',
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: InkWell(
                    onTap: onOpenAllClues,
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 2,
                      ),
                      child: current == null
                          ? SizedBox(
                              height: headerHeight + 5 + clueAreaHeight,
                              child: const Center(
                                child: Text(
                                  'Bir kare seç',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: headerHeight,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppPalette.brassBright,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${current.number} ${current.direction.labelTr}',
                                          style: TextStyle(
                                            color: AppPalette.ink,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        // Harf deseni ızgarada zaten görünüyor;
                                        // burada yalnızca uzunluk yeterli.
                                        child: Text(
                                          '${current.length} harf',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppPalette.brassBright,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 5),
                                SizedBox(
                                  height: clueAreaHeight,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      current.clue,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.0,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onNext,
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppPalette.brassBright,
                    size: 26,
                  ),
                  tooltip: 'Sonraki Soru',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            InkWell(
              onTap: crossing != null ? onSelectCrossing : onOpenAllClues,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(14),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(14),
                  ),
                ),
                child: SizedBox(
                  height: crossingLineHeight,
                  child: crossing != null
                      ? Row(
                          children: [
                            Text(
                              '${crossing.number} ${crossing.direction.labelTr}: ',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppPalette.brassBright,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                crossing.clue,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Kesişen soru yok · Tüm sorular için dokun',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.42),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ClueFilterTab { all, across, down, unsolved }

Future<void> showAllCluesSheet({
  required BuildContext context,
  required GameController controller,
  required Color primaryColor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppPalette.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _AllCluesSheet(
      controller: controller,
      primaryColor: primaryColor,
    ),
  );
}

class _AllCluesSheet extends StatefulWidget {
  const _AllCluesSheet({
    required this.controller,
    required this.primaryColor,
  });

  final GameController controller;
  final Color primaryColor;

  @override
  State<_AllCluesSheet> createState() => _AllCluesSheetState();
}

class _AllCluesSheetState extends State<_AllCluesSheet> {
  final GlobalKey _activeClueKey = GlobalKey();
  late _ClueFilterTab _selectedTab;

  @override
  void initState() {
    super.initState();
    final activeDir = widget.controller.activeEntry?.direction;
    if (activeDir == WordDirection.across) {
      _selectedTab = _ClueFilterTab.across;
    } else if (activeDir == WordDirection.down) {
      _selectedTab = _ClueFilterTab.down;
    } else {
      _selectedTab = _ClueFilterTab.all;
    }
    _scheduleScrollToActive(animate: false);
  }

  void _scheduleScrollToActive({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _activeClueKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.06,
          duration: animate ? const Duration(milliseconds: 220) : Duration.zero,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  String _progressPreview(PuzzleEntry entry) {
    final buf = StringBuffer();
    for (var i = 0; i < entry.cells.length; i++) {
      final c = entry.cells[i];
      final ch = widget.controller.letterAt(c.row, c.col);
      buf.write((ch != null && ch.isNotEmpty) ? ch : '·');
      if (i < entry.cells.length - 1) buf.write(' ');
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final puzzle = controller.puzzle;
    final primaryColor = widget.primaryColor;
    final activeEntry = controller.activeEntry;
    final activeId = activeEntry?.id;

    Widget buildEntryCard(PuzzleEntry entry) {
      final solved = controller.isEntrySolved(entry);
      final isActive = entry.id == activeId;
      final filledCount = entry.cells
          .where((c) => (controller.letterAt(c.row, c.col) ?? '').isNotEmpty)
          .length;

      return Padding(
        key: isActive ? _activeClueKey : ValueKey<String>('clue_${entry.id}'),
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: isActive
              ? AppPalette.brassSoft
              : AppPalette.card,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () {
              controller.selectEntry(entry);
              Navigator.of(context).pop();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isActive
                      ? primaryColor
                      : AppPalette.hairline,
                  width: isActive ? 1.8 : 1.0,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: CircleAvatar(
                      radius: 13.5,
                      backgroundColor: solved
                          ? AppPalette.correct
                          : isActive
                              ? primaryColor
                              : primaryColor.withValues(alpha: 0.14),
                      child: solved
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : Text(
                              '${entry.number}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: isActive ? Colors.white : primaryColor,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isActive)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppPalette.inkFill,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    '${entry.number} ${entry.direction.labelTr}',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppPalette.brassBright,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _progressPreview(entry),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppPalette.brass,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Text(
                          entry.clue,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight:
                                isActive ? FontWeight.w800 : FontWeight.w600,
                            color: solved ? AppPalette.inkMuted : AppPalette.ink,
                            height: 1.32,
                            decoration:
                                solved ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        if (!solved && !isActive)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _progressPreview(entry),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.brass,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '(${entry.length})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.inkMuted,
                        ),
                      ),
                      if (!solved && filledCount > 0 && !isActive)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '$filledCount/${entry.length}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppPalette.brass,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget buildSection(String title, List<PuzzleEntry> list) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
                color: primaryColor,
              ),
            ),
          ),
          ...list.map(buildEntryCard),
        ],
      );
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.68,
      minChildSize: 0.42,
      maxChildSize: 0.90,
      builder: (_, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppPalette.hairlineStrong,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      'Tüm Sorular',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.cardMuted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${controller.solvedWordsCount}/${puzzle.entries.length}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 21),
                    color: AppPalette.inkSoft,
                    tooltip: 'Kapat',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            // Yön sekmeleri — aktif sorunun yönü otomatik seçilir
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  _TabChip(
                    label: 'Yatay (${puzzle.acrossEntries.length})',
                    selected: _selectedTab == _ClueFilterTab.across,
                    onTap: () {
                      setState(() => _selectedTab = _ClueFilterTab.across);
                      _scheduleScrollToActive(animate: true);
                    },
                  ),
                  const SizedBox(width: 6),
                  _TabChip(
                    label: 'Dikey (${puzzle.downEntries.length})',
                    selected: _selectedTab == _ClueFilterTab.down,
                    onTap: () {
                      setState(() => _selectedTab = _ClueFilterTab.down);
                      _scheduleScrollToActive(animate: true);
                    },
                  ),
                  const SizedBox(width: 6),
                  _TabChip(
                    label: 'Kalanlar',
                    selected: _selectedTab == _ClueFilterTab.unsolved,
                    onTap: () {
                      setState(() => _selectedTab = _ClueFilterTab.unsolved);
                      _scheduleScrollToActive(animate: true);
                    },
                  ),
                  const SizedBox(width: 6),
                  _TabChip(
                    label: 'Tümü',
                    selected: _selectedTab == _ClueFilterTab.all,
                    onTap: () {
                      setState(() => _selectedTab = _ClueFilterTab.all);
                      _scheduleScrollToActive(animate: true);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_selectedTab == _ClueFilterTab.across)
                      buildSection('YATAY', puzzle.acrossEntries)
                    else if (_selectedTab == _ClueFilterTab.down)
                      buildSection('DİKEY', puzzle.downEntries)
                    else if (_selectedTab == _ClueFilterTab.unsolved) ...[
                      if (puzzle.acrossEntries
                          .any((e) => !controller.isEntrySolved(e)))
                        buildSection(
                          'KALAN YATAY',
                          puzzle.acrossEntries
                              .where((e) => !controller.isEntrySolved(e))
                              .toList(),
                        ),
                      if (puzzle.downEntries
                          .any((e) => !controller.isEntrySolved(e))) ...[
                        const SizedBox(height: 8),
                        buildSection(
                          'KALAN DİKEY',
                          puzzle.downEntries
                              .where((e) => !controller.isEntrySolved(e))
                              .toList(),
                        ),
                      ],
                    ] else ...[
                      buildSection('YATAY', puzzle.acrossEntries),
                      const SizedBox(height: 8),
                      buildSection('DİKEY', puzzle.downEntries),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? AppPalette.inkFill : AppPalette.card,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppPalette.ink : AppPalette.hairline,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? AppPalette.brassBright : AppPalette.inkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
