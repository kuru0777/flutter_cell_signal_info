import 'package:material_ui/material_ui.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

/// Flat poster inks. A level's colour fills whole areas and always carries dark
/// text, so the reading can be made out at arm's length while walking around.
abstract final class Inks {
  static const ink = Color(0xFF0A1C2E);
  static const paper = Color(0xFFF2F7F9);
  static const blue = Color(0xFF2350FF);

  static const great = Color(0xFF1CCB86);
  static const good = Color(0xFFA9DC22);
  static const moderate = Color(0xFFFFC31F);
  static const poor = Color(0xFFFF6F43);
  static const none = Color(0xFFA7BCCB);

  static Color of(SignalLevel level) => switch (level) {
    SignalLevel.great => great,
    SignalLevel.good => good,
    SignalLevel.moderate => moderate,
    SignalLevel.poor => poor,
    SignalLevel.none => none,
  };
}

abstract final class AppText {
  static const _wide = 'Archivo Expanded';
  static const _figures = [FontFeature.tabularFigures()];

  /// The one number that a screen is about.
  static const reading = TextStyle(
    fontFamily: _wide,
    fontWeight: FontWeight.w900,
    fontSize: 148,
    height: 0.9,
    letterSpacing: -7,
    fontFeatures: _figures,
  );
  static const heading = TextStyle(
    fontFamily: _wide,
    fontWeight: FontWeight.w900,
    fontSize: 36,
    height: 1.05,
    letterSpacing: -1.2,
  );
  static const section = TextStyle(
    fontFamily: _wide,
    fontWeight: FontWeight.w900,
    fontSize: 22,
    height: 1.1,
    letterSpacing: -0.5,
  );
  static const figure = TextStyle(
    fontFamily: _wide,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    height: 1.1,
    letterSpacing: -0.4,
    fontFeatures: _figures,
  );
  static const strong = TextStyle(
    fontFamily: 'Archivo',
    fontWeight: FontWeight.w700,
    fontSize: 17,
    height: 1.25,
    fontFeatures: _figures,
  );
  static const body = TextStyle(
    fontFamily: 'Archivo',
    fontWeight: FontWeight.w500,
    fontSize: 16,
    height: 1.4,
    fontFeatures: _figures,
  );
}

/// Light and dark share the inks; only the ground under them changes.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ground = dark ? Inks.ink : Inks.paper;
  final onGround = dark ? Inks.paper : Inks.ink;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Archivo',
    scaffoldBackgroundColor: ground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Inks.blue,
      brightness: brightness,
      surface: ground,
      onSurface: onGround,
    ),
    textTheme: TextTheme(
      bodyMedium: AppText.body.copyWith(color: onGround),
      bodyLarge: AppText.body.copyWith(color: onGround),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Inks.ink,
        foregroundColor: Inks.paper,
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const RoundedRectangleBorder(),
        textStyle: AppText.strong,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Inks.ink,
        minimumSize: const Size(64, 56),
        shape: const RoundedRectangleBorder(),
        textStyle: AppText.strong,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF13293F) : Colors.white,
      elevation: 0,
      height: 72,
      indicatorColor: Inks.blue,
      indicatorShape: const RoundedRectangleBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? Colors.white
              : onGround,
        ),
      ),
      labelTextStyle: WidgetStatePropertyAll(
        AppText.strong.copyWith(fontSize: 13, color: onGround),
      ),
    ),
  );
}
