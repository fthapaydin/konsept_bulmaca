import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/puzzle_models.dart';

typedef AssetStringLoader = Future<String> Function(String key);

class LoadedPuzzleContent {
  const LoadedPuzzleContent({
    required this.packs,
    required this.dailyBank,
    required this.megaBank,
    required this.sprintBank,
    this.sundayBank,
    this.previousEdition = const {},
  });

  final List<ConceptPack> packs;
  final DailyBank dailyBank;
  final MegaBank megaBank;
  final SprintBank sprintBank;

  /// Pazar Eki havuzu (eski manifestlerde olmayabilir).
  final DailyBank? sundayBank;
  final Map<String, CrosswordPuzzle> previousEdition;
}

class PuzzleRepository {
  PuzzleRepository({AssetStringLoader? loader})
      : _loader = loader ?? rootBundle.loadString;

  final AssetStringLoader _loader;

  Future<LoadedPuzzleContent> loadAll() async {
    final manifestRaw = await _loader('assets/puzzles/manifest.json');
    final manifest = jsonDecode(manifestRaw) as Map<String, dynamic>;

    final packPaths = (manifest['packs'] as List<dynamic>).cast<String>();
    final packs = <ConceptPack>[];
    for (final path in packPaths) {
      final raw = await _loader(path);
      packs.add(ConceptPack.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    }

    final dailyPath = manifest['daily'] as String;
    final dailyRaw = await _loader(dailyPath);
    final dailyBank =
        DailyBank.fromJson(jsonDecode(dailyRaw) as Map<String, dynamic>);

    final megaPath = manifest['mega'] as String? ?? 'assets/puzzles/mega.json';
    final megaRaw = await _loader(megaPath);
    final megaBank =
        MegaBank.fromJson(jsonDecode(megaRaw) as Map<String, dynamic>);

    final sprintPath =
        manifest['sprint'] as String? ?? 'assets/puzzles/sprint.json';
    final sprintRaw = await _loader(sprintPath);
    final sprintBank =
        SprintBank.fromJson(jsonDecode(sprintRaw) as Map<String, dynamic>);

    final sundayPath = manifest['sunday'] as String?;
    DailyBank? sundayBank;
    if (sundayPath != null) {
      final sundayRaw = await _loader(sundayPath);
      sundayBank =
          DailyBank.fromJson(jsonDecode(sundayRaw) as Map<String, dynamic>);
    }

    final previous = <String, CrosswordPuzzle>{};
    final previousPath = manifest['previousEdition'] as String?;
    if (previousPath != null) {
      final raw = await _loader(previousPath);
      for (final json in jsonDecode(raw) as List<dynamic>) {
        final board = CrosswordPuzzle.fromJson(
          json as Map<String, dynamic>,
          edition: 1,
        );
        previous[board.id] = board;
      }
    }

    return LoadedPuzzleContent(
      previousEdition: previous,
      packs: packs,
      dailyBank: dailyBank,
      megaBank: megaBank,
      sprintBank: sprintBank,
      sundayBank: sundayBank,
    );
  }
}
