import 'dart:ui' show Color;

abstract final class AppColors {
  // Light — Forest Focus
  static const primary = Color(0xFF175642);
  static const onPrimary = Color(0xFFFFFFFF);
  static const mintSurface = Color(0xFFD7F3E5);

  static const surface = Color(0xFFF8F8F3);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const surfaceSubtle = Color(0xFFF0F2EC);
  static const onSurface = Color(0xFF192821);
  static const onSurfaceMuted = Color(0xFF4A5D54);

  static const outline = Color(0xFF6E7F76);
  static const outlineVariant = Color(0xFFE0E5DF);

  static const overdue = Color(0xFFA83232);
  static const onOverdue = Color(0xFFFFFFFF);
  static const overdueSurface = Color(0xFFFBECEC);
  static const onOverdueSurface = Color(0xFF7A1F1F);

  static const warning = Color(0xFFB45309);
  static const warningSurface = Color(0xFFFEF3C7);

  // Dark — Forest Focus Charcoal
  static const darkPrimary = Color(0xFF52C498);
  static const darkOnPrimary = Color(0xFF0A291E);
  static const darkMintSurface = Color(0xFF1A3A2E);
  static const darkOnMintSurface = Color(0xFFD7F3E5);

  static const darkSurface = Color(0xFF111815);
  static const darkSurfaceCard = Color(0xFF19231F);
  static const darkSurfaceSubtle = Color(0xFF212E29);
  static const darkOnSurface = Color(0xFFEAF0EC);
  static const darkOnSurfaceMuted = Color(0xFFA3B5AC);

  static const darkOutline = Color(0xFF53665D);
  static const darkOutlineVariant = Color(0xFF2C3B34);

  static const darkOverdue = Color(0xFFF28B82);
  static const darkOnOverdue = Color(0xFF4A0F0F);
  static const darkOverdueSurface = Color(0xFF3E1C1C);
  static const darkOnOverdueSurface = Color(0xFFFCDADA);

  static const subjectPalette = <int>[
    0xFF175642, // Forest
    0xFF2563EB, // Cobalt
    0xFF7C3AED, // Violet
    0xFFB45309, // Amber
    0xFFBE185D, // Rose
    0xFF0F766E, // Teal
  ];
}
