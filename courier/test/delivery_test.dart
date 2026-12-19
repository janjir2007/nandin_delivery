import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_courier/state.dart';

import 'support.dart';

Finder inKey(String key, Finder f) => find.descendant(of: find.byKey(ValueKey(key)), matching: f);

Finder rich(String text) => find.text(text, findRichText: true);

Future<void> tapIn(WidgetTester t, String key, String text) async {
  final f = inKey(key, find.text(text));
  expect(f, findsOneWidget, reason: '$key: "$text" олдсонгүй');
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f, warnIfMissed: false);
  await settle(t);
}

/// "Замд гарлаа" → "Хүргэж өгсөн" → "Баталгаажуулах"
Future<void> deliverCurrent(WidgetTester t) async {
  await tapText(t, 'Замд гарлаа');
  await tapText(t, 'Хүргэж өгсөн');
  await tapText(t, 'Баталгаажуулах');
}

void main() {
  late FakeBackend b;
  late List<Uri> launched;

  setUp(() {
    b = FakeBackend();
    launched = [];
  });

  testWidgets('Авч явах → Замд гарлаа → Хүргэж өгсөн, with call, map and confirm sheet', (t) async {
    b.orders.add(orderJson());
    final app = await pumpApp(t, b, token: 'tok-k01', launched: launched);

    // Авах захиалга: №, цаг, хаяг, бүтээгдэхүүний тоо, авах дүн
    const job = 'job-12';
    expect(find.text('Авах захиалга'), findsOneWidget);
    expect(inKey(job, find.text('№1043')), findsOneWidget);
    expect(inKey(job, find.text('Аль болох хурдан')), findsOneWidget);
    expect(inKey(job, find.text('Хан-Уул, 15-р хороо, 24-р байр, 56 тоот')), findsOneWidget);
    expect(inKey(job, find.text('2 бүтээгдэхүүн')), findsOneWidget);
    expect(inKey(job, find.text('Бэлнээр авах')), findsOneWidget);
    expect(inKey(job, find.text('64,800₮')), findsOneWidget);

    // demo take(): авмагц "Замд" руу
    await tapIn(t, job, 'Авч явах');
    expect(b.count('POST /api/staff/orders/12/take'), 1);
    expect(app.tab, CourierState.runTab);

    const run = 'run-12';
    expect(inKey(run, find.text('№1043')), findsOneWidget);
    expect(inKey(run, find.text('Хан-Уул, 15-р хороо, 24-р байр, 56 тоот')), findsOneWidget);
    expect(inKey(run, find.text('Санаа')), findsOneWidget);
    expect(inKey(run, rich('Тэмдэглэл: Орцны код 1234. Хаалганы хонх эвдэрсэн')), findsOneWidget);
    expect(inKey(run, rich('Махан пицца, том 1 ш')), findsOneWidget);
    expect(inKey(run, rich('Үхрийн гол махан стейк 1.7 кг')), findsOneWidget); // жинлэсэн жин
    expect(inKey(run, find.text('Бэлнээр авах')), findsOneWidget);
    expect(inKey(run, find.text('64,800₮')), findsOneWidget);

    await tapLabel(t, 'Захиалагч руу залгах');
    expect(launched.last, Uri.parse('tel:99112233'));
    await tapIn(t, run, 'Газрын зураг нээх');
    expect(launched.last.host, 'www.google.com');
    expect(launched.last.queryParameters['query'], '47.8921,106.9057');

    await tapText(t, 'Замд гарлаа');
    expect(b.bodies('POST /api/staff/orders/12/status').single, {'status': 'on_the_way'});
    expect(find.text('Хүргэж өгсөн'), findsOneWidget);

    // "Хүлээлгэж өгөх" sheet авах дүнг дахин харуулна; "Болих" бол хүсэлт явуулахгүй
    await tapText(t, 'Хүргэж өгсөн');
    expect(find.text('Хүлээлгэж өгөх'), findsOneWidget);
    expect(find.text('64,800₮'), findsNWidgets(2));
    expect(find.text('Мөнгөө авсны дараа баталгаажуулна уу.'), findsOneWidget);
    await tapText(t, 'Болих');
    expect(find.text('Хүлээлгэж өгөх'), findsNothing);
    expect(b.bodies('POST /api/staff/orders/12/status'), hasLength(1));

    await tapText(t, 'Хүргэж өгсөн');
    await tapText(t, 'Баталгаажуулах');
    expect(b.bodies('POST /api/staff/orders/12/status').last, {'status': 'delivered'});
    expect(find.text('Хүргэлт баталгаажлаа'), findsOneWidget);

    // demo fin(): бэлэн захиалга үлдээгүй тул "Түүх"
    expect(app.tab, CourierState.earnTab);
    expect(find.text('Хүргэлтийн түүх'), findsOneWidget);
    expect(find.text('Өнөөдөр, 1'), findsOneWidget);
    expect(find.text('Нийт авсан мөнгө'), findsOneWidget);
    expect(find.text('64,800₮'), findsOneWidget);
    expect(inKey('done-12', find.text('Авсан 64,800₮')), findsOneWidget);

    await tapText(t, 'Замд');
    expect(find.text('Идэвхтэй хүргэлт алга'), findsOneWidget);
  });

  testWidgets('amount to collect: cash total, QPay weigh-in difference, fully paid', (t) async {
    b.orders.addAll([
      orderJson(id: 1, number: 1001, courierId: 2, total: 37900),
      orderJson(id: 2, number: 1002, courierId: 2, paymentMethod: 'qpay', paymentStatus: 'paid', total: 72830, dueAmount: 7980),
      orderJson(id: 3, number: 1003, courierId: 2, paymentMethod: 'qpay', paymentStatus: 'paid', total: 40000, lat: null, lng: null),
      orderJson(id: 4, number: 1004, paymentMethod: 'card', total: 51200),
    ]);
    final app = await pumpApp(t, b, token: 'tok-k01', launched: launched);

    // Өөрийн авсан захиалга "Авах захиалга"-д давхар гарахгүй
    expect(find.byKey(const ValueKey('job-1')), findsNothing);
    expect(inKey('job-4', find.text('Картаар авах')), findsOneWidget);
    expect(inKey('job-4', find.text('51,200₮')), findsOneWidget);

    await tapText(t, 'Замд');
    expect(inKey('run-1', find.text('Бэлнээр авах')), findsOneWidget);
    expect(inKey('run-1', find.text('37,900₮')), findsOneWidget);

    await tapLabel(t, '№1002');
    expect(inKey('run-2', find.text('Жингийн зөрүү авах')), findsOneWidget);
    expect(inKey('run-2', find.text('7,980₮')), findsOneWidget);
    expect(inKey('run-2', find.text('72,830₮')), findsNothing); // нийт дүнг биш

    await tapLabel(t, '№1003');
    expect(inKey('run-3', find.text('Төлсөн, QPay')), findsOneWidget);
    expect(inKey('run-3', find.text('40,000₮')), findsOneWidget);
    // Координатгүй бол хаягийн текстээр газрын зураг
    await tapIn(t, 'run-3', 'Газрын зураг нээх');
    expect(launched.last.queryParameters['query'], 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот');

    // Төлөгдсөн: мөнгө авахгүй гэж баталгаажуулна
    await tapText(t, 'Замд гарлаа');
    await tapText(t, 'Хүргэж өгсөн');
    expect(find.text('Төлбөр төлөгдсөн. Мөнгө авахгүй.'), findsOneWidget);
    expect(find.text('Мөнгөө авсны дараа баталгаажуулна уу.'), findsNothing);
    await tapText(t, 'Баталгаажуулах');
    // Бэлэн захиалга (1004) үлдсэн тул "Захиалга"
    expect(app.tab, CourierState.jobsTab);

    for (final id in [1, 2]) {
      await tapText(t, 'Замд');
      expect(find.byKey(ValueKey('run-$id')), findsOneWidget);
      await deliverCurrent(t);
    }
    expect(app.collectedToday, 37900 + 7980);
    await tapText(t, 'Түүх');
    expect(find.text('Өнөөдөр, 3'), findsOneWidget);
    expect(find.text('45,880₮'), findsOneWidget);
    expect(inKey('done-3', find.text('Урьдчилж төлсөн')), findsOneWidget);
    expect(inKey('done-2', find.text('Авсан 7,980₮')), findsOneWidget);
  });

  testWidgets('already taken by another courier: backend message, list refreshes', (t) async {
    b.orders.addAll([orderJson(), orderJson(id: 13, number: 1044)]);
    final app = await pumpApp(t, b, token: 'tok-k01');
    expect(find.byKey(const ValueKey('job-12')), findsOneWidget);

    // Өөр ажилтан энэ хооронд авчихсан
    b.orders.first['courierId'] = 9;
    final before = b.count('GET /api/staff/orders');
    await tapIn(t, 'job-12', 'Авч явах');
    expect(find.text('Энэ захиалгыг өөр хүргэлтийн ажилтан авсан.'), findsOneWidget);
    expect(b.count('GET /api/staff/orders'), greaterThan(before));
    expect(app.tab, CourierState.jobsTab);
    expect(find.byKey(const ValueKey('job-12')), findsNothing);
    expect(find.byKey(const ValueKey('job-13')), findsOneWidget);

    // Авсны дараа өөр ажилтан хөдөлгөсөн (жишээ нь дэлгүүр дахин хуваарилсан): "Замд гарлаа" → 409
    await tapIn(t, 'job-13', 'Авч явах');
    expect(find.byKey(const ValueKey('run-13')), findsOneWidget);
    b.orders.last['courierId'] = 9;
    await tapText(t, 'Замд гарлаа');
    expect(find.text('Энэ захиалгыг өөр хүргэлтийн ажилтан авсан.'), findsOneWidget);
    expect(find.text('Идэвхтэй хүргэлт алга'), findsOneWidget);
  });

  testWidgets('refreshes every 15 seconds and on pull-to-refresh', (t) async {
    await pumpApp(t, b, token: 'tok-k01');
    expect(find.text('Бэлэн захиалга алга'), findsOneWidget);
    b.orders.add(orderJson());
    await t.pump(const Duration(seconds: 15));
    await settle(t);
    expect(find.byKey(const ValueKey('job-12')), findsOneWidget);

    b.orders.add(orderJson(id: 13, number: 1044));
    await t.fling(find.text('Авах захиалга'), const Offset(0, 400), 1000);
    await settle(t, 20);
    expect(find.byKey(const ValueKey('job-13')), findsOneWidget);
  });

  testWidgets('offline: Mongolian message + retry; stale list keeps a banner', (t) async {
    b.offline = true;
    await pumpApp(t, b, token: 'tok-k01');
    expect(find.text('Холболт тасарлаа'), findsOneWidget);
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsOneWidget);

    b.offline = false;
    b.orders.add(orderJson());
    await tapText(t, 'Дахин оролдох');
    expect(find.byKey(const ValueKey('job-12')), findsOneWidget);

    // Өгөгдөлтэй үед тасарвал жагсаалт хэвээр, дээр нь мэдэгдэл
    b.offline = true;
    await t.pump(const Duration(seconds: 15));
    await settle(t);
    expect(find.byKey(const ValueKey('job-12')), findsOneWidget);
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsOneWidget);
    b.offline = false;
    await tapText(t, 'Дахин оролдох');
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsNothing);

    // Үйлдэл хийх үед тасарвал монгол мессеж
    b.offline = true;
    await tapIn(t, 'job-12', 'Авч явах');
    expect(find.textContaining('Сервертэй холбогдож чадсангүй'), findsWidgets);
  });
}
