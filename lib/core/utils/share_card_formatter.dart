import '../../models/puzzle_models.dart';
import '../../utils/turkish_text.dart';

/// Wordle tarzı spoilersız gazete küpürü paylaşım kartı üreticisi.
class ShareCardFormatter {
  const ShareCardFormatter._();

  static String formatPuzzleResult({
    required String headerLabel,
    required CrosswordPuzzle puzzle,
    required Set<String> hintOrLockedCells,
    required int elapsedSeconds,
    required int stars,
    required int maxCombo,
    required int hintsUsed,
    int? dailyStreak,
  }) {
    final buf = StringBuffer();
    buf.writeln('Kareli • $headerLabel');

    // Büyük 12x12+ dev tahtalar için kompakt satır özeti, <=9x9 için tam ızgara deseni
    if (puzzle.rows <= 9 && puzzle.cols <= 9) {
      for (var r = 0; r < puzzle.rows; r++) {
        final rowBuf = StringBuffer();
        for (var c = 0; c < puzzle.cols; c++) {
          if (!puzzle.isActiveCell(r, c)) {
            rowBuf.write('⬛');
          } else if (hintOrLockedCells.contains('$r,$c')) {
            rowBuf.write('🟨');
          } else {
            rowBuf.write('🟩');
          }
        }
        buf.writeln(rowBuf.toString());
      }
    } else {
      buf.writeln(puzzle.isAnagram
          ? '📰 ${puzzle.letterPool.length} harften ${puzzle.entries.length} kelime'
          : '📰 ${puzzle.gridSizeLabel} Dev Bulmaca • ${puzzle.entries.length} Kelime');
    }

    final starText = '★' * stars.clamp(1, 3) + '☆' * (3 - stars.clamp(1, 3));
    final parts = <String>[
      '⏱ ${TurkishText.formatDuration(elapsedSeconds)}',
      starText,
      if (maxCombo >= 2) '$maxCombo× Kombo',
      hintsUsed == 0 ? 'İpucusuz' : '$hintsUsed İpucu',
      if (dailyStreak != null && dailyStreak > 0) '$dailyStreak Gün Seri',
    ];
    buf.writeln(parts.join(' • '));
    buf.write('#Kareli #KareBulmaca');
    return buf.toString();
  }

  static String formatSprintResult({
    required int score,
    required int puzzlesSolved,
    required int wordsSolved,
    required int maxCombo,
    required bool isNewRecord,
  }) {
    final buf = StringBuffer();
    buf.writeln(
      isNewRecord
          ? 'Kareli • 90 sn Mini Sprint (yeni rekor)'
          : 'Kareli • 90 sn Mini Sprint',
    );
    final boxes = '🟩' * puzzlesSolved.clamp(1, 8);
    buf.writeln(boxes);
    final parts = <String>[
      '$score Puan',
      '$puzzlesSolved Bulmaca',
      '$wordsSolved Kelime',
      if (maxCombo >= 2) '$maxCombo× Kombo',
    ];
    buf.writeln(parts.join(' • '));
    buf.write('#Kareli #MiniSprint');
    return buf.toString();
  }
}
