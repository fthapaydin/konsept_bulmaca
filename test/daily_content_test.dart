import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/services/puzzle_repository.dart';
import 'package:konsept_bulmaca/utils/turkish_text.dart';

Map<String, dynamic> _calendar(String name) =>
    jsonDecode(File('tools/$name.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the next 45 days are contiguous and avoid local and recent answers',
    () async {
      final content = await PuzzleRepository().loadAll();
      final boards = [
        for (final pack in content.packs) ...pack.levels,
        ...content.dailyBank.puzzles,
        ...content.sundayBank!.puzzles,
        for (final item in content.megaBank.items) item.puzzle,
        for (final item in content.sprintBank.items) item.puzzle,
      ];
      final seen = {
        for (final board in boards)
          for (final entry in board.entries) entry.answer,
      };
      final earlier = _calendar('firebase_daily_puzzles');
      final dates = earlier.keys.toList()..sort();
      for (final key in dates.reversed.take(30)) {
        final board = CrosswordPuzzle.fromJson(
          earlier[key] as Map<String, dynamic>,
        );
        seen.addAll(board.entries.map((e) => e.answer));
      }
      final previousCount = seen.length;
      final upcoming = _calendar('next_daily_puzzles');
      expect(upcoming, hasLength(45));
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
        for (final entry in board.entries) {
          expect(
            seen.add(entry.answer),
            isTrue,
            reason: '$key repeats ${entry.answer}',
          );
          expect(
            entry.answer.split('').every(TurkishText.validTrLetters.contains),
            isTrue,
          );
        }
      }
      expect(seen.length - previousCount, 286);
    },
  );
}
