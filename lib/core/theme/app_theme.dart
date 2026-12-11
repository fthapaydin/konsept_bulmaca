import 'package:material_ui/material_ui.dart';

/// Kareli tek yetkili editoryal tasarım sistemi (bkz. DESIGN_SPEC.md).
/// Sıcak gazete kâğıdı, derin mürekkep ve tek imza vurgu rengi (antik pirinç).
class AppPalette {
  const AppPalette._();

  /// Karanlık tema açık mı? [AppState] tema ayarı değişince günceller.
  /// Renkler bu bayrağa göre okunduğu için `const` bağlamda kullanılamaz.
  static bool isDarkMode = false;

  static Color _pick(int light, int dark) => Color(isDarkMode ? dark : light);

  // Zemin & Kâğıt Yüzeyleri
  static Color get paper => _pick(0xFFF6F2EA, 0xFF14110E);
  static Color get card => _pick(0xFFFFFDF9, 0xFF201C18);
  static Color get cardMuted => _pick(0xFFEFE9DC, 0xFF2A2520);
  static Color get hairline => _pick(0xFFE2D9C8, 0xFF3A332C);
  static Color get hairlineStrong => _pick(0xFFD0C4AE, 0xFF4E453B);

  // Mürekkep (Tipografi)
  static Color get ink => _pick(0xFF1D1916, 0xFFF2EBDF);
  static Color get inkSurface => _pick(0xFF26211D, 0xFF2E2823);
  static Color get inkSoft => _pick(0xFF5C5349, 0xFFC9BFB1);
  static Color get inkMuted => _pick(0xFF8C8174, 0xFF978C7F);

  /// Koyu vurgu kartı / buton zemini (üzerinde pirinç veya açık yazı durur).
  /// Açık temada mürekkep, koyu temada kartlardan bir ton açık koyu yüzey.
  static Color get inkFill => _pick(0xFF1D1916, 0xFF3A3029);

  /// [inkFill] üzerindeki açık yazı rengi.
  static Color get onInk => _pick(0xFFFFFDF9, 0xFFF6EFE3);

  /// Bulmaca ızgarası her temada beyaz kâğıt kareler kullanır; bu yüzden
  /// ızgara vurgu ve yazı renkleri temadan bağımsız sabittir.
  static const Color gridAccent = Color(0xFFA85513);
  static const Color gridInk = Color(0xFF1D1916);

  // Tek İmza Marka Vurgusu: Antik Pirinç
  static Color get brass => _pick(0xFFA85513, 0xFFE0A04A);
  static const Color brassBright = Color(0xFFE5A93B);
  static Color get brassSoft => _pick(0xFFFBF2E2, 0xFF33281A);
  static Color get brassBorder => _pick(0xFFE6CCA0, 0xFF6B5129);

  // Yalnızca İşlevsel Anlamsal Durum Renkleri (Doğru / Hatalı)
  static Color get correct => _pick(0xFF166534, 0xFF4ADE80);
  static const Color correctBorder = Color(0xFF22C55E);
  static Color get correctSoft => _pick(0xFFECFDF5, 0xFF10291A);

  static Color get error => _pick(0xFFB91C1C, 0xFFF87171);
  static const Color errorBorder = Color(0xFFDC2626);
  static Color get errorSoft => _pick(0xFFFEF2F2, 0xFF2D1515);

  /// Tüm paketlerde tek ve sakin marka vurgusunu korur (gökkuşağı renk kaymasını önler).
  static Color editorialAccentForPack(String packId) => brass;

  static ThemeData buildTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brass,
      brightness: isDarkMode ? Brightness.dark : Brightness.light,
      surface: paper,
      onSurface: ink,
      primary: ink,
      onPrimary: paper,
      secondary: brass,
      error: error,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: scheme,
      scaffoldBackgroundColor: paper,
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: hairline),
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: ink,
          letterSpacing: -0.3,
        ),
        contentTextStyle: TextStyle(
          fontSize: 13.5,
          height: 1.45,
          fontWeight: FontWeight.w500,
          color: inkSoft,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: inkFill,
        contentTextStyle: TextStyle(
          color: onInk,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: inkFill,
          foregroundColor: brassBright,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: hairlineStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: inkSoft),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        textStyle: TextStyle(color: ink),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStatePropertyAll(hairlineStrong),
      ),
      dividerColor: hairline,
      iconTheme: IconThemeData(color: inkSoft),
    );
  }
}
