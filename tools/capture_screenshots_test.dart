import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/core/brand/brand_config.dart';
import 'package:konsept_bulmaca/features/notebook/word_notebook_screen.dart';
import 'package:konsept_bulmaca/features/sprint/mini_sprint_screen.dart';
import 'package:konsept_bulmaca/main.dart';
import 'package:konsept_bulmaca/models/background_models.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/screens/background_gallery_screen.dart';
import 'package:konsept_bulmaca/screens/daily_archive_screen.dart';
import 'package:konsept_bulmaca/screens/game_screen.dart';
import 'package:konsept_bulmaca/screens/mega_puzzles_screen.dart';
import 'package:konsept_bulmaca/screens/pack_levels_screen.dart';
import 'package:konsept_bulmaca/screens/profile_screen.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/services/storage_service.dart';
import 'package:konsept_bulmaca/state/app_state.dart';
import 'package:konsept_bulmaca/widgets/completion_dialog.dart';
import 'package:konsept_bulmaca/widgets/confetti_overlay.dart';
import 'package:konsept_bulmaca/widgets/game_keyboard.dart';
import 'package:konsept_bulmaca/widgets/rewards_center_sheet.dart';

const String _fontDir = r'C:\src\flutter\bin\cache\artifacts\material_fonts';

Future<void> _loadRealAndroidFonts() async {
  final roboto = FontLoader('Roboto');
  for (final name in [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]) {
    final bytes = File('$_fontDir\\$name').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await roboto.load();

  final icons = FontLoader('MaterialIcons');
  final iconBytes =
      File('$_fontDir\\materialicons-regular.otf').readAsBytesSync();
  icons.addFont(Future.value(ByteData.sublistView(iconBytes)));
  await icons.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadRealAndroidFonts();
  });

  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      StorageService.introSeenKey: true,
      StorageService.lastSeenBuildKey: BrandConfig.buildNumber,
    });
  });

  testWidgets('Captures crisp Android preview screenshots of Kareli screens',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appState = AppState(
      feedback: FeedbackService(enableAudioEngine: false),
      authService: const OfflineAuthService(),
      cloudSyncService: const NoOpCloudSyncService(),
      connectivityService: StaticConnectivityService(initialOnline: true),
      reminderService: const NoOpReminderService(),
    );
    await tester.runAsync(() => appState.initialize());

    final yesilcam = appState.packs.firstWhere((p) => p.id == 'yesilcam');
    final ingilizce = appState.packs.firstWhere((p) => p.id == 'ingilizce');
    final megaItems = appState.megaBank!.items;

    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await appState.completePuzzle(
          storageKey: yesilcam.levels[i].id,
          finalState: PuzzleSaveState(
            puzzleId: yesilcam.levels[i].id,
            elapsedSeconds: 58 + i * 14,
            completed: true,
          ),
          isDaily: false,
          sessionComboCoins: 35,
          sessionComboScore: 140,
          maxComboInSession: 3,
        );
      }
      await appState.completePuzzle(
        storageKey: ingilizce.levels[0].id,
        finalState: PuzzleSaveState(
          puzzleId: ingilizce.levels[0].id,
          elapsedSeconds: 64,
          completed: true,
        ),
        isDaily: false,
        sessionComboCoins: 15,
        sessionComboScore: 60,
        maxComboInSession: 2,
      );
      await appState.awardComboWord(
        comboCount: 3,
        coinsEarned: 35,
        scoreEarned: 220,
      );
      await appState.recordSprintResult(
        sprintScore: 420,
        puzzlesSolved: 3,

        maxCombo: 4,
      );
      // Populate English Word Notebook with mixed A1, A2, and B1 levels!
      await appState.recordLearnedEnglishWords([
        ...ingilizce.levels[1].entries,
        ...ingilizce.levels[17].entries,
        ...ingilizce.levels[0].entries,
      ]);
      final words = appState.learnedEnglishWords;
      if (words.length >= 4) {
        await appState.toggleWordFavorite(words[1].word);
        await appState.toggleWordFavorite(words[2].word);
      }
    });

    final boundaryKey = GlobalKey();
    Widget frame(Widget child) => RepaintBoundary(key: boundaryKey, child: child);

    // 0) Kareli Açılış (Splash) Ekranı — Siyah-Beyaz Gazete Logosu + FatalSoft Inc.
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('splash_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: const KareliSplashView(),
        ),
      ),
    );
    await tester.pump();
    final splashCtx = tester.element(find.text(BrandConfig.appName));
    await tester.runAsync(
      () => precacheImage(
        const AssetImage(BrandConfig.iconAssetPath),
        splashCtx,
      ),
    );
    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_00_splash.png'),
    );

    // 1) Kareli Ana Ekran (Yeni Logo + Mini Sprint + Kelime Defteri + Konseptler)
    await tester.pumpWidget(frame(KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_01_home.png'),
    );

    // 2) 90sn Mini Sprint (Hız Modu — Canlı 5x5 Tahta, 01:30 Geri Sayım ve Kombo HUD)
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('mini_sprint_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: MiniSprintScreen(appState: appState),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_10_mini_sprint.png'),
    );

    // 3) İngilizce Kelime Defteri (A1-B1 Öğrendiklerim + Favoriler + Kartla Çalış)
    await tester.pumpWidget(
      frame(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: WordNotebookScreen(appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_11_word_notebook.png'),
    );

    // 4) Yeşilçam Bulmacası — Artan Dinamik İpucu Fiyatı (10 -> 15 -> 25)
    final lvl4 = yesilcam.levels[3];
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('yesilcam_hint_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: GameScreen(
            key: ValueKey<String>(lvl4.id),
            puzzle: lvl4,
            storageKey: lvl4.id,
            language: yesilcam.language,
            packTitle: yesilcam.name,
            primaryColor: yesilcam.primaryColor,
            secondaryColor: yesilcam.secondaryColor,
            surfaceColor: yesilcam.surfaceColor,
            isDaily: false,
            appState: appState,
            pack: yesilcam,
            levelIndex: 3,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Tap 'Harf' twice (1st uses free ticket, 2nd pays 10 coins -> next badge shows 15!)
    await tester.tap(find.text('Harf'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    await tester.tap(find.text('Harf'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_02_yesilcam_game.png'),
    );

    // 4b) Hatalı Kelime & Kontrol Ekranı (Doğru Yeşil Kelime + Kırmızı Hata İşaretli Harf + Hata Bannerı)
    final lvlWrong = yesilcam.levels[1];
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('wrong_word_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: GameScreen(
            key: ValueKey<String>('wrong_${lvlWrong.id}'),
            puzzle: lvlWrong,
            storageKey: 'preview_wrong_${lvlWrong.id}',
            language: yesilcam.language,
            packTitle: yesilcam.name,
            primaryColor: yesilcam.primaryColor,
            secondaryColor: yesilcam.secondaryColor,
            surfaceColor: yesilcam.surfaceColor,
            isDaily: false,
            appState: appState,
            pack: yesilcam,
            levelIndex: 1,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final wKb = find.byType(GameKeyboard);
    // Solve 1st word cleanly in GREEN
    final goodWord = lvlWrong.orderedEntries[0];
    for (var i = 0; i < goodWord.cells.length; i++) {
      final cell = goodWord.cells[i];
      if (lvlWrong.isInitialRevealed(cell.row, cell.col)) continue;
      final ch = goodWord.answer.characters.elementAt(i);
      await tester.tap(find.descendant(of: wKb, matching: find.text(ch)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    // Fill 2nd word with 2 deliberate wrong letters to trigger instant error highlight!
    final badWord = lvlWrong.orderedEntries[1];
    var wrongTyped = 0;
    for (var i = 0; i < badWord.cells.length; i++) {
      final cell = badWord.cells[i];
      if (lvlWrong.isInitialRevealed(cell.row, cell.col)) continue;
      if (goodWord.containsCell(cell.row, cell.col)) continue;
      final realCh = badWord.answer.characters.elementAt(i);
      final tapCh = wrongTyped < 2 ? (realCh == 'Z' ? 'M' : 'Z') : realCh;
      wrongTyped++;
      await tester.tap(find.descendant(of: wKb, matching: find.text(tapCh)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    // Tap 'Kontrol' so exact wrong letters get the crisp red slash + corner triangle!
    await tester.tap(find.text('Kontrol'));
    await tester.pump(const Duration(milliseconds: 260));
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_05_wrong_word_check.png'),
    );

    // 5) Dev Bulmacalar Ekranı (12x12 -> 15x15 -> 20x20)
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('mega_arena_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: MegaPuzzlesScreen(appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_07_mega_arena.png'),
    );

    // 6) 15x15 Dev Bulmaca + Canlı 2x KOMBO Şeridi + Zoom Kontrolü
    final mega15 = megaItems[3];
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('mega15_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: GameScreen(
            key: ValueKey<String>(mega15.puzzle.id),
            puzzle: mega15.puzzle,
            storageKey: mega15.puzzle.id,
            language: mega15.language,
            packTitle: mega15.puzzle.title,
            primaryColor: mega15.primaryColor,
            secondaryColor: mega15.secondaryColor,
            surfaceColor: mega15.surfaceColor,
            isDaily: false,
            rewardMultiplier: mega15.rewardMultiplier,
            appState: appState,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final firstEntry = mega15.puzzle.orderedEntries.first;
    final secondEntry = mega15.puzzle.orderedEntries[1];
    final kbFinder = find.byType(GameKeyboard);
    for (var i = 0; i < firstEntry.cells.length; i++) {
      final cell = firstEntry.cells[i];
      if (mega15.puzzle.isInitialRevealed(cell.row, cell.col)) continue;
      final ch = firstEntry.answer.characters.elementAt(i);
      await tester.tap(find.descendant(of: kbFinder, matching: find.text(ch)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    for (var i = 0; i < secondEntry.cells.length; i++) {
      final cell = secondEntry.cells[i];
      if (mega15.puzzle.isInitialRevealed(cell.row, cell.col)) continue;
      if (firstEntry.containsCell(cell.row, cell.col)) continue;
      final ch = secondEntry.answer.characters.elementAt(i);
      await tester.tap(find.descendant(of: kbFinder, matching: find.text(ch)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pump(const Duration(milliseconds: 220));
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_08_mega_15x15_combo.png'),
    );

    // 7) Puan Mağazası (İpucu Paketleri & Puan-Altın Takası)
    await tester.pumpWidget(frame(KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.text(BrandConfig.appName));
    showRewardsCenterSheet(ctx, appState, initialTab: 1);
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_09_puan_shop.png'),
    );

    // 7b) Yeni Tam Ekran Profil & Ayarlar Sayfası (Üst görünüm: Profil Kartı + Hesap + Bağlantı Ayarları)
    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('profile_screen_app'),
          title: BrandConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: ProfileScreen(appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_12_profile_page.png'),
    );

    // 7c) Profil Sayfası alt bölüm (Oyun Tercihleri: Q/F Klavye, Klasik Gazete Modu, Kronometre + Hakkında & Gizlilik Linkleri)
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -820),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_12_stats_contact.png'),
    );

    // 7d) Google Bağlı + Çevrimdışı Senkronizasyon Sepeti Görünümü (Profil Sayfası)
    final previewAuth = _PreviewAuthService();
    final previewCloud = _PreviewCloudSyncService();
    final previewConn = StaticConnectivityService(initialOnline: true);
    final signedState = AppState(
      feedback: FeedbackService(enableAudioEngine: false),
      authService: previewAuth,
      cloudSyncService: previewCloud,
      connectivityService: previewConn,
      cloudPushDebounce: const Duration(milliseconds: 20),
    );
    await tester.runAsync(() async {
      await signedState.initialize();
      await signedState.signInWithGoogleAndSync();
      previewConn.setOnline(false);
      previewCloud.failNetwork = true;
      await signedState.completePuzzle(
        storageKey: yesilcam.levels[0].id,
        finalState: PuzzleSaveState(
          puzzleId: yesilcam.levels[0].id,
          elapsedSeconds: 48,
          completed: true,
        ),
        isDaily: false,
      );
      await signedState.awardComboWord(
        comboCount: 3,
        coinsEarned: 20,
        scoreEarned: 80,
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });

    await tester.pumpWidget(
      frame(
        MaterialApp(
          key: const ValueKey<String>('profile_basket_app'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: ProfileScreen(appState: signedState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_13_profile_signed_in_basket.png'),
    );
    signedState.dispose();

    // 8) Arka Plan Galerisi
    await tester.pumpWidget(
      frame(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: BackgroundGalleryScreen(appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_04_backgrounds.png'),
    );

    // 9) Kutlama Dialogu (Kombo Bonusu + Puan + Konfeti)
    await tester.pumpWidget(
      frame(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: Scaffold(
            backgroundColor: const Color(0xFF1F1C1A),
            body: Stack(
              fit: StackFit.expand,
              children: [
                const ConfettiOverlay(active: true),
                Center(
                  child: CompletionDialog(
                    title: 'Yeşilçam Klasikleri • Seviye 5',
                    wordCount: 7,
                    reward: CompletionReward(
                      stars: 3,
                      coinsEarned: 40,
                      comboCoinsEarned: 75,
                      scoreEarned: 420,
                      maxCombo: 4,
                      elapsedSeconds: 94,
                      isFirstCompletion: true,
                      newDailyStreak: null,
                      newlyUnlockedBackgrounds: [
                        BackgroundCatalog.byId('osmanli_cini'),
                      ],
                    ),
                    primaryColor: yesilcam.primaryColor,
                    hasNextLevel: true,
                    onNextLevel: () {},
                    onBackToMap: () {},
                    onShare: () {},
                    onApplyBackground: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_06_victory_confetti.png'),
    );

    // 10) Çevrimiçi Günlük Arşiv Ekranı
    await tester.pumpWidget(
      frame(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: DailyArchiveScreen(appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_14_daily_archive.png'),
    );

    // 11) Kategori Bölümleri — En Fazla 3 Açık Kota & Altınla Bölüm Açma
    await tester.runAsync(() => appState.unlockLevelWithCurrency(yesilcam, 4));
    await tester.pumpWidget(
      frame(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
          home: PackLevelsScreen(pack: yesilcam, appState: appState),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/screen_15_pack_levels_unlock.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    appState.dispose();
  });
}

class _PreviewAuthService implements AuthService {
  AuthUserInfo? _user;

  @override
  bool get isCloudAvailable => true;

  @override
  AuthUserInfo? get currentUser => _user;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthResult> signInWithGoogle() async {
    _user = const AuthUserInfo(
      uid: 'preview_uid',
      displayName: 'Fatih Apaydın',
      email: 'fatalsoft.inc@gmail.com',
    );
    return AuthResult(success: true, message: 'OK', user: _user);
  }

  @override
  Future<void> signOut() async => _user = null;

  @override
  Future<AuthResult> deleteCurrentUser() async =>
      const AuthResult(success: true, message: 'OK');
}

class _PreviewCloudSyncService implements CloudSyncService {
  bool failNetwork = false;

  @override
  Future<CloudFetchResult> fetchProfileResult(String uid) async => failNetwork
      ? const CloudFetchResult(status: CloudFetchStatus.offlineOrError)
      : const CloudFetchResult(status: CloudFetchStatus.notFound);

  @override
  Future<bool> pushProfile(String uid, PlayerProfile profile) async =>
      !failNetwork;

  @override
  Future<bool> deleteCloudProfile(String uid) async => true;

  @override
  Future<Map<String, dynamic>?> fetchLiveDailyPuzzleJson(String dateKey) async =>
      null;

  @override
  Future<Map<String, Map<String, dynamic>>?> fetchDailyArchiveJson({
    required String upToDateKey,
    int limit = 31,
  }) async =>
      null;
}
