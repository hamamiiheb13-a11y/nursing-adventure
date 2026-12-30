import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CapsuleColors {
  // Bright Sunlit Oceanic Cerulean Palette (Vibrant, airy, high contrast, zero dark walls)
  static const Color deepOcean = Color(0xFF125488);
  static const Color oceanSurface = Color(0xFF1B72AA);
  static const Color cardOcean = Color(0xFF2386C2);
  static const Color cardBorder = Color(0x885EEAD4);

  // Premium Educational Reading Surfaces (Luminous calm ocean-teal & frosted ink)
  static const Color eduSurfaceTop = Color(0xFF166999);
  static const Color eduSurfaceMid = Color(0xFF1A7AA6);
  static const Color eduSurfaceBot = Color(0xFF125E8A);
  static const Color eduCardBg = Color(0xFF0E4F77);
  static const Color eduInfoTop = Color(0xFF0F6B74);
  static const Color eduInfoMid = Color(0xFF147E87);
  static const Color eduInfoBot = Color(0xFF0D5B66);
  static const Color eduInfoCard = Color(0xFF0B515C);
  static const Color termHighlightBg = Color(0x30FDE047);
  static const Color termHighlightText = Color(0xFFFEF08A);

  // Bright Clinical Reading Surfaces (High-contrast book-grade readability for Modals)
  static const Color frostSurface = Color(0xFFF4F9FF);
  static const Color frostCard = Color(0xFFE6F2FE);
  static const Color inkDark = Color(0xFF0C3154);
  static const Color inkMuted = Color(0xFF3A5F82);

  // Semantic Aliases for clean compatibility across components
  static const Color darkNavy = deepOcean;
  static const Color surfaceNavy = oceanSurface;
  static const Color cardNavy = cardOcean;

  // Coherent Vibrant Arcade Palette (Restrained glow, harmonious accents)
  static const Color oceanBlue = Color(0xFF0EA5E9);
  static const Color electricBlue = Color(0xFF0284C7);
  static const Color cyanGlow = Color(0xFF38BDF8);
  static const Color turquoise = Color(0xFF2DD4BF);
  static const Color mintGreen = Color(0xFF34D399);
  static const Color mintGlow = mintGreen;
  static const Color softViolet = Color(0xFFA78BFA);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color coral = Color(0xFFFB7185);
  static const Color dangerRed = Color(0xFFF43F5E);
  static const Color dangerOrange = Color(0xFFFBBF24);
  static const Color successGreen = Color(0xFF10B981);
  static const Color gold = Color(0xFFFBBF24);
  static const Color amberGold = gold;

  // High-Contrast Crisp Typography
  static const Color textWhite = Color(0xFFF8FCFF);
  static const Color textSubtle = Color(0xFFE0F0FC);
  static const Color textMuted = Color(0xFFB8D6EE);
}

/// Smooth modern transition between GASTRO QUEST screens
Route<T> buildCapsuleRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.03, 0.0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class CapsuleFonts {
  static TextStyle heading({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w900,
    Color color = CapsuleColors.textWhite,
    double letterSpacing = 1.0,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle arcadeNumber({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w800,
    Color color = CapsuleColors.textWhite,
    double letterSpacing = 0.8,
  }) {
    return GoogleFonts.orbitron(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle subtitle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w700,
    Color color = CapsuleColors.cyanGlow,
    double letterSpacing = 0.6,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle body({
    double fontSize = 13.5,
    FontWeight fontWeight = FontWeight.w500,
    Color color = CapsuleColors.textSubtle,
    double? height = 1.45,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle button({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w800,
    Color color = Colors.white,
    double letterSpacing = 1.0,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}
