import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/labels.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/screens/product_screen.dart';
import 'package:nandin_app/widgets/order_widgets.dart';
import 'package:nandin_app/widgets/product_widgets.dart';
import 'package:nandin_app/widgets/ui.dart';

import 'support.dart';

/// Үнийг апп өөрөө тооцохгүй: сервер юу хэлнэ, түүнийг л "32,900₮" хэлбэрээр харуулна.
void main() {
  group('formatting', () {
    test('money: thousands separator and ₮', () {
      expect(money(32900), '32,900₮');
      expect(money(5000), '5,000₮');
      expect(money(0), '0₮');
      expect(money(1234567), '1,234,567₮');
      expect(money(-8000), '−8,000₮');
      expect(delta(5000), '+5,000₮');
      expect(delta(-8000), '−8,000₮');
      expect(points(1200), '1,200');
    });

    test('kg: 0.1 precision, no trailing .0', () {
      expect(kgText(1), '1');
      expect(kgText(1.5), '1.5');
      expect(kgText(0.30000000000000004), '0.3');
      expect(qtyText('kg', 2.4), '2.4 кг');
      expect(qtyText('pack', 6), '6 кг');
      expect(qtyText('piece', 3), '3 ш');
      expect(packsText({5: 1, 2: 1}), '5 кг × 1, 2 кг × 1');
    });
  });

  testWidgets('catalog price: kg products show "/ кг"', (t) async {
    final b = FakeBackend();
    await t.pumpWidget(MaterialApp(home: Column(children: [PriceText(b.productByCode('p8')), PriceText(b.productByCode('z1'))])));
    expect(find.text('39,900₮ / кг', findRichText: true), findsOneWidget);
    expect(find.text('32,900₮', findRichText: true), findsOneWidget);
  });

  testWidgets('summary rows show the server totals as-is', (t) async {
    // Тоонууд санаатайгаар "буруу" (нийлбэр таарахгүй): апп нэмж хасахгүй гэдгийг шалгана
    const p = CartPreview(subtotal: 92750, promoPct: 10, discount: 9275, pointsUsed: 1200, deliveryFee: 5000, total: 11111, approximate: true);
    await t.pumpWidget(MaterialApp(home: Material(child: SummaryRows.preview(p))));
    expect(find.text('92,750₮'), findsOneWidget);
    expect(find.text('−9,275₮'), findsOneWidget);
    expect(find.text('−1,200₮'), findsOneWidget);
    expect(find.text('5,000₮'), findsOneWidget);
    expect(find.text('11,111₮'), findsOneWidget);
    expect(find.text('Ойролцоо дүн'), findsOneWidget);
    expect(find.text('Урамшууллын код (10%)'), findsOneWidget);
  });

  testWidgets('product page: kg price is quoted by the backend on every change', (t) async {
    final b = FakeBackend();
    final steak = b.productByCode('p8');
    // Сервер: кг тутамд өөр, утгагүй тоо — апп үүнийг л харуулах ёстой
    final quotes = {1.0: 77777, 1.2: 12345, 1.1: 55555};
    b.on('POST /api/app/cart/preview', (body, _) {
      final it = (body['items'] as List).first as Map;
      final kg = (it['kg'] as num).toDouble();
      return {
        'type': 'normal',
        'lines': [
          {'productId': steak.id, 'productName': steak.name, 'unit': 'kg', 'quantity': kg, 'total': quotes[kg] ?? 1},
        ],
        'unavailable': [],
      };
    });
    final app = await pumpApp(t, b, guest: true);
    await open(t, app, ProductScreen(product: steak));

    expect(find.byKey(const Key('kg')), findsOneWidget);
    expect(find.text('1.0'), findsOneWidget);
    expect(find.text('≈ 77,777₮'), findsOneWidget);

    // "4 хүн" → 1.2 кг
    await tapText(t, '4 хүн');
    expect(find.text('1.2'), findsOneWidget);
    expect(find.text('≈ 12,345₮'), findsOneWidget);
    final last = b.bodies('POST /api/app/cart/preview').last;
    expect(last['type'], 'normal');
    expect((last['items'] as List).first['kg'], 1.2);
    expect((last['items'] as List).first['productId'], steak.id);

    // 100 грамм хасах → 1.1
    await t.tap(find.byWidgetPredicate((w) => w is IconBtn && w.label == '100 грамм хасах'));
    await settle(t);
    expect(find.text('1.1'), findsOneWidget);
    expect(find.text('≈ 55,555₮'), findsOneWidget);

    // Бэлтгэх хэлбэр: сонголтын id-г илгээнэ
    final cutOption = steak.optionGroups.first.options.firstWhere((o) => o.name == 'Хэрчсэн');
    await tapText(t, 'Хэрчсэн');
    expect(((b.bodies('POST /api/app/cart/preview').last['items'] as List).first['options'] as List), contains(cutOption.id));
  });

  testWidgets('product page: option deltas are shown, never summed into a price', (t) async {
    final b = FakeBackend();
    final pizza = b.productByCode('z1');
    b.on('POST /api/app/cart/preview', (body, _) {
      final it = (body['items'] as List).first as Map;
      return {
        'type': 'normal',
        'lines': [
          {'productId': pizza.id, 'productName': pizza.name, 'unit': 'piece', 'quantity': it['quantity'], 'total': 40000 + (it['quantity'] as int)},
        ],
        'unavailable': [],
      };
    });
    final app = await pumpApp(t, b, guest: true);
    await open(t, app, ProductScreen(product: pizza));

    // Хэмжээ: үнэ биш, нэмэгдэл
    expect(find.text('−8,000₮'), findsOneWidget);
    expect(find.text('+10,000₮'), findsOneWidget);
    expect(find.text('24,900₮'), findsNothing); // 32,900 − 8,000-г апп тооцохгүй
    expect(find.text('40,001₮'), findsOneWidget);

    await tapText(t, '+');
    expect(find.text('40,002₮'), findsOneWidget);
    expect((b.bodies('POST /api/app/cart/preview').last['items'] as List).first['quantity'], 2);

    // Том сонгоход сонголтын id илгээгдэнэ
    final big = pizza.optionGroups.first.options.firstWhere((o) => o.name == 'Том');
    await tapText(t, 'Том');
    expect(((b.bodies('POST /api/app/cart/preview').last['items'] as List).first['options'] as List), contains(big.id));
  });

  testWidgets('add to cart: line keeps what, not price; cart pill shows server subtotal', (t) async {
    final b = FakeBackend();
    final pizza = b.productByCode('z1');
    b.on(
      'POST /api/app/cart/preview',
      (body, _) => {
        'type': 'normal',
        'lines': [
          for (final it in (body['items'] as List).cast<Map<String, dynamic>>())
            {'productId': it['productId'], 'productName': pizza.name, 'unit': 'piece', 'quantity': it['quantity'], 'total': 33333},
        ],
        'unavailable': [],
        'subtotal': 33333,
        'deliveryFee': 5000,
        'total': 38333,
      },
    );
    final app = await pumpApp(t, b, guest: true);
    await open(t, app, ProductScreen(product: pizza));
    await tapText(t, 'Сагслах');
    expect(app.cart.normal.lines, hasLength(1));
    expect(app.cart.normal.lines.single.toJson(), {'productId': pizza.id, 'options': pizza.defaultOptions..sort(), 'quantity': 1});
    expect(find.text('Сагс (1)'), findsOneWidget);
    expect(find.text('33,333₮'), findsOneWidget);
  });
}
