import 'package:flutter/material.dart';

/// https://coolors.co/f0ead2-dde5b6-adc178-a98467-6c584c
MaterialColor createMaterialColor(Color color) {
  final strengths = <double>[.05];
  final swatch = <int, Color>{};
  final r = color.r.toInt(), g = color.g.toInt(), b = color.b.toInt();

  for (int i = 1; i < 10; i++) {
    strengths.add(0.1 * i);
  }
  for (var strength in strengths) {
    final ds = 0.5 - strength;
    swatch[(strength * 1000).round()] = Color.fromRGBO(
      r + ((ds < 0 ? r : (255 - r)) * ds).round(),
      g + ((ds < 0 ? g : (255 - g)) * ds).round(),
      b + ((ds < 0 ? b : (255 - b)) * ds).round(),
      1,
    );
  }
  return MaterialColor(color.value, swatch);
}

final MaterialColor customBrown = createMaterialColor(const Color(0xFF6C584C));

final ColorScheme kColorScheme = ColorScheme.fromSwatch(
  primarySwatch: customBrown,
  accentColor: Color.fromARGB(255, 149, 167, 100),
  brightness: Brightness.light,
);

final TextTheme kTextTheme = TextTheme(
  headlineMedium: TextStyle(fontWeight: FontWeight.bold),
  bodyLarge: TextStyle(fontSize: 16),
  bodySmall: TextStyle(color: Colors.white70),
);

final ThemeData appTheme = ThemeData(
  colorScheme: kColorScheme,
  textTheme: kTextTheme,
  fontFamily: 'Inter',

  scaffoldBackgroundColor: kColorScheme.surface,
  appBarTheme: AppBarTheme(
    backgroundColor: kColorScheme.primary,
    foregroundColor: kColorScheme.onPrimary,
    elevation: 0,
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: kColorScheme.secondary,
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: kColorScheme.secondary,
      padding: EdgeInsets.symmetric(vertical: 14),
      textStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),

  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      padding: EdgeInsets.symmetric(vertical: 14),
      iconSize: 20,
      side: BorderSide(color: Colors.transparent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),

  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: kColorScheme.onSurface,
      side: BorderSide(color: kColorScheme.primary),
    ),
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: kColorScheme.surface,
    border: OutlineInputBorder(),
    labelStyle: TextStyle(fontFamily: 'Inter', color: kColorScheme.onSurface),
  ),

  iconTheme: IconThemeData(color: kColorScheme.onSurface),

  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      for (var platform in TargetPlatform.values)
        platform: ZoomPageTransitionsBuilder(),
    },
  ),
);
