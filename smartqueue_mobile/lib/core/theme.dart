import 'package:flutter/material.dart';

const kPrimary = Color(0xFF3347D6);
const kFond = Color(0xFFF4F5FB);
const kTexteDiscret = Color(0xFF5B6180);
const kAmbre = Color(0xFFFFB020);
const kVert = Color(0xFF0B6B4A);
const kRouge = Color(0xFFB3261E);

OutlineInputBorder _bordure(Color couleur) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: couleur),
    );

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kPrimary, primary: kPrimary),
    scaffoldBackgroundColor: kFond,
    appBarTheme: const AppBarTheme(
      backgroundColor: kFond,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: _bordure(const Color(0xFFD5D8E8)),
      enabledBorder: _bordure(const Color(0xFFD5D8E8)),
      focusedBorder: _bordure(kPrimary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}