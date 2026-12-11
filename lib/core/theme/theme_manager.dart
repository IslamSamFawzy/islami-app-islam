import 'package:flutter/material.dart';
import 'package:islami/core/theme/app_colors.dart';
import 'package:islami/core/theme/app_system_ui.dart';

abstract class ThemeManager {
  // NOTE: this is the app's single (dark) theme — named `darkTheme` after the
  // Figma file, which ships one dark theme only.
  static ThemeData darkTheme() => ThemeData(
    // Janna at the theme level so no widget can fall back to Arial (spec §3,
    // Figma review comment #6). Ad-hoc TextStyles without a family inherit this.
    fontFamily: 'Janna',
    scaffoldBackgroundColor: AppColors.backgroundColor,
    primaryColor: AppColors.primaryColor,
    // An AppBar otherwise sends its own style with statusBarColor set
    // (transparent under Material 3), which makes the engine call the
    // deprecated Window.setStatusBarColor on every screen with an AppBar.
    appBarTheme: const AppBarTheme(systemOverlayStyle: AppSystemUi.style),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.primaryColor,
      elevation: 0,
      showSelectedLabels: true,
      showUnselectedLabels: false,
      // The label sits UNDER the pill, on the gold bar -> dark, not white.
      // (The white is only for the icon INSIDE the dark pill.) spec §2.9.
      selectedItemColor: AppColors.titleTextColor,
      unselectedItemColor: AppColors.titleTextColor,
      selectedLabelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.titleTextColor,
      ),
    ),
    textTheme: TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.backgroundColor,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.backgroundColor,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.backgroundColor,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.backgroundColor,
      ),
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.backgroundColor,
      )
    ),
  );
}