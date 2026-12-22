import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsept_bulmaca/models/game_module.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/utils/turkish_text.dart';

void main() {
  late ConceptPack pack;
  final answers = <String>{};

  setUpAll(() {
    final raw = File('assets/puzzles/anagram.json').readAsStringSync();
    pack = ConceptPack.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  test('Anagram açık, 20 bölüm ve en az 7 kelime, artan sayı', () {
    expect(GameModule.anagram.comingSoon, isFalse);
    expect(pack.moduleId, GameModule.anagram.id);
    expect(pack.language, 'tr');
    expect(pack.levels, hasLength(20));
    expect(pack.levels.first.rows, 9);
    expect(pack.levels.first.entries, hasLength(7));
    expect(pack.levels.last.rows, 12);
    expect(pack.levels.first.letterPool.length, 5);
    expect(pack.levels.last.letterPool.length, 8);
    for (var i = 0; i < pack.levels.length; i++) {
      final board = pack.levels[i];
      expect(board.level, i + 1);
      expect(board.entries.length, greaterThanOrEqualTo(7));
      expect(board.rows, board.cols);
      if (i > 0) {
        expect(board.rows, greaterThanOrEqualTo(pack.levels[i - 1].rows));
        expect(board.entries.length,
            greaterThanOrEqualTo(pack.levels[i - 1].entries.length));
        expect(board.letterPool.length,
            greaterThanOrEqualTo(pack.levels[i - 1].letterPool.length));
      }
    }
  });

  test('Tek Türkçe harf havuzundan bütün cevaplar üretilebiliyor', () {
    for (final board in pack.levels) {
      expect(board.isAnagram, isTrue);
      expect(board.revealed, isEmpty);
      expect(
        board.letterPool.split('').every(TurkishText.validTrLetters.contains),
        isTrue,
      );
      for (final entry in board.entries) {
        expect(answers.add(entry.answer), isTrue, reason: entry.answer);
        expect(entry.clue, isEmpty);
        expect(board.canBuildAnagramWord(entry.answer), isTrue);
        expect(board.letterPool, isNot(entry.answer));
        expect(board.solutionAt(entry.row, entry.col), entry.answer[0]);
      }
      for (final word in board.bonusWords) {
        expect(board.canBuildAnagramWord(word), isTrue);
        expect(board.entries.any((entry) => entry.answer == word), isFalse);
      }
    }
    expect(answers, hasLength(213));
  });
}
