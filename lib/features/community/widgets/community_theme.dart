import 'package:flutter/material.dart';

/// Matched to static/css/community.css in the Mossly web project.
abstract final class CommunityPalette {
  static const cream = Color(0xFFFFF8EC);
  static const paper = Color(0xFFFFFDF7);
  static const moss = Color(0xFF536B40);
  static const forest = Color(0xFF303C27);
  static const ochre = Color(0xFFB5782E);
  static const sage = Color(0xFFE5EBDA);
  static const ink = Color(0xFF35412C);
  static const muted = Color(0xFF707763);
  static const line = Color(0xFFE9E1CE);
  static const heart = Color(0xFFA34D36);
}

/// Scoped to Community, including routes, so other modules keep their own theme.
class CommunityTheme extends StatelessWidget {
  const CommunityTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final scheme = base.colorScheme.copyWith(
      primary: CommunityPalette.moss,
      onPrimary: CommunityPalette.paper,
      primaryContainer: CommunityPalette.sage,
      onPrimaryContainer: CommunityPalette.forest,
      secondary: CommunityPalette.ochre,
      onSecondary: CommunityPalette.paper,
      secondaryContainer: CommunityPalette.sage,
      surface: CommunityPalette.cream,
      onSurface: CommunityPalette.ink,
      onSurfaceVariant: CommunityPalette.muted,
      surfaceContainerLow: CommunityPalette.paper,
      outlineVariant: CommunityPalette.line,
      surfaceTint: Colors.transparent,
    );
    final body = base.textTheme.apply(
      fontFamily: 'PlusJakartaSans',
      bodyColor: CommunityPalette.ink,
      displayColor: CommunityPalette.forest,
    );
    TextStyle heading(double size, double height) => TextStyle(
      fontFamily: 'RedHatDisplay',
      fontSize: size,
      height: height,
      fontWeight: FontWeight.w800,
      letterSpacing: -.5,
      color: CommunityPalette.forest,
    );
    final text = body.copyWith(
      headlineLarge: heading(38, 1.18),
      headlineMedium: heading(32, 1.2),
      headlineSmall: heading(28, 1.25),
      titleLarge: heading(23, 1.3),
      titleMedium: body.titleMedium?.copyWith(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: body.titleSmall?.copyWith(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: body.bodyLarge?.copyWith(
        fontSize: 16,
        height: 1.85,
        letterSpacing: 0,
      ),
      bodyMedium: body.bodyMedium?.copyWith(
        fontSize: 14,
        height: 1.8,
        letterSpacing: 0,
      ),
      bodySmall: body.bodySmall?.copyWith(
        fontSize: 12,
        height: 1.65,
        letterSpacing: 0,
      ),
      labelLarge: body.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      labelMedium: body.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      labelSmall: body.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
    );
    final radius = BorderRadius.circular(14);
    return Theme(
      data: base.copyWith(
        colorScheme: scheme,
        textTheme: text,
        scaffoldBackgroundColor: CommunityPalette.cream,
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: CommunityPalette.cream,
          foregroundColor: CommunityPalette.forest,
          titleTextStyle: text.titleLarge?.copyWith(fontSize: 21),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        dividerTheme: const DividerThemeData(
          color: CommunityPalette.line,
          thickness: 1,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: CommunityPalette.paper,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          labelStyle: text.bodySmall?.copyWith(color: CommunityPalette.muted),
          hintStyle: text.bodyMedium?.copyWith(color: CommunityPalette.muted),
          prefixIconColor: CommunityPalette.muted,
          suffixIconColor: CommunityPalette.muted,
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: const BorderSide(color: CommunityPalette.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: const BorderSide(color: CommunityPalette.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: const BorderSide(
              color: CommunityPalette.moss,
              width: 1.5,
            ),
          ),
        ),
        chipTheme: base.chipTheme.copyWith(
          shape: const StadiumBorder(),
          side: const BorderSide(color: CommunityPalette.line),
          backgroundColor: CommunityPalette.paper,
          selectedColor: CommunityPalette.forest,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          labelStyle: text.labelMedium,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: CommunityPalette.moss,
            foregroundColor: CommunityPalette.paper,
            disabledBackgroundColor: CommunityPalette.sage,
            disabledForegroundColor: CommunityPalette.muted,
            textStyle: text.labelLarge,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            shape: const StadiumBorder(),
            elevation: 0,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: CommunityPalette.moss,
            textStyle: text.labelMedium,
            side: const BorderSide(color: CommunityPalette.line),
            minimumSize: const Size(0, 44),
            shape: const StadiumBorder(),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: text.labelMedium,
            minimumSize: const Size(0, 44),
          ),
        ),
      ),
      child: child,
    );
  }
}
