import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CapsuleColors {
  // Bright Sunlit Oceanic Cerulean Palette (Vibrant, airy, high contrast, zero dark walls)
  static const Color deepOcean = Color(0xFF0F5E96);
  static const Color oceanSurface = Color(0xFF1A7BB5);
  static const Color cardOcean = Color(0xFF238FCC);
  static const Color cardBorder = Color(0x997DF9E6);

  // Premium Educational Reading Surfaces (Luminous ocean framing + crisp frosted white medical cards)
  static const Color eduSurfaceTop = Color(0xFF1477AC);
  static const Color eduSurfaceMid = Color(0xFF1B8FBF);
  static const Color eduSurfaceBot = Color(0xFF0F6B99);
  static const Color eduCardBg = Color(0xFF0E5A85);
  static const Color eduInfoTop = Color(0xFF0D7C82);
  static const Color eduInfoMid = Color(0xFF14969B);
  static const Color eduInfoBot = Color(0xFF0D6E7B);
  static const Color eduInfoCard = Color(0xFF0B5C67);
  static const Color termHighlightBg = Color(0x45FDE047);
  static const Color termHighlightText = Color(0xFFFEF08A);

  // Bright Clinical Reading Surfaces (High-contrast book-grade readability for Educational Panels)
  static const Color frostSurface = Color(0xFFF4FAFF);
  static const Color frostCard = Color(0xFFE6F4FF);
  static const Color frostBorder = Color(0xFFBAE0F7);
  static const Color frostHighlightBg = Color(0xFFFEF08A);
  static const Color frostHighlightInk = Color(0xFF0C4A6E);
  static const Color frostTealBg = Color(0xFFE6FBF7);
  static const Color frostTealBorder = Color(0xFF5EEAD4);
  static const Color frostAmberBg = Color(0xFFFFFBEB);
  static const Color frostAmberBorder = Color(0xFFFCD34D);
  static const Color frostAmberInk = Color(0xFF92400E);
  static const Color frostRoseBg = Color(0xFFFFF1F2);
  static const Color frostRoseBorder = Color(0xFFFDA4AF);
  static const Color frostRoseInk = Color(0xFF9F1239);
  static const Color frostMintBg = Color(0xFFECFDF5);
  static const Color frostMintBorder = Color(0xFF6EE7B7);
  static const Color frostMintInk = Color(0xFF065F46);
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
