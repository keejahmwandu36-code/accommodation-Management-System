import 'package:flutter/material.dart';

class AppTheme {
  // Brand
  static const navy = Color(0xFF0B2545);
  static const navyDark = Color(0xFF071A33);
  static const blue = Color(0xFF1D4ED8);
  static const blueHover = Color(0xFF1E40AF);
  static const blueSoft = Color(0xFFEAF1FF);

  // Surfaces
  static const bg = Color(0xFFF3F5F9);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const headerBg = Color(0xFFEEF2F7);

  // Text
  static const text = Color(0xFF0F172A);
  static const textMuted = Color(0xFF64748B);

  // Status
  static const paid = Color(0xFF15803D);
  static const notPaid = Color(0xFFB91C1C);
  static const partial = Color(0xFFC2410C);
  static const paidBg = Color(0xFFDCFCE7);
  static const notPaidBg = Color(0xFFFEE2E2);
  static const partialBg = Color(0xFFFFEDD5);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.light,
      primary: blue,
      secondary: navy,
      surface: surface,
      error: notPaid,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,

      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),

      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border, width: 1),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),

      textTheme: const TextTheme(
        headlineMedium: TextStyle(
            fontSize: 24, fontWeight: FontWeight.w800, color: text, height: 1.2),
        titleLarge: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700, color: text),
        titleMedium: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w700, color: text),
        titleSmall: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: text),
        bodyLarge: TextStyle(fontSize: 14, color: text, height: 1.4),
        bodyMedium: TextStyle(fontSize: 13, color: text, height: 1.4),
        bodySmall: TextStyle(fontSize: 12, color: textMuted, height: 1.3),
        labelLarge: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: text),
        labelSmall: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: textMuted),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        labelStyle: const TextStyle(color: textMuted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: blue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: notPaid, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: notPaid, width: 1.6),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: blue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFB6C2D9),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(120, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          backgroundColor: surface,
          side: const BorderSide(color: border, width: 1),
          minimumSize: const Size(120, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: blue,
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: textMuted,
          highlightColor: blueSoft,
        ),
      ),

      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(headerBg),
        headingTextStyle: const TextStyle(
            fontWeight: FontWeight.w700, fontSize: 12, color: text),
        dataTextStyle: const TextStyle(fontSize: 13, color: text),
        dataRowMinHeight: 48,
        dataRowMaxHeight: 56,
        headingRowHeight: 44,
        horizontalMargin: 16,
        columnSpacing: 20,
        dividerThickness: 1,
        decoration: BoxDecoration(
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: border),
          ),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: const TextStyle(
            fontSize: 17, fontWeight: FontWeight.w700, color: text),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: navy,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),

      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all(true),
        thickness: WidgetStateProperty.all(8),
        radius: const Radius.circular(8),
        thumbColor: WidgetStateProperty.all(const Color(0xFFCBD5E1)),
      ),

      tabBarTheme: const TabBarThemeData(
        labelColor: blue,
        unselectedLabelColor: textMuted,
        indicatorColor: blue,
        dividerColor: border,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle:
            TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  static ThemeData dark() {
    const surfaceD = Color(0xFF111C2E);
    const bgD = Color(0xFF0A1220);
    const borderD = Color(0xFF22324A);
    const headerD = Color(0xFF16243A);
    const textD = Color(0xFFE8EEF7);
    const mutedD = Color(0xFF94A3B8);

    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.dark,
      primary: const Color(0xFF60A5FA),
      secondary: navy,
      surface: surfaceD,
      error: const Color(0xFFF87171),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgD,
      fontFamily: 'Roboto',

      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceD,
        foregroundColor: textD,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
            color: textD, fontSize: 18, fontWeight: FontWeight.w700),
      ),

      cardTheme: CardThemeData(
        color: surfaceD,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderD),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: borderD,
        thickness: 1,
        space: 1,
      ),

      textTheme: const TextTheme(
        headlineMedium: TextStyle(
            fontSize: 24, fontWeight: FontWeight.w800, color: textD, height: 1.2),
        titleLarge: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700, color: textD),
        titleMedium: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w700, color: textD),
        titleSmall: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: textD),
        bodyLarge: TextStyle(fontSize: 14, color: textD, height: 1.4),
        bodyMedium: TextStyle(fontSize: 13, color: textD, height: 1.4),
        bodySmall: TextStyle(fontSize: 12, color: mutedD, height: 1.3),
        labelLarge: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: textD),
        labelSmall: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: mutedD),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0E1828),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        hintStyle: const TextStyle(color: mutedD, fontSize: 13),
        labelStyle: const TextStyle(color: mutedD, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderD),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderD),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF60A5FA), width: 1.6),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          minimumSize: const Size(120, 44),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textD,
          backgroundColor: const Color(0xFF0E1828),
          side: const BorderSide(color: borderD),
          minimumSize: const Size(120, 44),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),

      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(headerD),
        headingTextStyle: const TextStyle(
            fontWeight: FontWeight.w700, fontSize: 12, color: textD),
        dataTextStyle: const TextStyle(fontSize: 13, color: textD),
        dataRowMinHeight: 48,
        dataRowMaxHeight: 56,
        headingRowHeight: 44,
        horizontalMargin: 16,
        columnSpacing: 20,
        dividerThickness: 1,
        decoration: BoxDecoration(
          border: Border.all(color: borderD),
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surfaceD,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: const TextStyle(
            fontSize: 17, fontWeight: FontWeight.w700, color: textD),
      ),

      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all(true),
        thickness: WidgetStateProperty.all(8),
        radius: const Radius.circular(8),
        thumbColor: WidgetStateProperty.all(const Color(0xFF334155)),
      ),

      tabBarTheme: const TabBarThemeData(
        labelColor: Color(0xFF60A5FA),
        unselectedLabelColor: mutedD,
        indicatorColor: Color(0xFF60A5FA),
        dividerColor: borderD,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle:
            TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
    );
  }
}
