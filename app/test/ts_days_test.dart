import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/labels.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/screens/cart_screen.dart';
import 'package:nandin_app/state.dart';

import 'support.dart';

/// Цагаан сарын хүргэх өдрүүд апп-д хатуу бичигдээгүй: /api/app/settings-ийн tsFrom–tsTo
void main() {
  group('tsDays (from settings)', () {
    final now = DateTime(2027, 1, 30, 15);

    test('not configured → none', () {
      expect(tsDays(const ShopSettings(), now), isEmpty);
      expect(tsDays(const ShopSettings(tsFrom: '2027-02-01'), now), isEmpty);
    });

    test('inclusive range, all in the future', () {
      expect(tsDays(const ShopSettings(tsFrom: '2027-02-01', tsTo: '2027-02-06'), now), [
        '2027-02-01',
        '2027-02-02',
        '2027-02-03',
        '2027-02-04',
        '2027-02-05',
        '2027-02-06',
      ]);
    });

    test('starts tomorrow when the range has begun; empty once over', () {
      expect(tsDays(const ShopSettings(tsFrom: '2027-01-25', tsTo: '2027-02-02'), now), ['2027-01-31', '2027-02-01', '2027-02-02']);
      expect(tsDays(const ShopSettings(tsFrom: '2027-01-20', tsTo: '2027-01-30'), now), isEmpty);
    });

    test('month boundary', () {
      expect(tsDays(const ShopSettings(tsFrom: '2027-02-27', tsTo: '2027-03-02'), now), ['2027-02-27', '2027-02-28', '2027-03-01', '2027-03-02']);
    });
  });

  testWidgets('home hides the Tsagaan Sar banner when the store has no days set', (t) async {
    final b = FakeBackend();
    (b.catalog['settings'] as Map<String, dynamic>)
      ..['tsFrom'] = null
      ..['tsTo'] = null;
    await pumpApp(t, b, guest: true);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle(t);
    expect(find.text('Халуунаар нь'), findsOneWidget);
    expect(find.text('Цагаан сарын захиалга'), findsNothing);
  });

  testWidgets('cart offers exactly the server days and sends the chosen one', (t) async {
    final b = FakeBackend();
    final now = DateTime.now();
    // Дараа сарын 10–12 (үргэлж ирээдүйд, нэг сард)
    String day(int d) => isoDate(DateTime(now.year, now.month + 1, d));
    (b.catalog['settings'] as Map<String, dynamic>)
      ..['tsFrom'] = day(10)
      ..['tsTo'] = day(12);
    final uuts = b.productByCode('uuts0');
    b.on(
      'POST /api/app/cart/preview',
      (body, _) => {
        'type': 'ts',
        'lines': [
          {'productId': uuts.id, 'productName': uuts.name, 'unit': 'piece', 'quantity': 1, 'total': 350000},
        ],
        'unavailable': [],
        'subtotal': 350000,
        'deliveryFee': 5000,
        'total': 355000,
      },
    );
    Map<String, dynamic>? sent;
    b.on('POST /api/app/orders', (body, _) {
      sent = body;
      return Reply(201, {...orderJson(), 'type': 'ts', 'deliveryDate': body['deliveryDate']});
    });
    b.on('GET /api/app/orders/:id', (_, _) => {...orderJson(), 'type': 'ts', 'deliveryDate': sent?['deliveryDate']});

    final app = await pumpApp(t, b, token: 'tok');
    app.cart.add(CartLine(product: uuts, options: uuts.defaultOptions));
    app.cart.setPayment('cash');
    await open(t, app, const CartScreen(type: 'ts'));
    expect(find.text('Аль өдөр хүргэх вэ?'), findsOneWidget);
    await tapText(t, 'Өдрөө сонгох');

    // Сарын хуанли: зөвхөн серверийн 3 өдөр сонгогдоно, бусад (9, 13) бүдэг
    String md(String iso) => tsDayLabel(iso).split(', ').first;
    expect(find.text('Хүргэх боломжтой: ${md(day(10))} – ${md(day(12))}'), findsOneWidget);
    for (var i = 10; i <= 12; i++) {
      expect(find.byKey(ValueKey('day-${day(i)}')), findsOneWidget);
    }
    expect(find.byKey(ValueKey('day-${day(9)}')), findsNothing);
    expect(find.byKey(ValueKey('day-${day(13)}')), findsNothing);
    expect(find.text('9'), findsOneWidget); // бүдэг тоо харагдана

    await t.tap(find.byKey(ValueKey('day-${day(11)}')));
    await settle(t);
    expect(app.cart.tsDay, day(11));
    expect(find.text('Аль өдөр хүргэх вэ?'), findsNothing); // sheet хаагдсан
    expect(find.text(tsDayLabel(day(11))), findsOneWidget);
    expect(find.text('Хүргэх өдөр'), findsOneWidget);
    await tapText(t, 'Захиалах');
    expect(sent!['type'], 'ts');
    expect(sent!['deliveryDate'], day(11));
  });

  testWidgets('a chosen day dropped by the admin is cleared on settings refresh', (t) async {
    final b = FakeBackend();
    final app = await pumpApp(t, b, token: 'tok');
    final first = tsDays(app.settings, DateTime.now()).first;
    app.cart.setTsDay(first);
    (b.catalog['settings'] as Map<String, dynamic>)
      ..['tsFrom'] = null
      ..['tsTo'] = null;
    await app.refreshSettings();
    expect(app.cart.tsDay, isNull);
  });
}
