import 'package:flutter/material.dart';

/// "Kiosk" teması: sıcak krem kâğıt zemin, mürekkep siyahı yazı, tek vurgu rengi.
class AppColors {
  AppColors._();

  // Yeni tasarım
  static const Color paper = Color(0xFFF5F0E6);
  static const Color card = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFD8D0BF);
  static const Color accent = Color(0xFFB3301B);
  static const Color accentBright = Color(0xFFE8573F);
  static const Color nav = Color(0xFF1A1A1A);
  static const Color navInactive = Color(0xFF9A958A);
  static const Color viewerPanel = Color(0xFF17171A);
  static const Color viewerChip = Color(0xFF26262A);
  static const Color viewerMuted = Color(0xFF9A9AA2);

  // Ortak
  static const Color bar = Color(0xFF1A1A1A);
  static const Color divider = Color(0xFFE6DFCE);
  static const Color author = accent;
  static const Color muted = Color(0xFF6B6558);
  static const Color ink = Color(0xFF1A1A1A);
  static const Color viewerBg = Color(0xFF0C0C0D);
}

/// Başlıklarda kullanılan gazete havalı serif stil.
///
/// Sistemin serif yazı tipini kullanır (ek paket gerektirmez). Fraunces gibi
/// özel bir yazı tipi isterseniz `google_fonts` ekleyip yalnızca burayı değiştirin.
TextStyle serifStyle({
  double size = 20,
  FontWeight weight = FontWeight.w700,
  Color color = AppColors.ink,
  double? height,
}) =>
    TextStyle(
      fontFamily: 'serif',
      fontFamilyFallback: const <String>['Georgia', 'Times New Roman'],
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
    ).copyWith(primary: AppColors.bar, surface: AppColors.paper),
    scaffoldBackgroundColor: AppColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bar,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
    ),
  );
}
