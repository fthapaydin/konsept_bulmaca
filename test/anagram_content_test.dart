import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsept_bulmaca/models/anagram_models.dart';
import 'package:konsept_bulmaca/models/game_module.dart';

void main() {
  late AnagramBank bank;

  setUpAll(() {
    final raw = File(AnagramBank.assetPath).readAsStringSync();
    bank = AnagramBank.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  test('Anagram modülü ana sayfada "Yakında" olarak duruyor', () {
    expect(GameModule.anagram.comingSoon, isTrue);
  });

  test('Anagram içeriği 30 bölüm, her bölümde 8 kelime', () {
    expect(bank.levels, hasLength(30));
    for (final level in bank.levels) {
      expect(level.words, hasLength(8), reason: level.id);
    }
  });

  test('Karışık harfler cevabın harfleriyle aynı ama cevabın kendisi değil',
      () {
    for (final level in bank.levels) {
      for (final w in level.words) {
        expect(w.letters, isNot(w.answer), reason: w.answer);
        final a = w.answer.runes.toList()..sort();
        final l = w.letters.runes.toList()..sort();
        expect(l, a, reason: '${w.letters} / ${w.answer}');
        expect(w.clue.trim(), isNotEmpty);
      }
    }
  });

  test('Bir kelime iki kez çıkmıyor', () {
    final answers = [
      for (final level in bank.levels) ...level.words.map((w) => w.answer),
    ];
    expect(answers.toSet(), hasLength(answers.length));
  });
}
