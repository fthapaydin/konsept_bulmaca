import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsept_bulmaca/main.dart';
import 'package:konsept_bulmaca/models/puzzle_models.dart';
import 'package:konsept_bulmaca/screens/game_screen.dart';
import 'package:konsept_bulmaca/screens/pack_levels_screen.dart';
import 'package:konsept_bulmaca/screens/profile_screen.dart';
import 'package:konsept_bulmaca/services/auth_service.dart';
import 'package:konsept_bulmaca/services/cloud_sync_service.dart';
import 'package:konsept_bulmaca/services/connectivity_service.dart';
import 'package:konsept_bulmaca/services/feedback_service.dart';
import 'package:konsept_bulmaca/services/reminder_service.dart';
import 'package:konsept_bulmaca/services/leaderboard_service.dart';
import 'package:konsept_bulmaca/widgets/game_rules_sheet.dart';
import 'package:konsept_bulmaca/state/app_state.dart';
import 'package:konsept_bulmaca/widgets/rewards_center_sheet.dart';

const String _fontDir = r'C:\src\flutter\bin\cache\artifacts\material_fonts';

Future<void> _fonts() async {
  final roboto = FontLoader('Roboto');
  for (final n in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
    roboto.addFont(Future.value(ByteData.sublistView(File('$_fontDir\\$n').readAsBytesSync())));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(Future.value(ByteData.sublistView(File('$_fontDir\\materialicons-regular.otf').readAsBytesSync())));
  await icons.load();
}

class _SignedAuth implements AuthService {
  AuthUserInfo? _u = const AuthUserInfo(uid: 'abcd1234', displayName: 'Gerçek Ad', email: 'x@example.com');
  @override
  bool get isCloudAvailable => true;
  @override
  AuthUserInfo? get currentUser => _u;
  @override
  Future<void> initialize() async {}
  @override
  Future<AuthResult> signInWithGoogle() async => AuthResult(success: true, message: '', user: _u);
  @override
  Future<void> signOut() async => _u = null;
  @override
  Future<AuthResult> deleteCurrentUser() async => const AuthResult(success: true, message: '');
}

class _Board implements LeaderboardService {
  @override
  Future<bool> submit({required String boardId, required String uid, required String name, required int seconds, required int stars}) async => true;
  @override
  Future<List<LeaderboardEntry>?> fetchTop(String boardId, {int limit = 50}) async => const [
        LeaderboardEntry(uid: 'u1', name: 'Kelimeci Nine', seconds: 71, stars: 3),
        LeaderboardEntry(uid: 'u2', name: 'Oyuncu 7F3A', seconds: 84, stars: 3),
        LeaderboardEntry(uid: 'u3', name: 'Bulmaca Kurdu', seconds: 102, stars: 2),
        LeaderboardEntry(uid: 'abcd1234', name: 'Oyuncu ABCD', seconds: 118, stars: 3),
        LeaderboardEntry(uid: 'u5', name: 'Hızlı Kalem', seconds: 140, stars: 2),
      ];
  @override
  Future<bool> deleteAllFor(String uid) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_fonts);
  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> run(WidgetTester tester, String tag, {required String theme, required String text, double height = 1784}) async {
    tester.view.physicalSize = Size(824, height);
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
    await tester.runAsync(() async {
      await appState.initialize();
      await appState.setThemeMode(theme);
      await appState.setTextSize(text);
      final y = appState.packs.firstWhere((p) => p.id == 'yesilcam');
      await appState.completePuzzle(
        storageKey: y.levels[0].id,
        finalState: PuzzleSaveState(puzzleId: y.levels[0].id, elapsedSeconds: 70, completed: true),
        isDaily: false, sessionComboCoins: 0, sessionComboScore: 0, maxComboInSession: 1,
      );
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    Future<void> shot(String name) async {
      await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_$name.png'));
    }
    await shot('home');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => ProfileScreen(appState: appState)));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await shot('profile');
    nav.pop();
    await tester.pumpAndSettle();
    final y = appState.packs.firstWhere((p) => p.id == 'yesilcam');
    nav.push(MaterialPageRoute<void>(builder: (_) => PackLevelsScreen(appState: appState, pack: y)));
    await tester.pumpAndSettle();
    await shot('levels');
    final lvl = y.levels[1];
    nav.push(MaterialPageRoute<void>(builder: (_) => GameScreen(
      puzzle: lvl, storageKey: lvl.id, language: y.language, packTitle: y.name,
      primaryColor: y.primaryColor, secondaryColor: y.secondaryColor, surfaceColor: y.surfaceColor,
      isDaily: false, appState: appState, pack: y, levelIndex: 1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('game');
    final ctx = tester.element(find.byType(GameScreen));
    showRewardsCenterSheet(ctx, appState);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot('rewards');
  }

  testWidgets('live switch', (tester) async {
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
    await tester.runAsync(appState.initialize);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => ProfileScreen(appState: appState)));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/live_profile_dark.png'));
    nav.pop();
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/live_home_dark.png'));
  });

  testWidgets('dark normal', (t) => run(t, 'dark', theme: 'dark', text: 'normal'));
  testWidgets('light xlarge', (t) => run(t, 'xl', theme: 'light', text: 'xlarge'));

  Future<void> reminder(WidgetTester tester, String tag, String theme) async {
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
    await tester.runAsync(() async {
      await appState.initialize();
      await appState.setThemeMode(theme);
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => ProfileScreen(appState: appState)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Hatırlatma Saati'), 300, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_reminder_off.png'));
    await tester.tap(find.text('Günlük Hatırlatma'));
    await tester.pumpAndSettle();
    expect(appState.reminderEnabled, isTrue);
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_reminder_on.png'));
    await tester.tap(find.text('Hatırlatma Saati'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_reminder_picker.png'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
  }

  testWidgets('reminder light', (t) => reminder(t, 'light', 'light'));
  testWidgets('reminder dark', (t) => reminder(t, 'dark', 'dark'));

  Future<void> sunday(WidgetTester tester, String tag, String theme) async {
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
      clock: () => DateTime(2026, 12, 13, 10),
    );
    await tester.runAsync(() async {
      await appState.initialize();
      await appState.setThemeMode(theme);
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_sunday_home.png'));
    await tester.tap(find.text('Haftanın büyük bulmacası'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_sunday_game.png'));
  }

  testWidgets('sunday light', (t) => sunday(t, 'light', 'light'));
  testWidgets('sunday dark', (t) => sunday(t, 'dark', 'dark'));

  Future<void> board(WidgetTester tester, String tag, String theme) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final appState = AppState(
      feedback: FeedbackService(enableAudioEngine: false),
      authService: _SignedAuth(),
      cloudSyncService: const NoOpCloudSyncService(),
      connectivityService: StaticConnectivityService(initialOnline: true),
      reminderService: const NoOpReminderService(),
      leaderboardService: _Board(),
      clock: () => DateTime(2026, 12, 11, 10),
    );
    await tester.runAsync(() async {
      await appState.initialize();
      await appState.setThemeMode(theme);
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_lb_home.png'));
    await tester.tap(find.text('Sıralama'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_lb_screen_out.png'));
    await tester.tap(find.text('Katıl'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_lb_screen_in.png'));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await tester.pumpAndSettle();
    nav.push(MaterialPageRoute<void>(builder: (_) => ProfileScreen(appState: appState)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Sıralamaya Katıl'), 300, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_lb_profile.png'));
  }

  testWidgets('board light', (t) => board(t, 'light', 'light'));
  testWidgets('board dark', (t) => board(t, 'dark', 'dark'));

  Future<void> narrow(WidgetTester tester, String tag, String text) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final appState = AppState(
      feedback: FeedbackService(enableAudioEngine: false),
      authService: const OfflineAuthService(),
      cloudSyncService: const NoOpCloudSyncService(),
      connectivityService: StaticConnectivityService(initialOnline: true),
      reminderService: const NoOpReminderService(),
      clock: () => DateTime(2026, 12, 13, 10),
    );
    await tester.runAsync(() async {
      await appState.initialize();
      await appState.setTextSize(text);
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: KonseptBulmacaApp(appState: appState)));
    await tester.pumpAndSettle();
    Future<void> shot(String n) => expectLater(find.byKey(key), matchesGoldenFile('tmp_shots/${tag}_$n.png'));
    await shot('home1');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await shot('home2');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await shot('home3');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final y = appState.packs.firstWhere((p) => p.id == 'yesilcam');
    nav.push(MaterialPageRoute<void>(builder: (_) => PackLevelsScreen(appState: appState, pack: y)));
    await tester.pumpAndSettle();
    await shot('levels');
    final lvl = y.levels[0];
    nav.push(MaterialPageRoute<void>(builder: (_) => GameScreen(
      puzzle: lvl, storageKey: lvl.id, language: y.language, packTitle: y.name,
      primaryColor: y.primaryColor, secondaryColor: y.secondaryColor, surfaceColor: y.surfaceColor,
      isDaily: false, appState: appState, pack: y, levelIndex: 0)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('game');
    final ctx = tester.element(find.byType(GameScreen));
    showGameRulesSheet(ctx);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot('rules');
  }

  testWidgets('narrow normal', (t) => narrow(t, 'n320', 'normal'));
  testWidgets('narrow xlarge', (t) => narrow(t, 'n320xl', 'xlarge'));
}
