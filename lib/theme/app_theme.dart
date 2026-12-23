import 'package:material_ui/material_ui.dart';

/// Palet & gaya visual bertema pertanian/padi dengan tata letak modern
/// (gradien hijau-teal, kartu kaca transparan, bottom sheet putih, nav mengambang).
class AppTheme {
  AppTheme._();

  // Gradasi utama hijau–teal (mengadaptasi nuansa gradien referensi)
  static const Color heroTop = Color(0xFF34D399);      // Emerald cerah
  static const Color heroMid = Color(0xFF0FA892);      // Teal tropis segar
  static const Color heroBottom = Color(0xFF047857);   // Hijau sawah dalam
  static const Color heroDeep = Color(0xFF065F46);     // Emerald gelap

  // Warna aksen & permukaan
  static const Color primary = Color(0xFF0D9488);      // Teal utama
  static const Color primarySoft = Color(0xFF14B8A6);  // Teal terang
  static const Color primaryLight = Color(0xFFCCFBF1); // Mint sangat lembut
  static const Color surfaceTint = Color(0xFFF0FDF8);  // Kartu metrik lembut
  static const Color surfaceAlt = Color(0xFFECFEFF);   // Kartu aksen biru-mint
  static const Color cardBorder = Color(0xFFD6F5E8);   // Garis halus mint
  static const Color pageBg = Color(0xFFF6FBF9);       // Latar halaman terang

  // Teks
  static const Color textDark = Color(0xFF0F2F28);
  static const Color textMuted = Color(0xFF5D7A72);
  static const Color textLight = Color(0xFFE6FFFA);

  // Semantik status diagnosis (Tabel 9.2 Blueprint)
  static const Color yakin = Color(0xFF10B981);
  static const Color yakinBg = Color(0xFFD1FAE5);
  static const Color ragu = Color(0xFFF59E0B);
  static const Color raguBg = Color(0xFFFEF3C7);
  static const Color tidakDikenali = Color(0xFFEF4444);
  static const Color tidakDikenaliBg = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0EA5E9);
  static const Color infoBg = Color(0xFFE0F2FE);

  // Emas bulir padi sebagai aksen kecil
  static const Color gold = Color(0xFFFBBF24);

  // Gradien siap pakai
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroTop, heroMid, heroBottom],
    stops: [0.0, 0.5, 1.0],
  );

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2DD4BF), Color(0xFF0D9488), Color(0xFF065F46)],
    stops: [0.0, 0.52, 1.0],
  );

  static const LinearGradient activePillGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF0D9488)],
  );

  static List<BoxShadow> softShadow({Color? color, double opacity = 0.08}) => [
        BoxShadow(
          color: (color ?? const Color(0xFF065F46)).withValues(alpha: opacity),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: heroTop,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: pageBg,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: textDark,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceTint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
