/// Anagram modülünün içeriği (assets/puzzles/anagram.json).
///
/// Oyun ekranı henüz yok; modül ana sayfada "Yakında" olarak görünüyor.
/// İçerik `tools/generate_anagram.py` ile üretilir.
class AnagramWord {
  const AnagramWord({
    required this.answer,
    required this.letters,
    required this.clue,
    required this.category,
  });

  final String answer;

  /// Oyuncuya gösterilecek karışık harfler.
  final String letters;
  final String clue;
  final String category;

  factory AnagramWord.fromJson(Map<String, dynamic> json) => AnagramWord(
        answer: json['answer'] as String,
        letters: json['letters'] as String,
        clue: json['clue'] as String,
        category: json['category'] as String,
      );
}

class AnagramLevel {
  const AnagramLevel({
    required this.id,
    required this.level,
    required this.difficulty,
    required this.words,
  });

  final String id;
  final int level;
  final String difficulty;
  final List<AnagramWord> words;

  factory AnagramLevel.fromJson(Map<String, dynamic> json) => AnagramLevel(
        id: json['id'] as String,
        level: json['level'] as int,
        difficulty: json['difficulty'] as String,
        words: (json['words'] as List<dynamic>)
            .map((e) => AnagramWord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AnagramBank {
  const AnagramBank({
    required this.id,
    required this.name,
    required this.description,
    required this.levels,
  });

  static const assetPath = 'assets/puzzles/anagram.json';

  final String id;
  final String name;
  final String description;
  final List<AnagramLevel> levels;

  factory AnagramBank.fromJson(Map<String, dynamic> json) => AnagramBank(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        levels: (json['levels'] as List<dynamic>)
            .map((e) => AnagramLevel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
