// Modül ekranlarının görüntülerini üretir:
//   flutter test --update-goldens tools/capture_module_screenshots_test.dart
// Çıktı: tools/screenshots/modules/
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/core/brand/brand_config.dart';
import 'package:konsept_bulmaca/main.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/services/storage_service.dart';
import 'package:konsept_bulmaca/state/app_state.dart';

const String _fontDir = r'C:\src\flutter\bin\cache\artifacts\material_fonts';

Future<void> _loadFonts() async {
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
    await _loadFonts();
  });

  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      StorageService.introSeenKey: true,
      StorageService.lastSeenBuildKey: BrandConfig.buildNumber,
    });
  });

  testWidgets('Captures module screens', (tester) async {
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

    // Biraz ilerleme olsun ki kartlardaki sayaçlar boş görünmesin.
    final yesilcam = appState.packs.firstWhere((p) => p.id == 'yesilcam');
    final ingilizce = appState.packs.firstWhere((p) => p.id == 'ingilizce');
    await tester.runAsync(() async {
      for (final lvl in [...yesilcam.levels.take(3), ingilizce.levels.first]) {
        await appState.completePuzzle(
          storageKey: lvl.id,
          finalState: PuzzleSaveState(
            puzzleId: lvl.id,
            elapsedSeconds: 70,
            completed: true,
          ),
          isDaily: false,
          sessionComboCoins: 0,
          sessionComboScore: 0,
          maxComboInSession: 0,
        );
      }
      await appState.recordLearnedEnglishWords(ingilizce.levels.first.entries);
    });

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: KonseptBulmacaApp(appState: appState),
      ),
    );
    await tester.pumpAndSettle();

    // 1) Ana sayfa: modül kartlarının göründüğü yere kaydır.
    await tester.scrollUntilVisible(
      find.text('Anagram'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/modules/01_home_modules.png'),
    );

    // 2) Konsept Bulmaca modülü
    await tester.tap(find.text('Konsept Bulmaca'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/modules/02_konsept_module.png'),
    );
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();

    // 3) İngilizce Bulmaca modülü
    await tester.tap(find.text('İngilizce Bulmaca'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(boundaryKey),
      matchesGoldenFile('screenshots/modules/03_ingilizce_module.png'),
    );
  });
}
