import 'package:flutter/material.dart';
ThemeData appTheme(Brightness brightness) => ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: brightness), inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()), filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0,48))));
