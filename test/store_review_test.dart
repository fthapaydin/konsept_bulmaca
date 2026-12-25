import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/screens/game_screen.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/leaderboard_service.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/services/store_review_service.dart';
import 'package:konsept_bulmaca/state/app_state.dart';
import 'package:konsept_bulmaca/state/game_controller.dart';
import 'package:konsept_bulmaca/widgets/completion_dialog.dart';
import 'package:konsept_bulmaca/widgets/crossword_grid.dart';

class _FakeReview implements StoreReviewService {
  bool available = true;
  bool fails = false;
  int requests = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> request() async {
    requests++;
    if (fails) throw StateError('Play yanıt vermedi');
  }
}

AppState _app(_FakeReview review) => AppState(
      feedback: FeedbackService(enableAudioEngine: false),
      authService: const OfflineAuthService(),
      cloudSyncService: const NoOpCloudSyncService(),
      connectivityService: StaticConnectivityService(initialOnline: true),
      reminderService: const NoOpReminderService(),
      leaderboardService: const NoOpLeaderboardService(),
      storeReviewService: review,
    );

/// Paketin [level]. bölümünü bitirip sonuç penceresini kapatır.
Future<void> _finish(AppState app, int level, {int hints = 0}) async {
  final puzzle = app.packs.first.levels[level];
  final reward = await app.completePuzzle(
    storageKey: puzzle.id,
    finalState: PuzzleSaveState(puzzleId: puzzle.id, hintsUsed: hints),
    isDaily: false,
  );
  await app.prepareStoreReview(reward);
  await app.requestStoreReviewIfReady();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('T-6 Play puan penceresi', () {
    test('üçüncü bulmacadan önce istenmez, sonra yalnızca bir kez istenir',
        () async {
      final review = _FakeReview();
      final app = _app(review);
      await app.initialize();
      await _finish(app, 0);
      await _finish(app, 1);
      expect(review.requests, 0);
      await _finish(app, 2);
      expect(review.requests, 1);
      await _finish(app, 3);
      expect(review.requests, 1);
      app.dispose();

      // Uygulama yeniden açılınca da, ilerleme sıfırlanınca da istenmez.
      final reopened = _app(review);
      await reopened.initialize();
      await _finish(reopened, 4);
      await reopened.resetAllProgress();
      for (var i = 0; i < 4; i++) {
        await _finish(reopened, i);
      }
      expect(review.requests, 1);
      reopened.dispose();
    });

    test('üç yıldızdan az bitişte istenmez', () async {
      final review = _FakeReview();
      final app = _app(review);
      await app.initialize();
      for (var i = 0; i < 4; i++) {
        await _finish(app, i, hints: 1);
      }
      expect(review.requests, 0);
      app.dispose();
    });

    test('Play yokken hak harcanmaz, hata oyunu bozmaz', () async {
      final review = _FakeReview()..available = false;
      final app = _app(review);
      await app.initialize();
      for (var i = 0; i < 3; i++) {
        await _finish(app, i);
      }
      expect(review.requests, 0);
      review
        ..available = true
        ..fails = true;
      await _finish(app, 3);
      expect(review.requests, 1);
      app.dispose();
    });

    for (final button in ['Sonraki Seviye', 'Seviyeler']) {
      testWidgets('"$button" sonuç penceresini kapatınca istenir',
          (tester) async {
        tester.view
          ..physicalSize = const Size(1080, 2280)
          ..devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final review = _FakeReview();
        final app = _app(review);
        await tester.runAsync(() async {
          await app.initialize();
          await _finish(app, 0);
          await _finish(app, 1);
        });

        final pack = app.packs.first;
        final puzzle = pack.levels[2];
        await tester.pumpWidget(MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GameScreen(
                    puzzle: puzzle,
                    storageKey: puzzle.id,
                    language: 'tr',
                    packTitle: 'Yeşilçam',
                    primaryColor: Colors.brown,
                    secondaryColor: Colors.amber,
                    surfaceColor: Colors.white,
                    isDaily: false,
                    appState: app,
                    pack: pack,
                    levelIndex: 2,
                  ),
                ),
              ),
              child: const Text('Aç'),
            ),
          ),
        ));
        await tester.tap(find.text('Aç'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        final GameController game =
            tester.widget<CrosswordGrid>(find.byType(CrosswordGrid)).controller;
        await tester.runAsync(() async {
          for (final entry in puzzle.entries) {
            final letters = entry.answer.characters.toList();
            for (var i = 0; i < letters.length && !game.isCompleted; i++) {
              final cell = entry.cells[i];
              if (game.letterAt(cell.row, cell.col) == letters[i]) continue;
              game.selectCell(cell.row, cell.col);
              await game.inputLetter(letters[i]);
            }
          }
          // Sonuç penceresi 280 ms sonra açılır; sayaç gerçek zamanda işler.
          await Future<void>.delayed(const Duration(milliseconds: 400));
        });
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(CompletionDialog), findsOneWidget);
        expect(find.text('Kusursuz'), findsOneWidget);
        expect(review.requests, 0, reason: 'Önce sonuç görülür');

        await tester.tap(find.text(button));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(review.requests, 1);
        expect(find.byType(CompletionDialog), findsNothing);
        expect(find.byType(GameScreen),
            button == 'Seviyeler' ? findsNothing : findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 10));
        app.dispose();
      });
    }
  });
}
