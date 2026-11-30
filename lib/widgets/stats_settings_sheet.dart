import 'package:material_ui/material_ui.dart';
import '../screens/profile_screen.dart';
import '../state/app_state.dart';

/// Profil, İstatistikler, Hesap ve Çevrimiçi/Çevrimdışı Ayarlar sayfasını açar.
Future<void> showStatsAndSettingsSheet(
  BuildContext context,
  AppState appState,
) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ProfileScreen(appState: appState),
    ),
  );
}
