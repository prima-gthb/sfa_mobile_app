import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      brightness: Brightness.light,
      useMaterial3: true,
      colorSchemeSeed: AppTokens.primary,
    );
    final scheme = ColorScheme.fromSeed(
      seedColor: AppTokens.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppTokens.primary,
      onPrimary: Colors.white,
      primaryContainer: AppTokens.primarySoft,
      onPrimaryContainer: AppTokens.primaryDark,
      secondary: AppTokens.primaryDark,
      onSecondary: Colors.white,
      secondaryContainer: AppTokens.primarySoft,
      onSecondaryContainer: AppTokens.primaryDark,
      surface: AppTokens.surface,
      onSurface: AppTokens.text,
      onSurfaceVariant: AppTokens.textMuted,
      outline: AppTokens.border,
      outlineVariant: AppTokens.borderSoft,
      error: AppTokens.danger,
      onError: Colors.white,
      errorContainer: AppTokens.dangerSoft,
      onErrorContainer: AppTokens.danger,
    );
    final textTheme = base.textTheme
        .apply(bodyColor: AppTokens.text, displayColor: AppTokens.text)
        .copyWith(
          bodySmall: const TextStyle(
            fontSize: 11.5,
            height: 1.35,
            color: AppTokens.textMuted,
            letterSpacing: 0.1,
          ),
          bodyMedium: const TextStyle(
            fontSize: 13,
            height: 1.4,
            color: AppTokens.text,
            letterSpacing: 0.1,
          ),
          bodyLarge: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppTokens.text,
            letterSpacing: 0.1,
          ),
          labelSmall: const TextStyle(
            fontSize: 10.5,
            height: 1.35,
            fontWeight: FontWeight.w500,
            color: AppTokens.textMuted,
          ),
          labelMedium: const TextStyle(
            fontSize: 11.5,
            height: 1.35,
            fontWeight: FontWeight.w500,
            color: AppTokens.text,
          ),
          labelLarge: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          titleSmall: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTokens.text,
          ),
          titleMedium: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: AppTokens.text,
          ),
          titleLarge: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            color: AppTokens.text,
          ),
          headlineSmall: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: AppTokens.text,
          ),
          headlineMedium: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: AppTokens.text,
          ),
        );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radius),
      borderSide: const BorderSide(color: AppTokens.border),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppTokens.page,
      canvasColor: AppTokens.surface,
      textTheme: textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppTokens.surface,
        foregroundColor: AppTokens.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 14,
        toolbarHeight: 52,
        titleTextStyle: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          color: AppTokens.text,
        ),
        iconTheme: IconThemeData(color: AppTokens.textMuted, size: 20),
        actionsIconTheme: IconThemeData(color: AppTokens.textMuted, size: 20),
        shape: Border(bottom: BorderSide(color: AppTokens.border)),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppTokens.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppTokens.textMuted,
        ),
        floatingLabelStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: AppTokens.primaryDark,
        ),
        hintStyle: const TextStyle(fontSize: 12.5, color: AppTokens.textSubtle),
        helperStyle: const TextStyle(fontSize: 11, color: AppTokens.textMuted),
        errorStyle: const TextStyle(fontSize: 11, color: AppTokens.danger),
        prefixIconColor: AppTokens.textMuted,
        suffixIconColor: AppTokens.textMuted,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppTokens.primary, width: 1.6),
        ),
        disabledBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppTokens.borderSoft),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppTokens.danger),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppTokens.danger, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          backgroundColor: AppTokens.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTokens.borderSoft,
          disabledForegroundColor: AppTokens.textSubtle,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          foregroundColor: AppTokens.text,
          backgroundColor: AppTokens.surface,
          disabledForegroundColor: AppTokens.textSubtle,
          side: const BorderSide(color: AppTokens.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          foregroundColor: AppTokens.primaryDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppTokens.primary,
        foregroundColor: Colors.white,
        elevation: 1,
        focusElevation: 1,
        hoverElevation: 2,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        extendedTextStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        color: AppTokens.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withValues(alpha: 0.04),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          side: const BorderSide(color: AppTokens.border),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        minLeadingWidth: 32,
        horizontalTitleGap: 10,
        iconColor: AppTokens.textMuted,
        titleTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppTokens.text,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 11.5,
          height: 1.35,
          color: AppTokens.textMuted,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 62,
        backgroundColor: AppTokens.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppTokens.primarySoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 10,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppTokens.primaryDark : AppTokens.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 20,
            color: selected ? AppTokens.primaryDark : AppTokens.textMuted,
          );
        }),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppTokens.primaryDark,
        unselectedLabelColor: AppTokens.textMuted,
        indicatorColor: AppTokens.primary,
        dividerColor: AppTokens.border,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppTokens.surface,
        disabledColor: AppTokens.neutralSoft,
        selectedColor: AppTokens.primarySoft,
        side: const BorderSide(color: AppTokens.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radius),
        ),
        labelStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: AppTokens.text,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppTokens.primaryDark,
        ),
        checkmarkColor: AppTokens.primaryDark,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? AppTokens.primaryDark
                : AppTokens.textMuted;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? AppTokens.primarySoft
                : AppTokens.surface;
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppTokens.border),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(AppTokens.radius),
              ),
            ),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppTokens.borderSoft,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppTokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTokens.border),
        ),
        titleTextStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTokens.text,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 13,
          height: 1.45,
          color: AppTokens.textMuted,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppTokens.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppTokens.surface,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: AppTokens.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusSheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppTokens.text,
        contentTextStyle: const TextStyle(
          fontSize: 12.5,
          color: Colors.white,
          height: 1.35,
        ),
        actionTextColor: AppTokens.primaryBorder,
        behavior: SnackBarBehavior.floating,
        elevation: 1,
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radius),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppTokens.primary,
        linearTrackColor: AppTokens.primarySoftStrong,
        circularTrackColor: AppTokens.primarySoftStrong,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: const BorderSide(color: AppTokens.border),
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppTokens.primary
              : null;
        }),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppTokens.primary
              : AppTokens.textMuted;
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : AppTokens.textSubtle;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppTokens.primary
              : AppTokens.border;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }
}
