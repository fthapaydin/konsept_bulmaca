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
    this.calendar = const {},
    this.previousEditions = const {},
  });

  final List<ConceptPack> packs;
  final DailyBank dailyBank;
  final MegaBank megaBank;
  final SprintBank sprintBank;

  /// Pazar Eki havuzu (eski manifestlerde olmayabilir).
  final DailyBank? sundayBank;

  /// Tarihe bağlı günlükler (yyyy-MM-dd). Firestore'da o günün belgesi yoksa
  /// dönen yedek havuzdan önce bunlar oynanır.
  final Map<String, CrosswordPuzzle> calendar;
  /// Baskı numarası -> o baskıda kalan tahtalar (kimliğe göre).
  final Map<int, Map<String, CrosswordPuzzle>> previousEditions;
}

class PuzzleRepository {
  PuzzleRepository({AssetStringLoader? loader})
      : _loader = loader ?? rootBundle.loadString;

  final AssetStringLoader _loader;

  Future<LoadedPuzzleContent> loadAll() async {
    final manifestRaw = await _loader('assets/puzzles/manifest.json');
    final manifest = jsonDecode(manifestRaw) as Map<String, dynamic>;

    final packPaths = (manifest['packs'] as List<dynamic>).cast<String>();
    final previousPaths =
        manifest['previousEditions'] as Map<String, dynamic>? ?? const {};
    final megaPath = manifest['mega'] as String? ?? 'assets/puzzles/mega.json';
    final sprintPath =
        manifest['sprint'] as String? ?? 'assets/puzzles/sprint.json';
    final sundayPath = manifest['sunday'] as String?;
    final calendarPath = manifest['calendar'] as String?;

    final paths = [
      ...packPaths,
      manifest['daily'] as String,
      megaPath,
      sprintPath,
      ?sundayPath,
      ?calendarPath,
      ...previousPaths.values.cast<String>(),
    ];
    final raw = Map.fromIterables(paths, await Future.wait(paths.map(_loader)));
    Map<String, dynamic> decode(String path) =>
        jsonDecode(raw[path]!) as Map<String, dynamic>;

    return LoadedPuzzleContent(
      packs: [for (final path in packPaths) ConceptPack.fromJson(decode(path))],
      dailyBank: DailyBank.fromJson(decode(manifest['daily'] as String)),
      megaBank: MegaBank.fromJson(decode(megaPath)),
      sprintBank: SprintBank.fromJson(decode(sprintPath)),
      sundayBank:
          sundayPath == null ? null : DailyBank.fromJson(decode(sundayPath)),
      calendar: {
        if (calendarPath != null)
          for (final MapEntry(:key, :value) in decode(calendarPath).entries)
            key: CrosswordPuzzle.fromJson(value as Map<String, dynamic>),
      },
      previousEditions: {
        for (final MapEntry(:key, :value) in previousPaths.entries)
          int.parse(key): _previousBoards(int.parse(key), raw[value]!),
      },
    );
  }

  static Map<String, CrosswordPuzzle> _previousBoards(int edition, String raw) {
    final boards = <String, CrosswordPuzzle>{};
    for (final json in jsonDecode(raw) as List<dynamic>) {
      final board = CrosswordPuzzle.fromJson(
        json as Map<String, dynamic>,
        edition: edition,
      );
      boards[board.id] = board;
    }
    return boards;
  }
}
