import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/screens/cart_screen.dart';
import 'package:nandin_app/state.dart';

import 'support.dart';

/// Сагс: мөр, дүнг серверийн preview-оос; ± нь хүсэлтийн тоо хэмжээг өөрчилнө; захиалга үүсгэх.
void main() {
  late FakeBackend b;
  late Product pizza, steak;

  /// Сервер: мөр бүрийн дүн = 10,000 × (дугаар + 1) + тоо хэмжээ (апп тооцоогүйг илтгэх тоо)
  Map<String, dynamic> preview(Map<String, dynamic> body, {Set<int> out = const {}}) {
    final items = (body['items'] as List).cast<Map<String, dynamic>>();
    final lines = <Map<String, dynamic>>[];
    final unavailable = <Map<String, dynamic>>[];
    for (final (i, it) in items.indexed) {
      if (out.contains(it['productId'])) {
        unavailable.add({'productId': it['productId'], 'reason': '«Махан пицца» дууссан байна.'});
        continue;
      }
      final kg = it['kg'] as num?;
      lines.add({
        'productId': it['productId'],
        'productName': '',
        'unit': kg != null ? 'kg' : 'piece',
        'quantity': kg ?? it['quantity'],
        'packs': {},
        'options': [],
        'total': 10000 * (i + 1) + ((kg ?? it['quantity']) as num).round(),
      });
    }
    final promo = body['promoCode'] == 'NANDIN10';
    return {
      'type': body['type'],
      'lines': lines,
      'unavailable': unavailable,
      'subtotal': 92750,
      'promoPct': promo ? 10 : 0,
      'discount': promo ? 9275 : 0,
      'pointsUsed': body['usePoints'] == true ? 1200 : 0,
      'deliveryFee': 5000,
      'total': promo ? 88475 : 97750,
      'approximate': lines.any((l) => l['unit'] == 'kg'),
      'openNow': true,
    };
  }

  setUp(() {
    b = FakeBackend();
    pizza = b.productByCode('z1');
    steak = b.productByCode('p8');
    b.on('POST /api/app/cart/preview', (body, _) {
      if (body['promoCode'] != null && body['promoCode'] != 'NANDIN10') return const Reply(400, {'message': 'Урамшууллын код буруу байна.'});
      return preview(body);
    });
  });

  Future<AppState> openCart(WidgetTester t, {bool loggedIn = true}) async {
    final app = await pumpApp(t, b, token: loggedIn ? 'tok' : null, guest: !loggedIn);
    app.cart.add(CartLine(product: pizza, options: pizza.defaultOptions, quantity: 1));
    app.cart.add(CartLine(product: steak, options: steak.defaultOptions, kg: 1.5));
    await open(t, app, const CartScreen(type: 'normal'));
    return app;
  }

  List<Map<String, dynamic>> lastItems() => (b.bodies('POST /api/app/cart/preview').last['items'] as List).cast<Map<String, dynamic>>();

  testWidgets('lines and totals come from the backend preview', (t) async {
    await openCart(t);
    expect(find.text('Сагс'), findsOneWidget);
    expect(find.text('Махан пицца'), findsOneWidget);
    expect(find.text('10,001₮'), findsOneWidget);
    expect(find.text('20,002₮'), findsOneWidget);
    expect(find.text('92,750₮'), findsOneWidget);
    expect(find.text('Ойролцоо дүн'), findsOneWidget);
    // Хүргэх цаг анхдагчгүй: сонгох хүртэл захиалах товч "Цагаа сонгох"
    expect(find.text('Цагаа сонгоно уу'), findsOneWidget);
    expect(find.text('Цагаа сонгох'), findsOneWidget);
    expect(find.text('QPay-ээр төлөх'), findsNothing);
    expect(find.text('1 ш'), findsOneWidget);
    expect(find.text('1.5 кг'), findsOneWidget);
    expect(find.text('Гэр'), findsOneWidget);
    expect(lastItems(), [
      {'productId': pizza.id, 'options': pizza.defaultOptions..sort(), 'quantity': 1},
      {'productId': steak.id, 'options': steak.defaultOptions..sort(), 'kg': 1.5},
    ]);
  });

  testWidgets('± changes the quantity sent to the server (piece ±1, kg ±0.5)', (t) async {
    final app = await openCart(t);
    await t.tap(find.bySemanticsLabel('Махан пицца нэмэх'));
    await settle(t);
    expect(lastItems()[0]['quantity'], 2);
    expect(find.text('2 ш'), findsOneWidget);
    expect(find.text('10,002₮'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Үхрийн гол махан стейк хасах'));
    await settle(t);
    expect(lastItems()[1]['kg'], 1.0);
    await t.tap(find.bySemanticsLabel('Үхрийн гол махан стейк хасах'));
    await settle(t);
    expect(lastItems()[1]['kg'], .5);
    // 0.5-аас доош → мөр хасагдана
    await t.tap(find.bySemanticsLabel('Үхрийн гол махан стейк хасах'));
    await settle(t);
    expect(app.cart.normal.lines, hasLength(1));
    expect(lastItems(), hasLength(1));
  });

  testWidgets('unavailable items: reason shown, "Дууссан барааг хасах" removes them', (t) async {
    b.on('POST /api/app/cart/preview', (body, _) => preview(body, out: {pizza.id}));
    final app = await openCart(t);
    expect(find.text('«Махан пицца» дууссан байна.'), findsOneWidget);
    expect(find.text('Дууссан барааг хасах'), findsOneWidget);
    // Үлдсэн мөр (стейк) өөрийн серверийн үнээ авна, пиццанд үнэ харагдахгүй
    expect(find.text('20,002₮'), findsOneWidget);
    expect(find.text('10,001₮'), findsNothing);
    await tapText(t, 'Дууссан барааг хасах');
    expect(app.cart.normal.lines.map((l) => l.product.id), [steak.id]);
  });

  testWidgets('promo code: wrong → message, right → server discount', (t) async {
    await openCart(t);
    await t.enterText(find.byKey(const Key('promo')), 'free');
    await tapText(t, 'Хэрэглэх');
    expect(find.text('Ийм код олдсонгүй'), findsOneWidget);

    await t.enterText(find.byKey(const Key('promo')), 'nandin10');
    await tapText(t, 'Хэрэглэх');
    expect(b.bodies('POST /api/app/cart/preview').last['promoCode'], 'NANDIN10');
    expect(find.text('NANDIN10, 10% хямдарлаа'), findsOneWidget);
    expect(find.text('−9,275₮'), findsOneWidget);
    expect(find.text('88,475₮'), findsOneWidget); // серверийн нийт дүн (товч дээр цаг сонгосны дараа)
  });

  testWidgets('points switch asks the server to apply points', (t) async {
    await openCart(t);
    expect(find.text('1,200 оноотой'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Оноо ашиглах'));
    await settle(t);
    expect(b.bodies('POST /api/app/cart/preview').last['usePoints'], true);
    expect(find.text('Оноо'), findsOneWidget);
  });

  testWidgets('place a cash order → POST /orders → tracking screen; cart cleared', (t) async {
    Map<String, dynamic>? sent;
    b.on('POST /api/app/orders', (body, _) {
      sent = body;
      return Reply(201, orderJson());
    });
    b.on('GET /api/app/orders/:id', (_, _) => orderJson());
    final app = await openCart(t);

    await tapText(t, 'QPay');
    expect(find.text('Төлбөрийн хэлбэр'), findsOneWidget);
    await tapText(t, 'Бэлнээр');
    expect(find.text('Захиалах'), findsOneWidget);

    // Цаг сонгоогүй тул эхлээд цагаа сонгуулна
    expect(find.text('Цагаа сонгох'), findsOneWidget);
    await tapText(t, 'Цагаа сонгох');
    await t.tap(find.byKey(const Key('asap')));
    await settle(t);
    expect(find.text('Захиалах'), findsOneWidget);

    await t.enterText(find.byType(TextField).first, 'Орцны код 1234');
    await tapText(t, 'Захиалах');
    expect(sent, isNotNull);
    expect(sent!['type'], 'normal');
    expect(sent!['addressId'], 3);
    expect(sent!['paymentMethod'], 'cash');
    expect(sent!['note'], 'Орцны код 1234');
    expect(sent!['asap'], true); // аль болох хурдан
    expect(sent!.containsKey('timeSlot'), isFalse);
    expect(sent!['items'], hasLength(2));
    expect(sent!.keys.any((k) => k.toLowerCase().contains('total') || k.toLowerCase().contains('price')), isFalse);

    expect(find.text('Захиалга №1043'), findsOneWidget);
    expect(find.text('Захиалга өгсөн'), findsOneWidget);
    expect(app.cart.normal.lines, isEmpty);
    expect(app.cart.slot, isNull); // дараагийн захиалгад дахин сонгоно
  });

  testWidgets('guest: order button asks to log in', (t) async {
    await openCart(t, loggedIn: false);
    expect(find.text('Нэвтрээд захиалах'), findsOneWidget);
    await tapText(t, 'Нэвтрээд захиалах');
    expect(find.text('Утасны дугаараа оруулна уу'), findsOneWidget);
  });

  testWidgets('offline: Mongolian error + retry', (t) async {
    final app = await pumpApp(t, b, token: 'tok');
    b.offline = true;
    app.cart.add(CartLine(product: pizza, options: pizza.defaultOptions));
    await open(t, app, const CartScreen(type: 'normal'));
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsOneWidget);
    expect(find.text('97,750₮'), findsNothing);

    b.offline = false;
    await tapText(t, 'Дахин оролдох');
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsNothing);
    expect(find.text('97,750₮'), findsWidgets);
  });

  testWidgets('empty cart', (t) async {
    final app = await pumpApp(t, b, guest: true);
    await open(t, app, const CartScreen(type: 'normal'));
    expect(find.text('Сагс хоосон байна'), findsOneWidget);
    expect(find.text('Цэс үзэх'), findsOneWidget);
  });
}
