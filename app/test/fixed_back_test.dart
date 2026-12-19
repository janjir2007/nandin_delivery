import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/screens/cart_screen.dart';
import 'package:nandin_app/screens/menu_screens.dart';
import 'package:nandin_app/screens/product_screen.dart';
import 'package:nandin_app/screens/ts_screens.dart';
import 'package:nandin_app/state.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/widgets/ui.dart';

import 'support.dart';

/// Буцах товч гүйлгэх хуудсан дээр зүүн дээд буланд тогтмол (demo fixBack); өндөр sheet 86%-д багтаж гүйлгэгдэнэ
void main() {
  Finder backBtn() => find.byType(FixedBack);

  Future<void> expectPinned(WidgetTester t, AppState app, Widget page) async {
    await open(t, app, page);
    expect(backBtn(), findsOneWidget);
    // Гүйлгэх жагсаалтын гадна (агуулгын дээр)
    expect(find.ancestor(of: backBtn(), matching: find.byType(Scrollable)), findsNothing);
    final before = t.getTopLeft(backBtn());
    expect(before.dx, 16);

    await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await settle(t);
    expect(t.getTopLeft(backBtn()), before);
    // Гүйлгэсний дараа ч дарахад буцна
    await t.tap(backBtn(), warnIfMissed: false);
    await settle(t);
    expect(find.byWidget(page), findsNothing);
  }

  testWidgets('product page', (t) async {
    final b = FakeBackend();
    final app = await pumpApp(t, b, guest: true);
    await expectPinned(t, app, ProductScreen(product: b.productByCode('p8')));
  });

  testWidgets('category page', (t) async {
    final b = FakeBackend();
    final app = await pumpApp(t, b, guest: true);
    await expectPinned(t, app, const CategoryScreen(category: 'raw'));
  });

  testWidgets('Tsagaan Sar pages (landing, item, buuz)', (t) async {
    final b = FakeBackend();
    b.on(
      'POST /api/app/cart/preview',
      (body, _) => {'type': 'ts', 'lines': [], 'unavailable': [], 'subtotal': 0, 'deliveryFee': 5000, 'total': 0},
    );
    final app = await pumpApp(t, b, guest: true);
    await expectPinned(t, app, const TsScreen());
    await expectPinned(t, app, const TsItemScreen(group: 'uuts'));
    await expectPinned(t, app, TsBulkScreen(product: b.productByCode('buuz0')));
  });

  testWidgets('bottom sheets cover the back button and stay within 86% of the screen, scrolling', (t) async {
    final b = FakeBackend();
    // Олон цагтай өдрүүд: sheet өндөр болно
    (b.catalog['settings'] as Map<String, dynamic>)['slotDays'] = [
      for (final (i, label) in ['Өнөөдөр', 'Маргааш'].indexed)
        {
          'date': '2030-01-0${i + 1}',
          'label': label,
          'times': [for (var h = 0; h < 24; h++) '${h.toString().padLeft(2, '0')}:00–${(h + 1).toString().padLeft(2, '0')}:00'],
        },
    ];
    b.on(
      'POST /api/app/cart/preview',
      (body, _) => {'type': 'normal', 'lines': [], 'unavailable': [], 'subtotal': 0, 'deliveryFee': 5000, 'total': 5000, 'openNow': true},
    );
    final app = await pumpApp(t, b, token: 'tok');
    final pizza = b.productByCode('z1');
    app.cart.add(CartLine(product: pizza, options: pizza.defaultOptions));
    await open(t, app, const CartScreen(type: 'normal'));
    await tapText(t, 'Цагаа сонгох');

    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(t.getSize(sheet).height, lessThanOrEqualTo(852 * .86 + .5));
    // Доод цаг харагдахгүй байсан ч гүйлгэж хүрнэ
    final last = find.byKey(const ValueKey('slot-2030-01-02-23:00–24:00'));
    await t.ensureVisible(last);
    await settle(t, 3);
    expect(t.getRect(last).bottom, lessThanOrEqualTo(852));
  });
}
