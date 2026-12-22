import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/puzzle_models.dart';
import '../state/game_controller.dart';

class CrosswordGrid extends StatefulWidget {
  const CrosswordGrid({
    super.key,
    required this.controller,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final GameController controller;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  State<CrosswordGrid> createState() => _CrosswordGridState();
}

class _CrosswordGridState extends State<CrosswordGrid> {
  final TransformationController _transformController =
      TransformationController();
  CellCoord? _lastFocusedCell;
  Size _lastViewportSize = Size.zero;
  double _currentScale = 1.0;
  /// Büyük ızgarada ilk açılış ölçeği (genişliğe sığdır) uygulandı mı?
  /// Sonraki alan değişimlerinde oyuncunun yakınlaştırması korunur.
  bool _scaleInitialized = false;

  int get _rows => widget.controller.puzzle.visibleBounds.rows;
  int get _cols => widget.controller.puzzle.visibleBounds.cols;

  bool get _isLargeGrid =>
      _rows > 9 || _cols > 9;

  double get _largeCellSize {
    final dim = math.max(
      _rows,
      _cols,
    );
    if (dim >= 18) return 34.0;
    if (dim >= 14) return 36.0;
    return 38.0;
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant CrosswordGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _lastFocusedCell = null;
      _currentScale = 1.0;
      _scaleInitialized = false;
      _transformController.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _transformController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!_isLargeGrid || _lastViewportSize == Size.zero) return;
    final sel = widget.controller.selectedCell;
    if (sel != _lastFocusedCell) {
      _lastFocusedCell = sel;
      _focusCell(sel, scale: _currentScale);
    }
  }

  void _focusCell(CellCoord cell, {required double scale}) {
    final bounds = widget.controller.puzzle.visibleBounds;
    const outerPadding = 7.0;
    const gap = 2.6;
    final cellSize = _largeCellSize;

    final boardW =
        cellSize * _cols + gap * (_cols - 1) + outerPadding * 2;
    final boardH =
        cellSize * _rows + gap * (_rows - 1) + outerPadding * 2;

    final cellCenterX =
        outerPadding + (cell.col - bounds.left) * (cellSize + gap) + cellSize / 2;
    final cellCenterY =
        outerPadding + (cell.row - bounds.top) * (cellSize + gap) + cellSize / 2;

    final vw = _lastViewportSize.width;
    final vh = _lastViewportSize.height;

    final scaledW = boardW * scale;
    final scaledH = boardH * scale;

    double tx = vw / 2 - cellCenterX * scale;
    double ty = vh / 2 - cellCenterY * scale;

    if (scaledW <= vw) {
      tx = (vw - scaledW) / 2;
    } else {
      tx = tx.clamp(vw - scaledW - 12, 12.0);
    }

    if (scaledH <= vh) {
      ty = (vh - scaledH) / 2;
    } else {
      ty = ty.clamp(vh - scaledH - 12, 12.0);
    }

    _currentScale = scale;
    final m = Matrix4.identity();
    m.storage[0] = scale;
    m.storage[5] = scale;
    m.storage[12] = tx;
    m.storage[13] = ty;
    _transformController.value = m;
  }

  /// Tahtayı ekran genişliğine sığdıran ölçek (en fazla 1.0).
  double _fitWidthScale() {
    const outerPadding = 7.0;
    const gap = 2.6;
    final cellSize = _largeCellSize;
    final boardW =
        cellSize * _cols + gap * (_cols - 1) + outerPadding * 2;
    final boardH =
        cellSize * _rows + gap * (_rows - 1) + outerPadding * 2;
    final byWidth = (_lastViewportSize.width - 8) / boardW;
    final byHeight = (_lastViewportSize.height - 8) / boardH;
    // Genişliğe sığdır; yükseklik de neredeyse sığıyorsa tamamını göster.
    final scale = byHeight >= byWidth * 0.9
        ? math.min(byWidth, byHeight)
        : byWidth;
    return scale.clamp(0.42, 1.0);
  }

  void _fitWholeBoard() {
    if (_lastViewportSize == Size.zero) return;
    const outerPadding = 7.0;
    const gap = 2.6;
    final cellSize = _largeCellSize;
    final boardW =
        cellSize * _cols + gap * (_cols - 1) + outerPadding * 2;
    final boardH =
        cellSize * _rows + gap * (_rows - 1) + outerPadding * 2;

    final fitScale = math
        .min(
          (_lastViewportSize.width - 8) / boardW,
          (_lastViewportSize.height - 8) / boardH,
        )
        .clamp(0.42, 1.0);
    final tx = (_lastViewportSize.width - boardW * fitScale) / 2;
    final ty = (_lastViewportSize.height - boardH * fitScale) / 2;

    setState(() {
      _currentScale = fitScale;
      final m = Matrix4.identity();
      m.storage[0] = fitScale;
      m.storage[5] = fitScale;
      m.storage[12] = tx;
      m.storage[13] = ty;
      _transformController.value = m;
    });
  }

  void _adjustZoom(double delta) {
    final next = (_currentScale + delta).clamp(0.45, 1.6);
    setState(() {
      _focusCell(widget.controller.selectedCell, scale: next);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Kareler ve tuşlar sabit boyutlu: yazı büyütme ayarı bunları taşırmasın.
    return MediaQuery.withNoTextScaling(
      child: Builder(builder: _buildScaled),
    );
  }

  Widget _buildScaled(BuildContext context) {

    return LayoutBuilder(
      builder: (context, constraints) {
        const double outerPadding = 7.0;
        const double outerBorder = 1.5;
        const double gap = 2.6;

        final inset = (outerPadding + outerBorder) * 2 + 1.0;
        final availW = math.max(40.0, constraints.maxWidth - inset);
        final availH = math.max(40.0, constraints.maxHeight - inset);

        final maxCellW = (availW - gap * (_cols - 1)) / _cols;
        final maxCellH = (availH - gap * (_rows - 1)) / _rows;
        // 10-12'lik tahta okunaklı boyda sığıyorsa yakınlaştırma çubuğuna
        // gerek yok; çubuk alt karelerin üstünü kapatıyordu.
        final fitsComfortably = math.max(_rows, _cols) <= 12 &&
            math.min(maxCellW, maxCellH) >= 32;

        if (_isLargeGrid && !fitsComfortably) {
          final vp = Size(constraints.maxWidth, constraints.maxHeight);
          if (_lastViewportSize != vp) {
            _lastViewportSize = vp;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _lastFocusedCell = widget.controller.selectedCell;
              // İlk açılışta tahta ekrana sığsın; sonradan ipucu kartı veya
              // kombo şeridi yüzünden alan değişince oyuncunun zoom'u korunsun.
              final scale =
                  _scaleInitialized ? _currentScale : _fitWidthScale();
              _scaleInitialized = true;
              _focusCell(widget.controller.selectedCell, scale: scale);
            });
          }

          final cellSize = _largeCellSize;
          final board = _buildBoardContainer(
            cellSize: cellSize,
            outerPadding: outerPadding,
            gap: gap,
          );

          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  transformationController: _transformController,
                  constrained: false,
                  minScale: 0.42,
                  maxScale: 1.75,
                  boundaryMargin: const EdgeInsets.all(60),
                  onInteractionEnd: (_) {
                    _currentScale =
                        _transformController.value.getMaxScaleOnAxis();
                  },
                  child: board,
                ),
              ),
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF181512).withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ZoomChipButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Uzaklaştır',
                        onTap: () => _adjustZoom(-0.2),
                      ),
                      _ZoomChipButton(
                        icon: Icons.fit_screen_rounded,
                        tooltip: 'Bulmacanın Tamamını Gör',
                        onTap: _fitWholeBoard,
                      ),
                      _ZoomChipButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Seçili Kelimeye Odaklan',
                        onTap: () => _focusCell(
                          widget.controller.selectedCell,
                          scale: 1.05,
                        ),
                      ),
                      _ZoomChipButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Yakınlaştır',
                        onTap: () => _adjustZoom(0.2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        // Küçük ızgaralar (5×5, 6×6) ekranı doldurmasın: kare boyutu üst
        // sınırlı. Alt sınır yok; kısa ekranlarda tahta her zaman sığar.
        final dim = math.max(_rows, _cols);
        final maxCell = dim <= 6 ? 52.0 : 46.0;
        final cellSize =
            math.max(4.0, math.min(math.min(maxCellW, maxCellH), maxCell));

        return Center(
          child: _buildBoardContainer(
            cellSize: cellSize,
            outerPadding: outerPadding,
            gap: gap,
          ),
        );
      },
    );
  }

  Widget _buildBoardContainer({
    required double cellSize,
    required double outerPadding,
    required double gap,
  }) {
    final bounds = widget.controller.puzzle.visibleBounds;
    final gridW = cellSize * _cols + gap * (_cols - 1);
    final gridH = cellSize * _rows + gap * (_rows - 1);

    return Container(
      padding: EdgeInsets.all(outerPadding),
      decoration: BoxDecoration(
        color: const Color(0xFF14110F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: SizedBox(
        width: gridW,
        height: gridH,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(_rows, (r) {
            return Padding(
              padding: EdgeInsets.only(bottom: r == _rows - 1 ? 0 : gap),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(_cols, (c) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: c == _cols - 1 ? 0 : gap,
                    ),
                    child: _buildCell(
                      r + bounds.top,
                      c + bounds.left,
                      cellSize,
                    ),
                  );
                }),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildCell(int r, int c, double size) {
    final controller = widget.controller;
    final puzzle = controller.puzzle;
    final active = puzzle.isActiveCell(r, c);
    final radius = (size * 0.14).clamp(4.0, 9.0);

    if (!active) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF282320),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: const Color(0xFF1C1816),
            width: 1.0,
          ),
        ),
      );
    }

    final isSelected =
        controller.selectedCell.row == r && controller.selectedCell.col == c;
    final inWord = controller.isInActiveEntry(r, c);
    final locked = controller.isLocked(r, c);
    final wrong = controller.isWrong(r, c);
    final inWrongWord = controller.isCellInWrongEntry(r, c);
    final inSolvedWord = controller.isCellInSolvedEntry(r, c);
    final letter = controller.letterAt(r, c) ?? '';
    final number = puzzle.isAnagram ? null : puzzle.numberAt(r, c);

    final recentId = controller.recentSolvedEntryId;
    final isFlashing = recentId != null &&
        ((puzzle.entryAt(r, c, controller.direction)?.id == recentId) ||
            (puzzle.entryAt(r, c, controller.direction.opposite)?.id == recentId));

    Color bgColor = Colors.white;
    Color textColor = const Color(0xFF181512);
    Color borderColor = const Color(0xFF9C948C);
    double borderWidth = 1.6;

    if (isFlashing) {
      bgColor = const Color(0xFFBBF7D0);
      borderColor = const Color(0xFF15803D);
      textColor = const Color(0xFF14532D);
      borderWidth = 2.4;
    } else if (isSelected && (wrong || (inWrongWord && !inSolvedWord))) {
      bgColor = const Color(0xFFB91C1C);
      borderColor = const Color(0xFFFDE68A);
      textColor = Colors.white;
      borderWidth = 2.5;
    } else if (wrong) {
      bgColor = const Color(0xFFFEE2E2);
      borderColor = const Color(0xFFDC2626);
      textColor = const Color(0xFFB91C1C);
      borderWidth = 2.3;
    } else if (isSelected) {
      bgColor = widget.primaryColor;
      borderColor = const Color(0xFFFDE68A);
      textColor = Colors.white;
      borderWidth = 2.5;
    } else if (inWrongWord && !inSolvedWord) {
      bgColor = const Color(0xFFFFF1F2);
      borderColor = const Color(0xFFE11D48);
      textColor = const Color(0xFF9F1239);
      borderWidth = 2.0;
    } else if (inWord && inSolvedWord) {
      bgColor = Color.alphaBlend(
        const Color(0xFF16A34A).withValues(alpha: 0.14),
        Color.alphaBlend(
          widget.primaryColor.withValues(alpha: 0.10),
          Colors.white,
        ),
      );
      borderColor = const Color(0xFF16A34A).withValues(alpha: 0.78);
      textColor = const Color(0xFF14532D);
      borderWidth = 1.9;
    } else if (inWord) {
      bgColor = Color.alphaBlend(
        widget.primaryColor.withValues(alpha: 0.17),
        Colors.white,
      );
      borderColor = widget.primaryColor.withValues(alpha: 0.78);
      borderWidth = 1.8;
    } else if (inSolvedWord) {
      bgColor = const Color(0xFFF0FDF4);
      borderColor = const Color(0xFF16A34A).withValues(alpha: 0.65);
      textColor = const Color(0xFF166534);
      borderWidth = 1.6;
    } else if (locked) {
      bgColor = const Color(0xFFFEF3C7);
      borderColor = const Color(0xFFD97706).withValues(alpha: 0.85);
      borderWidth = 1.7;
    }

    if (locked && !isSelected && !wrong && !isFlashing && !inSolvedWord) {
      textColor = widget.secondaryColor;
    }

    final numberFontSize = (size * 0.26).clamp(8.5, 13.5);
    final letterFontSize = (size * 0.51).clamp(14.0, 29.0);

    return SizedBox(
      width: size,
      height: size,
      child: GestureDetector(
        onTap: () => controller.selectCell(r, c),
        child: AnimatedScale(
          scale: isFlashing ? 1.09 : (isSelected ? 1.04 : 1.0),
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: isFlashing
                ? [
                    BoxShadow(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.50),
                      blurRadius: 10,
                      spreadRadius: 1.0,
                    ),
                  ]
                : isSelected
                    ? [
                        BoxShadow(
                          color: widget.primaryColor.withValues(alpha: 0.48),
                          blurRadius: 9,
                          spreadRadius: 0.6,
                        ),
                      ]
                    : null,
          ),
          child: Stack(
            children: [
              if (number != null)
                Positioned(
                  top: 1.5,
                  left: 3,
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontSize: numberFontSize,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                      color: isSelected
                          ? Colors.white
                          : inSolvedWord
                              ? const Color(0xFF166534)
                              : const Color(0xFF292524),
                    ),
                  ),
                ),
              if (wrong)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius - 1),
                    child: CustomPaint(
                      painter: _WrongCornerSlashPainter(
                        color: isSelected
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ),
              if (!wrong && inWrongWord && !inSolvedWord && !isSelected)
                Positioned(
                  top: 2.5,
                  right: 2.5,
                  child: Container(
                    width: (size * 0.13).clamp(4.5, 6.8),
                    height: (size * 0.13).clamp(4.5, 6.8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE11D48),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              if ((locked || inSolvedWord) && !isSelected && !wrong)
                Positioned(
                  top: 2.5,
                  right: 2.5,
                  child: Container(
                    width: (size * 0.11).clamp(3.8, 6.0),
                    height: (size * 0.11).clamp(3.8, 6.0),
                    decoration: BoxDecoration(
                      color: inSolvedWord
                          ? const Color(0xFF16A34A).withValues(alpha: 0.85)
                          : widget.primaryColor.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              Center(
                child: Padding(
                  padding: EdgeInsets.only(top: number != null ? size * 0.08 : 0),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: Tween<double>(begin: 0.65, end: 1.0).animate(anim),
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Text(
                      letter,
                      key: ValueKey<String>('${r}_${c}_$letter'),
                      style: TextStyle(
                        fontSize: letterFontSize,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        color: textColor,
                      ),
                    ),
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

class _WrongCornerSlashPainter extends CustomPainter {
  const _WrongCornerSlashPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final tri = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.38)
      ..close();
    canvas.drawPath(tri, Paint()..color = color);

    final slash = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.16, size.height * 0.84),
      Offset(size.width * 0.84, size.height * 0.16),
      slash,
    );
  }

  @override
  bool shouldRepaint(covariant _WrongCornerSlashPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ZoomChipButton extends StatelessWidget {
  const _ZoomChipButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 17, color: Colors.white),
        ),
      ),
    );
  }
}
