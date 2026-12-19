import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/labels.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/screens/cart_screen.dart';
import 'package:nandin_app/state.dart';

import 'support.dart';

/// Энгийн захиалгын хүргэх цаг: анхдагчгүй, "Хэзээ хүргэх вэ?" sheet (серверийн slotDays), захиалах товчны төлөвүүд
void main() {
  late FakeBackend b;
  late Product pizza;
  Map<String, dynamic>? sent;
  final now = DateTime.now();
  final today = isoDate(now);
  final tomorrow = isoDate(DateTime(now.year, now.month, now.day + 1));

  Map<String, dynamic> settings() => b.catalog['settings'] as Map<String, dynamic>;

  setUp(() {
    b = FakeBackend();
    sent = null;
    pizza = b.productByCode('z1');
    b.on(
      'POST /api/app/cart/preview',
      (body, _) => {
        'type': 'normal',
        'lines': [
          {'productId': pizza.id, 'productName': pizza.name, 'unit': 'piece', 'quantity': 1, 'total': 32900},
        ],
        'unavailable': [],
        'subtotal': 32900,
        'deliveryFee': 5000,
        'total': 37900,
        'openNow': settings()['openNow'],
      },
    );
    b.on('POST /api/app/orders', (body, _) {
      sent = body;
      return Reply(201, orderJson());
    });
    b.on('GET /api/app/orders/:id', (_, _) => orderJson());
  });

  Future<AppState> openCart(WidgetTester t, {bool loggedIn = true}) async {
    final app = await pumpApp(t, b, token: loggedIn ? 'tok' : null, guest: !loggedIn);
    app.cart.add(CartLine(product: pizza, options: pizza.defaultOptions));
    app.cart.setPayment('cash');
    await open(t, app, const CartScreen(type: 'normal'));
    return app;
  }

  Finder slot(String date, String time) => find.byKey(ValueKey('slot-$date-$time'));

  testWidgets('no default time: required row + "Цагаа сонгох" until a time is picked', (t) async {
    final app = await openCart(t);
    expect(find.text('Хүргэх цаг'), findsOneWidget);
    expect(find.text('Цагаа сонгоно уу'), findsOneWidget);
    expect(find.text('Цагаа сонгох'), findsOneWidget);
    expect(find.text('Захиалах'), findsNothing);
    expect(app.cart.slot, isNull);

    // Товч нь цагийн sheet-ийг нээнэ, захиалга явуулахгүй
    await tapText(t, 'Цагаа сонгох');
    expect(find.text('Хэзээ хүргэх вэ?'), findsOneWidget);
    expect(b.bodies('POST /api/app/orders'), isEmpty);
  });

  testWidgets('time sheet: ASAP · ~45 мин, then Өнөөдөр and Маргааш slots from the server', (t) async {
    final app = await openCart(t);
    await tapText(t, 'Хүргэх цаг');
    expect(find.text('Хэзээ хүргэх вэ?'), findsOneWidget);
    expect(find.text('$asapLabel · ~45 мин', findRichText: true), findsOneWidget);
    expect(find.text('Өнөөдөр'), findsOneWidget);
    expect(find.text('Маргааш'), findsOneWidget);
    // Сервер өгсөн цагууд яг (өнөөдөр 3, маргааш 11)
    for (final h in ['18:00–19:00', '19:00–20:00', '20:00–21:00']) {
      expect(slot(today, h), findsOneWidget);
    }
    expect(slot(today, '17:00–18:00'), findsNothing);
    expect(find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('slot-$tomorrow-')), findsNWidgets(11));

    // Маргааш 10:00–11:00
    await t.ensureVisible(slot(tomorrow, '10:00–11:00'));
    await t.tap(slot(tomorrow, '10:00–11:00'));
    await settle(t);
    expect(find.text('Хэзээ хүргэх вэ?'), findsNothing);
    expect(find.text('Маргааш 10:00–11:00'), findsOneWidget);
    expect(find.text('Хүргэх цаг · солих бол дарна уу'), findsOneWidget);
    expect(find.text('Цагаа сонгох'), findsNothing);
    expect(find.text('Захиалах'), findsOneWidget);

    // Дахин дарж солих: сонгосон нь тэмдэглэгдсэн, "Аль болох хурдан" руу солино
    await tapText(t, 'Маргааш 10:00–11:00');
    expect(find.bySemanticsLabel('Маргааш 10:00–11:00'), findsWidgets);
    await t.tap(find.byKey(const Key('asap')));
    await settle(t);
    expect(find.text(asapLabel), findsOneWidget);
    expect(app.cart.slot!.asap, isTrue);

    await tapText(t, 'Захиалах');
    expect(sent!['asap'], true);
    expect(sent!.containsKey('timeSlot'), isFalse);
  });

  testWidgets('a scheduled slot is sent as deliveryDate + timeSlot', (t) async {
    await openCart(t);
    await tapText(t, 'Цагаа сонгох');
    await t.tap(slot(today, '19:00–20:00'));
    await settle(t);
    expect(find.text('Өнөөдөр 19:00–20:00'), findsOneWidget);
    await tapText(t, 'Захиалах');
    expect(sent!['deliveryDate'], today);
    expect(sent!['timeSlot'], '19:00–20:00');
    expect(sent!.containsKey('asap'), isFalse);
  });

  testWidgets('store closed: ASAP disabled, scheduled slots still orderable', (t) async {
    settings()
      ..['openNow'] = false
      ..['slotDays'] = [
        {'date': today, 'label': 'Өнөөдөр', 'times': <String>[]},
        {
          'date': tomorrow,
          'label': 'Маргааш',
          'times': ['10:00–11:00', '11:00–12:00'],
        },
      ];
    final app = await openCart(t);
    expect(find.textContaining('Одоо хаалттай, 10:00-д нээнэ', findRichText: true), findsOneWidget);
    expect(find.textContaining('Цаг сонгоод урьдчилан захиалж болно', findRichText: true), findsOneWidget);
    expect(find.text('Цагаа сонгох'), findsOneWidget);

    await tapText(t, 'Цагаа сонгох');
    expect(find.text('$asapLabel · одоо хаалттай', findRichText: true), findsOneWidget);
    // Өнөөдөр цаг үлдээгүй тул гарчиг ч гарахгүй
    expect(find.text('Өнөөдөр'), findsNothing);
    await t.tap(find.byKey(const Key('asap')));
    await settle(t);
    expect(app.cart.slot, isNull);
    expect(find.text('Хэзээ хүргэх вэ?'), findsOneWidget);

    await t.tap(slot(tomorrow, '11:00–12:00'));
    await settle(t);
    expect(find.text('Маргааш 11:00–12:00'), findsOneWidget);
    await tapText(t, 'Захиалах');
    expect(sent!['deliveryDate'], tomorrow);
    expect(sent!['timeSlot'], '11:00–12:00');
  });

  testWidgets('a picked time that is no longer offered asks again', (t) async {
    final app = await openCart(t);
    await tapText(t, 'Цагаа сонгох');
    await t.tap(slot(today, '18:00–19:00'));
    await settle(t);
    expect(find.text('Өнөөдөр 18:00–19:00'), findsOneWidget);

    // Цаг өнгөрч сервер жагсаалтаас хассан
    (settings()['slotDays'] as List)[0] = {
      'date': today,
      'label': 'Өнөөдөр',
      'times': ['19:00–20:00'],
    };
    await app.refreshSettings();
    await settle(t);
    expect(find.text('Цагаа сонгоно уу'), findsOneWidget);
    expect(find.text('Цагаа сонгох'), findsOneWidget);

    // ASAP сонгосон ч дэлгүүр хаагдвал дахин сонгуулна
    await tapText(t, 'Цагаа сонгох');
    await t.tap(find.byKey(const Key('asap')));
    await settle(t);
    expect(find.text('Захиалах'), findsOneWidget);
    settings()['openNow'] = false;
    await app.refreshSettings();
    await settle(t);
    expect(find.text('Цагаа сонгох'), findsOneWidget);
  });

  testWidgets('guest: time row shown, button asks to log in first', (t) async {
    await openCart(t, loggedIn: false);
    expect(find.text('Цагаа сонгоно уу'), findsOneWidget);
    expect(find.text('Нэвтрээд захиалах'), findsOneWidget);
  });
}
