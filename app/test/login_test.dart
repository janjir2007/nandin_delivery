import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Нэвтрэх урсгал: утас → SMS код (mock 1234) → нэр → эхний хаяг → нүүр
void main() {
  late FakeBackend b;
  var name = '';
  final addresses = <Map<String, dynamic>>[];

  setUp(() {
    b = FakeBackend();
    name = '';
    addresses.clear();
    b.on('POST /api/app/auth/send-code', (_, _) => {'message': 'Код илгээлээ.', 'expiresIn': 300, 'mock': true});
    b.on('POST /api/app/auth/verify', (body, _) {
      if (body['code'] != '1234') return const Reply(401, {'message': 'Код буруу байна.'});
      final known = body['phone'] == '55501234';
      if (known) name = 'Санаа';
      return {
        'token': 'tok-${body['phone']}',
        'customer': {'id': 7, 'phone': body['phone'], 'name': name, 'points': 0},
        'isNew': !known,
      };
    });
    b.on('GET /api/app/me', (_, _) => {'id': 7, 'phone': '99112233', 'name': name, 'points': 0});
    b.on('PUT /api/app/me', (body, _) {
      name = body['name'] as String;
      return {'id': 7, 'phone': '99112233', 'name': name, 'points': 0};
    });
    b.on('GET /api/app/addresses', (_, _) => addresses);
    b.on('POST /api/app/addresses', (body, _) {
      final a = {'id': 30 + addresses.length, ...body};
      addresses.add(a);
      return Reply(201, a);
    });
  });

  testWidgets('new customer: phone → code → name → first address → home', (t) async {
    final app = await pumpApp(t, b);
    expect(find.text('Мах, хоолоо гэртээ захиал'), findsOneWidget);
    await tapText(t, 'Нэвтрэх, бүртгүүлэх');
    expect(find.text('Утасны дугаараа оруулна уу'), findsOneWidget);

    // Дутуу дугаар: хүсэлт явуулахгүй
    await t.enterText(find.byKey(const Key('phone')), '9911');
    await tapText(t, 'Код авах');
    expect(find.text('8 оронтой дугаараа бүрэн оруулна уу'), findsOneWidget);
    expect(b.bodies('POST /api/app/auth/send-code'), isEmpty);

    // +976 угтвартай хуулбар ч болно
    await t.enterText(find.byKey(const Key('phone')), '+976 9911 2233');
    await settle(t, 2);
    expect(find.text('9911-2233'), findsOneWidget);
    await tapText(t, 'Код авах');
    expect(b.bodies('POST /api/app/auth/send-code').single, {'phone': '99112233'});

    expect(find.text('Кодоо оруулна уу'), findsOneWidget);
    expect(find.text('+976 9911-2233 дугаарт илгээсэн'), findsOneWidget);
    expect(find.text('Демо код: 1234', findRichText: true), findsOneWidget);

    // Буруу код
    await t.enterText(find.byKey(const Key('otp')), '1111');
    await settle(t);
    expect(find.text('Код буруу байна. Дахин оролдоно уу'), findsOneWidget);

    await t.enterText(find.byKey(const Key('otp')), '1234');
    await settle(t);
    expect(b.bodies('POST /api/app/auth/verify').last, {'phone': '99112233', 'code': '1234'});
    expect(app.loggedIn, isTrue);

    expect(find.text('Танилцъя'), findsOneWidget);
    await tapText(t, 'Үргэлжлүүлэх');
    expect(find.text('Нэрээ оруулна уу'), findsOneWidget);
    await t.enterText(find.byKey(const Key('name')), 'Бат');
    await tapText(t, 'Үргэлжлүүлэх');
    expect(b.bodies('PUT /api/app/me').single, {'name': 'Бат'});

    expect(find.text('Хаана хүргэх вэ?'), findsOneWidget);
    await t.enterText(find.byKey(const Key('address')), 'abc');
    await tapText(t, 'Эхлэх');
    expect(find.text('Хаягаа дэлгэрэнгүй оруулна уу'), findsOneWidget);

    await t.enterText(find.byKey(const Key('address')), 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот');
    await t.enterText(find.byType(TextField).at(1), '1234');
    await t.enterText(find.byType(TextField).at(2), '5');
    await tapText(t, 'Ажил');
    await tapText(t, 'Эхлэх');
    expect(b.bodies('POST /api/app/addresses').single, {
      'label': 'Ажил',
      'text': 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот, орцны код 1234, 5 давхар',
      'note': '',
    });

    // Нүүр + мэндчилгээ
    expect(find.text('Аль хэсгийг нь авах вэ?'), findsOneWidget);
    expect(find.text('Тавтай морил, Бат'), findsOneWidget);
    expect(app.customer?.name, 'Бат');
    expect(app.addresses, hasLength(1));
  });

  testWidgets('known customer goes straight home', (t) async {
    final app = await pumpApp(t, b);
    await tapText(t, 'Нэвтрэх, бүртгүүлэх');
    await t.enterText(find.byKey(const Key('phone')), '55501234');
    await tapText(t, 'Код авах');
    await t.enterText(find.byKey(const Key('otp')), '1234');
    await settle(t);
    expect(find.text('Танилцъя'), findsNothing);
    expect(find.text('Аль хэсгийг нь авах вэ?'), findsOneWidget);
    expect(find.text('Тавтай морил, Санаа'), findsOneWidget);
    expect(app.api.token, 'tok-55501234');
  });

  testWidgets('guest can browse, then log in from the profile tab', (t) async {
    await pumpApp(t, b);
    await tapText(t, 'Эхлээд цэс үзэх');
    expect(find.text('Аль хэсгийг нь авах вэ?'), findsOneWidget);
    await tapText(t, 'Профайл');
    expect(find.text('Та нэвтрээгүй байна'), findsOneWidget);
    await tapText(t, 'Нэвтрэх, бүртгүүлэх');
    expect(find.text('Утасны дугаараа оруулна уу'), findsOneWidget);
  });

  testWidgets('server error shows the Mongolian message', (t) async {
    b.on('POST /api/app/auth/send-code', (_, _) => const Reply(429, {'message': 'Өнөөдөр хэт олон код авлаа. Маргааш дахин оролдоно уу.'}));
    await pumpApp(t, b);
    await tapText(t, 'Нэвтрэх, бүртгүүлэх');
    await t.enterText(find.byKey(const Key('phone')), '99112233');
    await tapText(t, 'Код авах');
    expect(find.text('Өнөөдөр хэт олон код авлаа. Маргааш дахин оролдоно уу.'), findsOneWidget);
    b.offline = true;
    await tapText(t, 'Код авах');
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsOneWidget);
  });

  testWidgets('logged-in user without a name is asked for it on start', (t) async {
    await pumpApp(t, b, token: 'tok');
    expect(find.text('Танилцъя'), findsOneWidget);
  });
}
