import 'package:material_ui/material_ui.dart';

abstract final class AppTokens {
  static const Color page = Color(0xFFF8F8F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E2E2);
  static const Color borderSoft = Color(0xFFEDEDED);
  static const Color text = Color(0xFF171717);
  static const Color textMuted = Color(0xFF7C7C7C);
  static const Color textSubtle = Color(0xFF999999);

  static const Color primary = Color(0xFF0C8EF8);
  static const Color primaryDark = Color(0xFF077DDF);
  static const Color primarySoft = Color(0xFFF1F8FE);
  static const Color primarySoftStrong = Color(0xFFE6F4FF);
  static const Color primaryBorder = Color(0xFFD1EAFF);

  static const Color success = Color(0xFF14804D);
  static const Color successSoft = Color(0xFFF0FAF3);
  static const Color successBorder = Color(0xFFBDEFCC);

  static const Color warning = Color(0xFFBB6F0A);
  static const Color warningSoft = Color(0xFFFDF8ED);
  static const Color warningBorder = Color(0xFFF6EAC0);

  static const Color orange = Color(0xFFBD3E0C);
  static const Color orangeSoft = Color(0xFFFFF4ED);
  static const Color orangeBorder = Color(0xFFFFDEC5);

  static const Color danger = Color(0xFFB41D1D);
  static const Color dangerSoft = Color(0xFFFFF5F5);
  static const Color dangerBorder = Color(0xFFFFD8D8);

  static const Color neutralSoft = Color(0xFFF3F3F3);

  static const double radiusSm = 6;
  static const double radius = 8;
  static const double radiusCard = 10;
  static const double radiusSheet = 14;

  static const EdgeInsets pagePadding = EdgeInsets.all(12);
}

enum AppStatusTone { neutral, info, success, warning, orange, danger }

extension AppStatusToneStyle on AppStatusTone {
  Color get foreground => switch (this) {
    AppStatusTone.neutral => AppTokens.textMuted,
    AppStatusTone.info => AppTokens.primaryDark,
    AppStatusTone.success => AppTokens.success,
    AppStatusTone.warning => AppTokens.warning,
    AppStatusTone.orange => AppTokens.orange,
    AppStatusTone.danger => AppTokens.danger,
  };

  Color get background => switch (this) {
    AppStatusTone.neutral => AppTokens.neutralSoft,
    AppStatusTone.info => AppTokens.primarySoftStrong,
    AppStatusTone.success => AppTokens.successSoft,
    AppStatusTone.warning => AppTokens.warningSoft,
    AppStatusTone.orange => AppTokens.orangeSoft,
    AppStatusTone.danger => AppTokens.dangerSoft,
  };

  Color get border => switch (this) {
    AppStatusTone.neutral => AppTokens.border,
    AppStatusTone.info => AppTokens.primaryBorder,
    AppStatusTone.success => AppTokens.successBorder,
    AppStatusTone.warning => AppTokens.warningBorder,
    AppStatusTone.orange => AppTokens.orangeBorder,
    AppStatusTone.danger => AppTokens.dangerBorder,
  };
}
