// Mağaza görsellerinin ham ekranlarını gerçek uygulamadan alır.
//
//   flutter test tools/capture_store_screenshots_test.dart
//   python tools/compose_store_images.py
//
// Çıktı: build/store_raw/{phone,tablet_7,tablet_10}/ (geçici, commit'lenmez).
// Başlıklı ve ölçülü son görselleri ikinci komut store_listing/ altına yazar.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/core/brand/brand_config.dart';
import 'package:konsept_bulmaca/core/theme/app_theme.dart';
import 'package:konsept_bulmaca/features/notebook/word_notebook_screen.dart';
import 'package:konsept_bulmaca/features/sprint/mini_sprint_screen.dart';
import 'package:konsept_bulmaca/main.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/screens/background_gallery_screen.dart';
import 'package:konsept_bulmaca/screens/game_screen.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/services/storage_service.dart';
import 'package:konsept_bulmaca/state/app_state.dart';
import 'package:konsept_bulmaca/widgets/crossword_grid.dart';
import 'package:konsept_bulmaca/widgets/game_keyboard.dart';

const String _fontDir = r'C:\src\flutter\bin\cache\artifacts\material_fonts';
const String _outDir = 'build/store_raw';

/// Ekranın mantıksal boyutu ve kaç kat büyük kaydedileceği. Yükseklikler
/// compose_store_images.py içindeki 2048 px'lik ekran alanına denk gelir.
class _Device {
  const _Device(this.folder, this.size);
  final String folder;
  final Size size;
  double get scale => 2048 / size.height;
}

const _devices = [
  _Device('phone', Size(412, 860)),
  _Device('tablet_7', Size(600, 960)),
  _Device('tablet_10', Size(800, 1280)),
];

Future<void> _loadFonts() async {
  final roboto = FontLoader('Roboto');
  for (final name in ['regular', 'medium', 'bold', 'black']) {
    final bytes = File('$_fontDir\\roboto-$name.ttf').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons');
  final bytes = File('$_fontDir\\materialicons-regular.otf').readAsBytesSync();
  icons.addFont(Future.value(ByteData.sublistView(bytes)));
  await icons.load();
}

/// İlk [solved] kelimesi çözülmüş, yarım bırakılmış bir tahta kaydı.
PuzzleSaveState _halfSolved(CrosswordPuzzle puzzle, int solved, int seconds) {
  final letters = <String, String>{};
  for (final entry in puzzle.orderedEntries.take(solved)) {
    final chars = entry.answer.characters.toList();
    for (var i = 0; i < chars.length; i++) {
      final cell = entry.cells[i];
      letters['${cell.row},${cell.col}'] = chars[i];
    }
  }
  return PuzzleSaveState(
    puzzleId: puzzle.id,
    edition: puzzle.edition,
    letters: letters,
    elapsedSeconds: seconds,
  );
}

Future<AppState> _demoState(WidgetTester tester) async {
  final app = AppState(
    feedback: FeedbackService(enableAudioEngine: false),
    authService: const OfflineAuthService(),
    cloudSyncService: const NoOpCloudSyncService(),
    connectivityService: StaticConnectivityService(initialOnline: true),
    reminderService: const NoOpReminderService(),
    // Pazar: ana ekranda Pazar Eki de görünür.
    clock: () => DateTime(2027, 1, 3, 20, 30),
  );
  await tester.runAsync(() async {
    await app.initialize();
    for (final (id, count) in [
      ('yesilcam', 7),
      ('turkiye', 5),
      ('genel_kultur', 4),
      ('ingilizce', 6),
      ('anagram', 3),
    ]) {
      final pack = app.packs.firstWhere((p) => p.id == id);
      for (var i = 0; i < count; i++) {
        await app.completePuzzle(
          storageKey: pack.levels[i].id,
          finalState: PuzzleSaveState(
            puzzleId: pack.levels[i].id,
            edition: pack.levels[i].edition,
            elapsedSeconds: 74 + i * 21,
            completed: true,
          ),
          isDaily: false,
          sessionComboCoins: 10,
          sessionComboScore: 60,
          maxComboInSession: 4,
        );
      }
      if (id == 'ingilizce') {
        await app.recordLearnedEnglishWords([
          for (final level in pack.levels.take(count)) ...level.entries,
        ]);
      }
    }
    await app.recordSprintResult(sprintScore: 420, puzzlesSolved: 5, maxCombo: 4);
    for (final word in app.learnedEnglishWords.take(6).toList()) {
      if (word.word.length.isEven) await app.toggleWordFavorite(word.word);
    }
  });
  return app;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);
  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      StorageService.introSeenKey: true,
      StorageService.lastSeenBuildKey: BrandConfig.buildNumber,
    });
  });

  for (final device in _devices) {
    testWidgets('store screens: ${device.folder}', (tester) async {
      tester.view.physicalSize = device.size * device.scale;
      tester.view.devicePixelRatio = device.scale;
      addTearDown(tester.view.reset);

      final app = await _demoState(tester);
      final boundary = GlobalKey();

      Future<void> save(String name) async {
        final render = boundary.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await render.toImage(pixelRatio: device.scale);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$_outDir/${device.folder}/$name.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      Future<void> show(String name, Widget screen) async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              key: ValueKey(name),
              debugShowCheckedModeBanner: false,
              theme: AppPalette.buildTheme(),
              home: screen,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      }

      Future<void> showBoard(
        String name,
        CrosswordPuzzle puzzle,
        ConceptPack? pack,
        MegaPuzzleItem? mega,
        int solved,
        int seconds,
      ) async {
        await tester.runAsync(
          () => app.savePuzzleProgress(
            puzzle.id,
            _halfSolved(puzzle, solved, seconds),
          ),
        );
        await show(
          name,
          GameScreen(
            puzzle: puzzle,
            storageKey: puzzle.id,
            language: pack?.language ?? mega!.language,
            packTitle: pack?.name ?? puzzle.title,
            primaryColor: pack?.primaryColor ?? mega!.primaryColor,
            secondaryColor: pack?.secondaryColor ?? mega!.secondaryColor,
            surfaceColor: pack?.surfaceColor ?? mega!.surfaceColor,
            isDaily: false,
            appState: app,
            pack: pack,
            levelIndex: pack?.levels.indexOf(puzzle),
          ),
        );
        await save(name);
      }

      ConceptPack pack(String id) => app.packs.firstWhere((p) => p.id == id);

      final yesilcam = pack('yesilcam');
      await showBoard('bulmaca', yesilcam.levels[9], yesilcam, null, 5, 148);

      await tester.pumpWidget(
        RepaintBoundary(key: boundary, child: KonseptBulmacaApp(appState: app)),
      );
      await tester.pumpAndSettle();
      final home = tester.element(find.text(BrandConfig.appName).first);
      await tester.runAsync(
        () => precacheImage(const AssetImage(BrandConfig.iconAssetPath), home),
      );
      await tester.pumpAndSettle();
      await save('ana_ekran');

      final mega = app.megaBank!.items.last;
      await showBoard('dev_bulmaca', mega.puzzle, null, mega, 16, 612);

      final anagram = pack('anagram');
      await showBoard('anagram', anagram.levels[4], anagram, null, 6, 95);

      await show('kelime_defteri', WordNotebookScreen(appState: app));
      await save('kelime_defteri');

      await show('mini_sprint', MiniSprintScreen(appState: app));
      // Tur oynanırken görünsün: ilk iki kelimeyi klavyeden yaz.
      final board =
          tester.widget<CrosswordGrid>(find.byType(CrosswordGrid)).controller;
      final keyboard = find.byType(GameKeyboard);
      for (final entry in board.puzzle.orderedEntries.take(2)) {
        // Klavye dolu kareleri kendisi atlar; yalnızca boş harfler yazılır.
        board.selectEntry(entry);
        final missing = [
          for (final (i, char) in entry.answer.characters.indexed)
            if ((board.letterAt(entry.cells[i].row, entry.cells[i].col) ?? '')
                .isEmpty)
              char,
        ];
        for (final char in missing) {
          await tester.tap(
            find.descendant(of: keyboard, matching: find.text(char)),
          );
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      await tester.pump(const Duration(seconds: 2));
      await save('mini_sprint');

      await show('arka_planlar', BackgroundGalleryScreen(appState: app));
      await save('arka_planlar');

      await tester.runAsync(() => app.setThemeMode('dark'));
      final turkiye = pack('turkiye');
      await showBoard('koyu_tema', turkiye.levels[6], turkiye, null, 6, 203);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      app.dispose();
    });
  }
}
