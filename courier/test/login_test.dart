import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_courier/api.dart';

import 'support.dart';

/// Хүргэлтийн нэвтрэлт: шалгалт, серверийн алдаа (буруу ПИН, хэт олон оролдлого), гарах
void main() {
  late FakeBackend b;

  setUp(() => b = FakeBackend());

  Future<void> login(WidgetTester t, String code, String pin) async {
    await t.enterText(find.byKey(const Key('code')), code);
    await t.enterText(find.byKey(const Key('pin')), pin);
    await tapText(t, 'Нэвтрэх');
  }

  testWidgets('validates, shows wrong PIN, logs in with K-01 / 1234, logs out', (t) async {
    b.orders.add(orderJson());
    final app = await pumpApp(t, b);
    expect(find.text('Хүргэлтийн нэвтрэлт'), findsOneWidget);
    expect(find.text('Бүртгэлийг дэлгүүрийн админ нээнэ.'), findsOneWidget);
    expect(find.text('Демо: K-01, ПИН 1234'), findsOneWidget); // debug build

    // Хоосон, дутуу: хүсэлт явуулахгүй
    await tapText(t, 'Нэвтрэх');
    expect(find.text('Ажилтны кодоо оруулна уу'), findsOneWidget);
    await login(t, 'k-01', '12');
    expect(find.text('4 оронтой ПИН кодоо оруулна уу'), findsOneWidget);
    expect(b.bodies('POST /api/staff/login'), isEmpty);

    // Буруу ПИН: серверийн мессеж, ПИН цэвэрлэгдэнэ
    await login(t, 'k-01', '1111');
    expect(b.bodies('POST /api/staff/login').single, {'code': 'K-01', 'pin': '1111'});
    expect(find.text('Код эсвэл PIN буруу байна.'), findsOneWidget);
    expect(app.loggedIn, isFalse);

    await login(t, 'K-01', '1234');
    expect(app.loggedIn, isTrue);
    expect(app.api.token, 'tok-k01');
    expect(find.text('Авах захиалга'), findsOneWidget);
    // Нэр, код (demo: "Нэр, King Tower")
    expect(find.text('Э. Бат-Эрдэнэ (K-01), King Tower'), findsOneWidget);
    expect(find.byKey(const ValueKey('job-12')), findsOneWidget);

    await tapText(t, 'Гарах');
    expect(app.loggedIn, isFalse);
    expect(app.api.token, isNull);
    expect(find.text('Хүргэлтийн нэвтрэлт'), findsOneWidget);
  });

  testWidgets('too many attempts: shows the backend rate-limit message', (t) async {
    b.on('POST /api/staff/login', (_, _) => const Reply(429, {'message': 'Оролдлого хэт олон байна. 15 минутын дараа дахин оролдоно уу.'}));
    await pumpApp(t, b);
    await login(t, 'K-01', '9999');
    expect(find.text('Оролдлого хэт олон байна. 15 минутын дараа дахин оролдоно уу.'), findsOneWidget);
  });

  testWidgets('store staff cannot use the courier app', (t) async {
    b.on(
      'POST /api/staff/login',
      (_, _) => {
        'token': 'tok-d01',
        'staff': {'id': 1, 'code': 'D-01', 'name': 'Г. Болормаа', 'role': 'store'},
      },
    );
    final app = await pumpApp(t, b);
    await login(t, 'D-01', '1234');
    expect(find.text('Энэ апп зөвхөн хүргэлтийн ажилтанд зориулагдсан.'), findsOneWidget);
    expect(app.loggedIn, isFalse);
  });

  testWidgets('offline: Mongolian connection message', (t) async {
    b.offline = true;
    await pumpApp(t, b);
    await login(t, 'K-01', '1234');
    expect(find.text(offlineMessage), findsOneWidget);
  });

  testWidgets('an expired saved token returns to login', (t) async {
    b.on('GET /api/staff/orders', (_, _) => const Reply(401, {'message': 'Ажилтны эрхээр нэвтэрнэ үү.'}));
    final app = await pumpApp(t, b, token: 'old');
    expect(app.loggedIn, isFalse);
    expect(find.text('Хүргэлтийн нэвтрэлт'), findsOneWidget);
  });
}
