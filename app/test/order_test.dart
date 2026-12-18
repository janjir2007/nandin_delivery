import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/screens/order_screens.dart';
import 'package:nandin_app/screens/pay_screen.dart';

import 'support.dart';

/// QPay (mock) төлбөр ба захиалга хянах / цуцлах
void main() {
  testWidgets('QPay mock: bank button pays via /api/pay/mock, then tracking', (t) async {
    final b = FakeBackend();
    var paid = false;
    b.on(
      'POST /api/app/orders/:id/pay',
      (_, _) => {'mock': true, 'invoiceId': 'MOCK-1043-ab', 'amount': 37900, 'qrText': 'x', 'mockPayPath': '/api/pay/mock/MOCK-1043-ab'},
    );
    b.on('POST /api/pay/mock/MOCK-1043-ab', (_, _) {
      paid = true;
      return {'paymentStatus': 'paid'};
    });
    b.on('GET /api/app/orders/:id/payment', (_, _) => {'paymentStatus': paid ? 'paid' : 'unpaid', 'total': 37900});
    b.on('GET /api/app/orders/:id', (_, _) => orderJson(paymentMethod: 'qpay', paymentStatus: paid ? 'paid' : 'unpaid'));
    final app = await pumpApp(t, b, token: 'tok');
    await open(t, app, PayScreen(order: Order.fromJson(orderJson(paymentMethod: 'qpay'))));

    expect(find.text('QPay төлбөр'), findsOneWidget);
    expect(find.byKey(const Key('amount')), findsOneWidget);
    expect(find.text('37,900₮'), findsOneWidget);
    expect(find.text('Хүчинтэй хугацаа'), findsOneWidget);

    // Төлөөгүй байхад шалгах
    await tapText(t, 'Төлбөр шалгах');
    expect(find.textContaining('Төлбөр хараахан ороогүй байна.', findRichText: true), findsOneWidget);

    await tapText(t, 'Хаан банк');
    expect(paid, isTrue);
    expect(find.text('Төлбөр төлөгдлөө'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await settle(t);
    expect(find.text('Захиалга №1043'), findsOneWidget);
    expect(find.text('Төлсөн'), findsOneWidget);
  });

  testWidgets('track: cancel while new (reason sheet), shows cancelled view', (t) async {
    final b = FakeBackend();
    var cancelled = false;
    b.on(
      'GET /api/app/orders/:id',
      (_, _) =>
          cancelled ? {...orderJson(status: 'cancelled', canCancel: false), 'cancelledBy': 'customer', 'cancelReason': 'Хаяг буруу'} : orderJson(),
    );
    b.on('POST /api/app/orders/:id/cancel', (body, _) {
      cancelled = true;
      return {...orderJson(status: 'cancelled', canCancel: false), 'cancelledBy': 'customer', 'cancelReason': body['reason']};
    });
    final app = await pumpApp(t, b, token: 'tok');
    await open(t, app, const TrackScreen(orderId: 12));
    expect(find.text('Захиалга өгсөн'), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    expect(find.text('Хүргэхэд төлнө'), findsOneWidget);

    await tapText(t, 'Захиалга цуцлах');
    expect(find.text('Захиалга цуцлах уу?'), findsOneWidget);
    await tapText(t, 'Хаяг буруу');
    await tapText(t, 'Цуцлах');
    expect(b.bodies('POST /api/app/orders/12/cancel').single, {'reason': 'Хаяг буруу'});
    expect(find.text('Захиалга цуцлагдсан'), findsOneWidget);
    expect(find.text('Та цуцалсан: хаяг буруу'), findsOneWidget);
    expect(find.text('Төлбөр аваагүй тул буцаах мөнгө байхгүй.'), findsOneWidget);
  });

  testWidgets('track: no cancel button once preparing; courier shown on the way', (t) async {
    final b = FakeBackend();
    b.on(
      'GET /api/app/orders/:id',
      (_, _) => {
        ...orderJson(status: 'on_the_way', canCancel: false),
        'courier': {'name': 'Э. Бат-Эрдэнэ', 'phone': '99110002'},
      },
    );
    final app = await pumpApp(t, b, token: 'tok');
    await open(t, app, const TrackScreen(orderId: 12));
    expect(find.text('Захиалга цуцлах'), findsNothing);
    expect(find.text('Э. Бат-Эрдэнэ'), findsOneWidget);
    expect(find.text('Хүргэлт замд явна'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
  });
}
