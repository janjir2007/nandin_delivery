import 'package:flutter/foundation.dart';

/// `--dart-define=API_URL=https://...` at build time.
const _definedApiUrl = String.fromEnvironment('API_URL');

/// API хаяг. `API_URL` байвал түүнийг; debug үед локал backend (Android эмулятор 10.0.2.2).
/// Release build-д API_URL заавал (null бол апп тохиргооны алдаа харуулна).
String? resolveApiUrl({String defined = _definedApiUrl, bool release = kReleaseMode, bool web = kIsWeb, TargetPlatform? platform}) {
  final url = defined.trim().replaceAll(RegExp(r'/+$'), '');
  if (url.isNotEmpty) return url;
  if (release) return null;
  final p = platform ?? defaultTargetPlatform;
  return !web && p == TargetPlatform.android ? 'http://10.0.2.2:4300' : 'http://localhost:4300';
}

/// Цагаан сарын урьдчилсан захиалгын сүүлийн өдөр (demo: 2/1–2/6). Үүнээс 6 хоногийг сонгуулна.
/// Энэ өдөр өнгөрвөл нүүрний баннер нуугдана.
final tsLastDay = DateTime(2027, 2, 6);
const tsDayCount = 6;
