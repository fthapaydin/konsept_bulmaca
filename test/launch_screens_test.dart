import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/core/brand/brand_config.dart';
import 'package:konsept_bulmaca/core/releases/release_notes.dart';
import 'package:konsept_bulmaca/main.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/screens/game_screen.dart';
import 'package:konsept_bulmaca/screens/home_screen.dart';
import 'package:konsept_bulmaca/screens/intro_tour_screen.dart';
import 'package:konsept_bulmaca/screens/whats_new_screen.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/leaderboard_service.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/services/storage_service.dart';
import 'package:konsept_bulmaca/state/app_state.dart';

const _notes = [
  ReleaseNote(build: 9, version: '1.0.8', items: [ReleaseItem('Dokuz', 'c')]),
  ReleaseNote(build: 8, version: '1.0.7', items: [ReleaseItem('Sekiz', 'b')]),
  ReleaseNote(build: 7, version: '1.0.6', items: [ReleaseItem('Yedi', 'a')]),
];

/// Eski sürümden kalan kayıt: profil var, tek seferlik ekran kaydı yok.
Map<String, Object> _oldPlayer() => {
      'konsept_bulmaca_profile_v1':
          jsonEncode(const PlayerProfile(coins: 200).toJson()),
    };

/// Uygulamanın yeni bir açılışı. Kayıtlar açılışlar arasında korunur.
Future<AppState> _launch(
  WidgetTester tester, {
  int build = 7,
  List<ReleaseNote> notes = _notes,
}) async {
  final app = AppState(
    feedback: FeedbackService(enableAudioEngine: false),
    authService: const OfflineAuthService(),
    cloudSyncService: const NoOpCloudSyncService(),
    connectivityService: StaticConnectivityService(initialOnline: true),
    reminderService: const NoOpReminderService(),
    leaderboardService: const NoOpLeaderboardService(),
    buildNumber: build,
    releaseNotes: notes,
  );
  await tester.runAsync(app.initialize);
  await tester.pumpWidget(KonseptBulmacaApp(key: UniqueKey(), appState: app));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _close(WidgetTester tester, AppState app) async {
  await tester.pumpWidget(const SizedBox.shrink());
  app.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('T-4: pubspec.yaml ve BrandConfig aynı sürümü gösterir', () {
    final version = RegExp(r'^version:\s*(\S+)', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync())!
        .group(1);
    expect(
      '${BrandConfig.versionLabel.substring(1)}+${BrandConfig.buildNumber}',
      version,
    );
  });

  test('sürüm notları en yeniden eskiye sıralı ve dolu', () {
    for (var i = 1; i < kReleaseNotes.length; i++) {
      expect(kReleaseNotes[i].build, lessThan(kReleaseNotes[i - 1].build));
    }
    for (final note in kReleaseNotes) {
      expect(note.items, isNotEmpty, reason: note.version);
    }
  });

  testWidgets('T-1: yeni oyuncu turu bir kez görür, Yenilikler çıkmaz',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    var app = await _launch(tester);
    expect(find.byType(IntroTourScreen), findsOneWidget);

    var pages = 1;
    while (find.text('Devam et').evaluate().isNotEmpty) {
      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();
      pages++;
    }
    expect(pages, 5);
    // Son buton ilk bulmacayı açar, geri tuşu ana ekrana döner.
    await tester.tap(find.text('İlk bulmacanı çöz'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(IntroTourScreen, skipOffstage: false), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);

    app = await _launch(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);
  });

  testWidgets('T-1: Geç turu kalıcı kapatır, yarıda kapanan tur sayılmaz',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    var app = await _launch(tester);
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    await _close(tester, app);

    app = await _launch(tester);
    expect(find.byType(IntroTourScreen), findsOneWidget);
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);

    app = await _launch(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);
  });

  testWidgets('T-1: geri tuşu önceki sayfaya döner, ilk sayfada turu kapatır',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = await _launch(tester);
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Harf'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Soruyu oku, eksik harfi aşağıdan seç.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);
  });

  testWidgets('T-5: denemeler çalışır ve hiçbir şey harcamaz', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = await _launch(tester);

    await tester.tap(find.text('S'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bu harf olmadı'), findsOneWidget);
    await tester.tap(find.text('E').last);
    await tester.pumpAndSettle();
    expect(find.text('İşte bu kadar'), findsOneWidget);

    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kontrol'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Burada yanlış yok'), findsOneWidget);
    await tester.tap(find.text('Harf'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Harf açıldı'), findsOneWidget);
    await tester.tap(find.text('Kelime'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kelime açıldı'), findsOneWidget);

    const fresh = PlayerProfile();
    expect(app.coins, fresh.coins);
    expect(app.letterHintTickets, fresh.letterHintTickets);
    expect(app.checkHintTickets, fresh.checkHintTickets);
    // Turda söylenen haklar gerçekten var.
    expect(fresh.letterHintTickets, 1);
    expect(fresh.checkHintTickets, 1);
    await _close(tester, app);
  });

  testWidgets('T-5: turda seçilen tema kalır, yeni oyuncu eski sayılmaz',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    var app = await _launch(tester);
    while (find.text('Devam et').evaluate().isNotEmpty) {
      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Koyu'));
    await tester.tap(find.text('Büyük'));
    await tester.pumpAndSettle();
    expect(app.isDarkTheme, isTrue);
    expect(app.textSizeSetting, 'large');
    await _close(tester, app); // tur bitmeden kapandı

    app = await _launch(tester);
    expect(find.byType(IntroTourScreen), findsOneWidget);
    expect(app.isDarkTheme, isTrue);
    await tester.tap(find.text('Geç'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.runAsync(() => app.setThemeMode('light'));
    await _close(tester, app);
  });

  testWidgets('T-2, T-3: güncelleyen oyuncu yalnızca Yenilikler’i bir kez görür',
      (tester) async {
    SharedPreferences.setMockInitialValues(_oldPlayer());
    var app = await _launch(tester);
    expect(find.byType(IntroTourScreen), findsNothing);
    expect(find.byType(WhatsNewScreen), findsOneWidget);
    expect(find.text('Yedi'), findsOneWidget);
    expect(find.text('Sekiz'), findsNothing, reason: 'yüklü sürümden yeni');
    await tester.tap(find.text('Oynamaya devam et'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(app.coins, 200);
    await _close(tester, app);

    app = await _launch(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);

    // İki sürüm atlayan güncelleme: ikisinin notu birlikte, yeni üstte.
    app = await _launch(tester, build: 9);
    expect(find.text('Yedi'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Dokuz')).dy,
      lessThan(tester.getTopLeft(find.text('Sekiz')).dy),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);

    // Notu olmayan sürümde ekran çıkmaz.
    app = await _launch(tester, build: 10);
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);
  });

  testWidgets('T-3: sıfırlama ve silinen profil ekranları geri getirmez',
      (tester) async {
    SharedPreferences.setMockInitialValues(_oldPlayer());
    var app = await _launch(tester);
    await tester.tap(find.text('Oynamaya devam et'));
    await tester.pumpAndSettle();
    await tester.runAsync(app.resetAllProgress);
    await tester.runAsync(StorageService().clearAll); // hesap silme yolu
    await _close(tester, app);

    app = await _launch(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await _close(tester, app);
  });

  testWidgets('küçük ekranda ve en büyük yazıda taşma olmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    SharedPreferences.setMockInitialValues({});
    var app = await _launch(tester);
    while (find.text('Devam et').evaluate().isNotEmpty) {
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();
    }
    expect(find.text('İlk bulmacanı çöz').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester, app);

    SharedPreferences.setMockInitialValues(_oldPlayer());
    app = await _launch(tester, notes: kReleaseNotes);
    expect(find.text('Oynamaya devam et').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester, app);
  });
}
