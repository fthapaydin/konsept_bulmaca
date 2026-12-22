import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/game_module.dart';
import '../state/app_state.dart';

/// Tanıtım turundaki canlı sahneler. Hepsi [introStageSize] ölçüsünde çizilir,
/// ekrana göre bütün olarak büyür veya küçülür.
const Size introStageSize = Size(336, 440);

enum IntroCell { open, active, selected, solved, given, wrong }

/// KARE, KÖŞK, ELMA ve KOZA'dan oluşan küçük örnek bulmaca.
const List<String> _boardRows = ['KARE', 'Ö  L', 'Ş  M', 'KOZA'];
const Map<(int, int), String> _boardNumbers = {
  (0, 0): '1',
  (0, 3): '2',
  (3, 0): '3',
};

class IntroBoard extends StatelessWidget {
  const IntroBoard({
    super.key,
    required this.stateOf,
    this.letterOf,
    this.cellSize = 58,
  });

  /// Karenin görünümü. Renkler oyun ızgarasıyla aynıdır.
  final IntroCell Function(int row, int col) stateOf;

  /// Doğru harf yerine gösterilecek harf (boş kare için '').
  final String Function(int row, int col, String answer)? letterOf;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    final gap = cellSize * 0.05;
    return ExcludeSemantics(
      child: Container(
        padding: EdgeInsets.all(gap * 2),
        decoration: BoxDecoration(
          color: const Color(0xFF14110F),
          borderRadius: BorderRadius.circular(cellSize * 0.24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < _boardRows.length; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var c = 0; c < _boardRows[r].length; c++)
                    Padding(
                      padding: EdgeInsets.all(gap / 2),
                      child: _buildCell(r, c),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(int r, int c) {
    final answer = _boardRows[r][c];
    final radius = BorderRadius.circular(cellSize * 0.13);
    if (answer == ' ') {
      return Container(
        width: cellSize,
        height: cellSize,
        decoration: BoxDecoration(
          color: const Color(0xFF282320),
          borderRadius: radius,
        ),
      );
    }
    final (fill, border, text) = switch (stateOf(r, c)) {
      IntroCell.open => (
        Colors.white,
        const Color(0xFF9C948C),
        AppPalette.gridInk,
      ),
      IntroCell.active => (
        const Color(0xFFF0E1D7),
        const Color(0xFFBD7D4B),
        AppPalette.gridInk,
      ),
      IntroCell.selected => (
        AppPalette.gridAccent,
        const Color(0xFFFDE68A),
        Colors.white,
      ),
      IntroCell.solved => (
        const Color(0xFFF0FDF4),
        const Color(0xFF63C286),
        const Color(0xFF166534),
      ),
      IntroCell.given => (
        const Color(0xFFFEF3C7),
        const Color(0xFFE0912F),
        AppPalette.gridInk,
      ),
      IntroCell.wrong => (
        const Color(0xFFB91C1C),
        const Color(0xFFFDE68A),
        Colors.white,
      ),
    };
    final number = _boardNumbers[(r, c)];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: cellSize,
      height: cellSize,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: border, width: cellSize * 0.035),
      ),
      child: Stack(
        children: [
          if (number != null)
            Positioned(
              top: cellSize * 0.03,
              left: cellSize * 0.07,
              child: Text(
                number,
                style: TextStyle(
                  fontSize: cellSize * 0.22,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: text,
                ),
              ),
            ),
          Center(
            child: Text(
              letterOf?.call(r, c, answer) ?? answer,
              style: TextStyle(
                fontSize: cellSize * 0.48,
                height: 1,
                fontWeight: FontWeight.w900,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Oyundaki koyu soru kartının sade hâli.
class _ClueCard extends StatelessWidget {
  const _ClueCard({required this.tag, required this.clue, this.scale = 1});

  final String tag;
  final String clue;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppPalette.inkFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tag,
            style: TextStyle(
              fontSize: 12 * scale,
              fontWeight: FontWeight.w900,
              color: AppPalette.brassBright,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            clue,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16 * scale,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: AppPalette.onInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dokunulabilen küçük tuş (harf, ipucu ve seçenekler).
class _TapTile extends StatelessWidget {
  const _TapTile({
    required this.onTap,
    required this.child,
    this.height = 50,
    this.selected = false,
    this.semanticLabel,
  });

  final VoidCallback? onTap;
  final Widget child;
  final double height;
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      onTap: semanticLabel == null ? null : onTap,
      child: Material(
        color: selected ? AppPalette.inkFill : AppPalette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(
            color: selected ? AppPalette.inkFill : AppPalette.hairlineStrong,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
    );
  }
}

/// 1. sahne: eksik harfi yaz, iki kelime birden çözülsün.
class IntroWriteStage extends StatelessWidget {
  const IntroWriteStage({super.key, required this.typed, required this.onType});

  static const answer = 'E';
  static const _keys = ['S', 'A', 'E', 'T', 'İ'];

  /// Yazılan harf, henüz yazılmadıysa null.
  final String? typed;
  final ValueChanged<String> onType;

  bool get _done => typed == answer;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IntroBoard(
          stateOf: (r, c) {
            if (_done || r == 3 || c == 0 && r > 0) return IntroCell.solved;
            if ((r, c) == (0, 3)) {
              return typed == null ? IntroCell.selected : IntroCell.wrong;
            }
            return r == 0 ? IntroCell.active : IntroCell.open;
          },
          letterOf: (r, c, letter) => (r, c) == (0, 3) ? typed ?? '' : letter,
        ),
        const SizedBox(height: 14),
        const _ClueCard(
          tag: '1 YATAY · 4 harf',
          clue: 'Dört kenarı da eşit olan şekil',
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (i, key) in _keys.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _TapTile(
                  semanticLabel: '$key harfi',
                  onTap: _done ? null : () => onType(key),
                  child: Text(
                    key,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _done ? AppPalette.inkMuted : AppPalette.ink,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// 2. sahne: KOZA'nın ortadaki iki harfi boş, ipuçları gerçekten çalışır.
class IntroHintStage extends StatelessWidget {
  const IntroHintStage({
    super.key,
    required this.openedLetters,
    required this.onLetter,
    required this.onWord,
    required this.onCheck,
  });

  /// Açılan harf sayısı (0–2).
  final int openedLetters;
  final VoidCallback onLetter;
  final VoidCallback onWord;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final done = openedLetters >= 2;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IntroBoard(
          stateOf: (r, c) {
            if (r != 3 || c == 0 || c == 3 || done) return IntroCell.solved;
            if (c <= openedLetters) return IntroCell.given;
            return c == openedLetters + 1
                ? IntroCell.selected
                : IntroCell.active;
          },
          letterOf: (r, c, letter) =>
              r == 3 && (c == 1 || c == 2) && c > openedLetters ? '' : letter,
        ),
        const SizedBox(height: 14),
        const _ClueCard(
          tag: '3 YATAY · 4 harf',
          clue: 'İpek böceğinin ördüğü kılıf',
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _hint(
              'Harf',
              openedLetters == 0 ? '×1' : '${AppState.letterHintCost}',
              free: openedLetters == 0,
              onTap: done ? null : onLetter,
            ),
            const SizedBox(width: 8),
            _hint(
              'Kelime',
              '${AppState.wordHintCost}',
              onTap: done ? null : onWord,
            ),
            const SizedBox(width: 8),
            _hint('Kontrol', '×1', free: true, onTap: done ? null : onCheck),
          ],
        ),
      ],
    );
  }

  Widget _hint(
    String label,
    String cost, {
    bool free = false,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: _TapTile(
        semanticLabel:
            '$label ipucu, ${free ? 'bir hakkın var' : '$cost altın'}',
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: onTap == null ? AppPalette.inkMuted : AppPalette.ink,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: free ? AppPalette.correctSoft : AppPalette.brassSoft,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                cost,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: free ? AppPalette.correct : AppPalette.brass,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3. sahne: her oyun kendi küçük görüntüsüyle.
class IntroModesStage extends StatelessWidget {
  const IntroModesStage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _ModeTile(
            title: GameModule.konsept.title,
            horizontal: true,
            subtitle: 'Yeşilçam\nTürkiye\nGenel kültür',
            visual: IntroBoard(
              cellSize: 25,
              stateOf: (r, c) => r == 0
                  ? IntroCell.active
                  : c == 0 || r == 3
                  ? IntroCell.solved
                  : IntroCell.open,
              letterOf: (r, c, letter) =>
                  c == 3 && r > 0 && r < 3 ? '' : letter,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _ModeTile(
                  title: GameModule.ingilizce.title,
                  visual: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'elma',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const _LetterTiles('APPLE', solved: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ModeTile(
                  title: GameModule.anagram.title,
                  visual: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LetterTiles('AZOK'),
                      SizedBox(height: 7),
                      _LetterTiles('KOZA', solved: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _ModeTile(
                  title: 'Mini Sprint',
                  visual: Text.rich(
                    TextSpan(
                      text: '90',
                      children: const [
                        TextSpan(text: ' sn', style: TextStyle(fontSize: 18)),
                      ],
                      style: TextStyle(
                        fontSize: 44,
                        height: 1,
                        letterSpacing: -1.5,
                        fontWeight: FontWeight.w900,
                        color: AppPalette.brass,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _ModeTile(
                  title: 'Dev Bulmacalar',
                  visual: SizedBox.square(
                    dimension: 80,
                    child: CustomPaint(painter: _DenseGridPainter(20)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.title,
    required this.visual,
    this.subtitle,
    this.horizontal = false,
  });

  final String title;
  final String? subtitle;
  final Widget visual;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: horizontal
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          title,
          maxLines: 1,
          style: TextStyle(
            fontSize: horizontal ? 18 : 14,
            fontWeight: FontWeight.w900,
            color: AppPalette.ink,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: AppPalette.inkSoft,
            ),
          ),
        ],
      ],
    );
    return Container(
      width: double.infinity,
      padding: horizontal
          ? const EdgeInsets.symmetric(horizontal: 18)
          : const EdgeInsets.fromLTRB(8, 10, 8, 11),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: horizontal
          ? Row(
              children: [
                Expanded(child: label),
                visual,
              ],
            )
          : Column(
              children: [
                Expanded(child: Center(child: visual)),
                label,
              ],
            ),
    );
  }
}

class _LetterTiles extends StatelessWidget {
  const _LetterTiles(this.word, {this.solved = false});

  final String word;
  final bool solved;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final letter in word.characters)
            Container(
              width: 25,
              height: 27,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: solved ? const Color(0xFFF0FDF4) : Colors.white,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: solved
                      ? const Color(0xFF63C286)
                      : const Color(0xFF9C948C),
                ),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 15,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: solved ? const Color(0xFF166534) : AppPalette.gridInk,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Harfsiz, sık dokulu bulmaca görüntüsü.
class _DenseGridPainter extends CustomPainter {
  const _DenseGridPainter(this.count);

  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()..color = const Color(0xFF14110F);
    final cell = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      frame,
    );
    const inset = 2.0;
    final step = (size.width - inset * 2) / count;
    for (var r = 0; r < count; r++) {
      for (var c = 0; c < count; c++) {
        // Gazete bulmacası gibi dönel bakışımlı, sabit bir desen.
        final block =
            (r * c + r + c) % 7 == 3 ||
            ((count - 1 - r) * (count - 1 - c) + 2 * (count - 1) - r - c) % 7 ==
                3;
        if (block) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            inset + c * step + 0.3,
            inset + r * step + 0.3,
            step - 0.6,
            step - 0.6,
          ),
          cell,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DenseGridPainter old) => old.count != count;
}

/// 4. sahne: günün gazetesi ve haftalık seri.
class IntroDailyStage extends StatelessWidget {
  const IntroDailyStage({super.key, required this.dateLabel});

  final String dateLabel;

  static const _days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppPalette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairlineStrong),
      ),
      child: Column(
        children: [
          Container(height: 2.5, color: AppPalette.ink),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Günün Bulmacası',
              style: TextStyle(
                fontSize: 32,
                height: 1.1,
                letterSpacing: -1,
                fontWeight: FontWeight.w900,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            dateLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppPalette.brass,
            ),
          ),
          const SizedBox(height: 9),
          Container(height: 1, color: AppPalette.ink),
          Expanded(
            child: Center(
              child: IntroBoard(
                cellSize: 42,
                stateOf: (r, c) => c == 0
                    ? IntroCell.solved
                    : r == 0
                    ? IntroCell.active
                    : IntroCell.open,
                letterOf: (r, c, letter) => c == 0 ? letter : '',
              ),
            ),
          ),
          Container(height: 1, color: AppPalette.hairlineStrong),
          const SizedBox(height: 12),
          Text(
            '5 günlük seri',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (final (i, day) in _days.indexed) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _day(day, done: i < 5, sunday: i == 6),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _day(String day, {required bool done, required bool sunday}) {
    return Container(
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: sunday
            ? AppPalette.inkFill
            : done
            ? AppPalette.correctSoft
            : AppPalette.cardMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: sunday
              ? AppPalette.inkFill
              : done
              ? const Color(0xFF63C286)
              : AppPalette.hairlineStrong,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              day,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: sunday
                    ? AppPalette.onInk
                    : done
                    ? AppPalette.correct
                    : AppPalette.inkSoft,
              ),
            ),
            if (sunday)
              const Text(
                '10×10',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.brassBright,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 5. sahne: tema ve yazı boyutu dokununca bütün uygulamada değişir.
class IntroLookStage extends StatelessWidget {
  const IntroLookStage({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ClueCard(
          tag: '2 DİKEY · 4 harf',
          clue: 'Amasya’nın ünlü meyvesi',
          scale: appState.textScaleFactor,
        ),
        const SizedBox(height: 30),
        _title('Yazı boyutu'),
        const SizedBox(height: 10),
        _choices(
          const {'normal': 'Normal', 'large': 'Büyük', 'xlarge': 'Çok Büyük'},
          selected: appState.textSizeSetting,
          onSelect: appState.setTextSize,
        ),
        const SizedBox(height: 28),
        _title('Tema'),
        const SizedBox(height: 10),
        _choices(
          const {'light': 'Açık', 'dark': 'Koyu', 'system': 'Telefona Göre'},
          selected: appState.themeModeSetting,
          onSelect: appState.setThemeMode,
        ),
      ],
    );
  }

  Widget _title(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w900,
      color: AppPalette.ink,
    ),
  );

  Widget _choices(
    Map<String, String> options, {
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    return Row(
      children: [
        for (final (i, option) in options.entries.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _TapTile(
              height: 54,
              selected: option.key == selected,
              onTap: () => onSelect(option.key),
              child: Text(
                option.value,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: option.key == selected
                      ? AppPalette.brassBright
                      : AppPalette.ink,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Sahnenin arkasındaki soluk kareli kâğıt.
class IntroPaperPainter extends CustomPainter {
  const IntroPaperPainter(this.line);

  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1;
    const step = 36.0;
    for (var x = step / 2; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = step / 2; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(IntroPaperPainter old) => old.line != line;
}
