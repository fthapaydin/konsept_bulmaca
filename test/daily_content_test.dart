import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/services/puzzle_repository.dart';
import 'package:konsept_bulmaca/utils/turkish_text.dart';

Map<String, dynamic> _calendar(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the 90-day calendar is contiguous and avoids local and recent answers',
    () async {
      final content = await PuzzleRepository().loadAll();
      final boards = [
        for (final pack in content.packs) ...pack.levels,
        ...content.dailyBank.puzzles,
        ...content.sundayBank!.puzzles,
        for (final item in content.megaBank.items) item.puzzle,
        for (final item in content.sprintBank.items) item.puzzle,
      ];
      final local = {
        for (final board in boards)
          for (final entry in board.entries) entry.answer,
      };
      final earlier = _calendar('tools/firebase_daily_puzzles.json');
      final dates = earlier.keys.toList()..sort();
      // Arşiv 31 gün gösterir: son 30 günde geçen cevap yeniden gelmemeli.
      final recent = [
        for (final key in dates.skip(dates.length - 30))
          CrosswordPuzzle.fromJson(earlier[key] as Map<String, dynamic>)
              .entries
              .map((e) => e.answer)
              .toSet(),
      ];
      final upcoming = _calendar('assets/puzzles/calendar.json');
      expect(upcoming, hasLength(90));
      expect(content.calendar.keys, upcoming.keys);
      var date = DateTime.parse('${dates.last}T00:00:00Z');
      for (final key in upcoming.keys.toList()..sort()) {
        date = date.add(const Duration(days: 1));
        expect(key, TurkishText.dateKey(date));
        final board = CrosswordPuzzle.fromJson(
          upcoming[key] as Map<String, dynamic>,
        );
        expect(board.id, 'daily_$key');
        expect(board.rows, date.weekday >= DateTime.saturday ? 7 : 6);
        expect(board.cols, board.rows);
        final answers = <String>{};
        for (final entry in board.entries) {
          expect(
            answers.add(entry.answer) &&
                !local.contains(entry.answer) &&
                !recent.any((day) => day.contains(entry.answer)),
            isTrue,
            reason: '$key repeats ${entry.answer}',
          );
          expect(
            entry.answer.split('').every(TurkishText.validTrLetters.contains),
            isTrue,
          );
        }
        recent
          ..removeAt(0)
          ..add(answers);
      }
    },
  );
}
