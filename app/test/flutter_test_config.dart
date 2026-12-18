import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Бүх тестэд Geologica-г ачаална: текстийн өргөн жинхэнэтэй ойр тул layout overflow илэрнэ.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader('Geologica');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Geologica-$w.ttf'));
  }
  await loader.load();
  await testMain();
}
