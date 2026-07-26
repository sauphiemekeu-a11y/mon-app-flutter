import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Thème sombre, fluide et professionnel de l'application.
///
/// La palette est pensée pour un fond très sombre avec des surfaces
/// légèrement plus claires (élévation par teinte plutôt que par ombre
/// portée classique, qui rend mieux sur fond sombre) et des accents
/// vifs (vert émeraude / ambre) qui restent lisibles et confortables
/// pour les yeux.
class AppTheme {
  // ---------------- Palette ----------------
  static const Color primary = Color(0xFF22C55E); // vert émeraude vif
  static const Color primaryDark = Color(0xFF16A34A);
  static const Color primaryContainer = Color(0xFF14351F);
  static const Color secondary = Color(0xFFFBBF24); // ambre
  static const Color danger = Color(0xFFF87171);
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color info = Color(0xFF60A5FA);

  // Fond & surfaces (dégradé subtil du plus profond au plus clair)
  static const Color background = Color(0xFF0B0F0E);
  static const Color surface = Color(0xFF151A18);
  static const Color surfaceElevated = Color(0xFF1D2321);
  static const Color surfaceHighlight = Color(0xFF262D2A);
  static const Color border = Color(0xFF2A322E);

  // Texte
  static const Color textPrimary = Color(0xFFECF2EF);
  static const Color textMuted = Color(0xFF9AA5A0);

  /// Ombre douce utilisée sur les cartes en thème sombre : légère et
  /// combinée à une bordure fine pour donner du relief sans "flasher".
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withOpacity(0.35),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];

  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: primary,
        secondary: secondary,
        error: danger,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
      splashFactory: InkRipple.splashFactory,
    );

    final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return base.copyWith(
      textTheme: textTheme,
      canvasColor: background,
      dividerColor: border,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 2,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      iconTheme: const IconThemeData(color: textPrimary),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: const Color(0xFF06210F),
          disabledBackgroundColor: surfaceHighlight,
          disabledForegroundColor: textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary, width: 1.4),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        hintStyle: const TextStyle(color: textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: danger, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(color: textMuted),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border, width: 1),
        ),
        margin: const EdgeInsets.only(bottom: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: surfaceElevated,
        selectedColor: primary.withOpacity(0.18),
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: textPrimary),
        secondaryLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: primary),
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: textMuted,
        indicatorColor: primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700),
        overlayColor: WidgetStateProperty.all(primary.withOpacity(0.06)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: surfaceHighlight,
        contentTextStyle: const TextStyle(color: textPrimary),
        actionTextColor: primary,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
        contentTextStyle: const TextStyle(color: textMuted, fontSize: 14),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: textPrimary,
        textColor: textPrimary,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? primary : Colors.transparent,
        ),
      ),
    );
  }

  /// Conservé pour compatibilité ascendante — le thème par défaut est
  /// désormais sombre.
  static ThemeData get light => dark;

  static BoxDecoration gradientHeader = const BoxDecoration(
    gradient: LinearGradient(
      colors: [Color(0xFF0F1C15), primaryDark],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static Color statusColor(String statusKey) {
    switch (statusKey) {
      case 'livree':
        return success;
      case 'annulee':
        return danger;
      case 'enLivraison':
        return info;
      case 'enPreparation':
        return secondary;
      case 'confirmee':
        return primary;
      default:
        return textMuted;
    }
  }
}
