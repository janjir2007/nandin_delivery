import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// reference/demo.html-ийн өнгөнүүд (:root) болон хуудсуудад давтагддаг өнгө
class C {
  static const red = Color(0xFFA3142A);
  static const deep = Color(0xFF650B1A);
  static const ink = Color(0xFF26110F);
  static const mute = Color(0xFF735A55);
  static const bg = Color(0xFFFFF7F4);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFEEDFDA);
  static const hot = Color(0xFFFFCF5C);
  static const ice = Color(0xFFCDE6F3);
  static const pink = Color(0xFFFFD3CB);
  static const ok = Color(0xFF1D6B45);
  static const okbg = Color(0xFFD9F0E2);

  static const rose = Color(0xFFFFE6E1); // .plus, .pk i, nav сонгосон
  static const note = Color(0xFFFFF1EE);
  static const field = Color(0xFFC9ACA5); // input хүрээ
  static const radio = Color(0xFFA78A84);
  static const heroTop = Color(0xFFC72039);
  static const heroBottom = Color(0xFF8A0F22);
  static const maroon = Color(0xFF720A1B); // нүүрний таб, chip
  static const chipText = Color(0xFFFFDCD5);
  static const lightText = Color(0xFFFFD9D2);
  static const blue = Color(0xFF1F559B); // Цагаан сар
  static const blueBg = Color(0xFFEEF4FC);
  static const blueText = Color(0xFFDBE9FB);
  static const tsBg = Color(0xFFCFE0F5);
  static const stepOff = Color(0xFFF3E2DC);
  static const scaleBtn = Color(0xFF4A312D);
}

/// Ангиллын дэвсгэр өнгө (demo C[...][1])
Color categoryColor(String category) => switch (category) {
  'hot' => C.hot,
  'frozen' => C.ice,
  'raw' => C.pink,
  'ts' => C.tsBg,
  _ => C.pink,
};

const fontFamily = 'Geologica';

/// Мөнгө, тоо: tabular-nums
const tabular = [FontFeature.tabularFigures()];

/// Анимацийн муруй: cubic-bezier(.2,.8,.2,1)
const ease = Cubic(.2, .8, .2, 1);

/// Reduce motion асаалттай бол бүх анимаци унтарна
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.red, primary: C.red, onPrimary: Colors.white, surface: C.bg, onSurface: C.ink, error: C.red);
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: C.bg,
    canvasColor: C.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink, fontFamily: fontFamily),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
      contentTextStyle: TextStyle(fontFamily: fontFamily, color: C.ink, fontSize: 15, fontWeight: FontWeight.w600),
      actionTextColor: C.red,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.red),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: C.red, selectionHandleColor: C.red),
  );
}

/// Статус мөр: цайвар дэвсгэр дээр бараан дүрс
const overlayDark = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

/// Улаан, цэнхэр толгой дээр цагаан дүрс
const overlayLight = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);
