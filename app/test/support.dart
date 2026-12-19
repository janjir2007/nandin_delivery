import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/api.dart';
import 'package:nandin_app/labels.dart';
import 'package:nandin_app/main.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/state.dart';
import 'package:nandin_app/widgets/ui.dart';

typedef Handler = FutureOr<Object?> Function(Map<String, dynamic> body, http.Request req);

/// Хариу + статус (алдааны хариуд)
class Reply {
  final int status;
  final Object? body;
  const Reply(this.status, this.body);
}

/// Серверийн оронд: каталог нь жинхэнэ seed-ээс (test/fixtures/catalog.json), бусдыг тест бүр тохируулна.
class FakeBackend {
  final Map<String, dynamic> catalog = jsonDecode(File('test/fixtures/catalog.json').readAsStringSync()) as Map<String, dynamic>;
  final calls = <(String, Map<String, dynamic>)>[];
  final _handlers = <String, Handler>{};
  bool offline = false;

  FakeBackend() {
    // Цагаан сарын хүргэх өдрүүд: өнөөдрөөс хамааруулж (тест хугацаа дуусахгүй)
    final now = DateTime.now();
    String day(int add) => isoDate(DateTime(now.year, now.month, now.day + add));
    (catalog['settings'] as Map<String, dynamic>)
      ..['tsFrom'] = day(1)
      ..['tsTo'] = day(6)
      // Хүргэх цагууд (сервер УБ цагаар тооцдог): өнөөдөр 18:00-аас, маргааш 10:00–21:00
      ..['slotDays'] = [
        {
          'date': day(0),
          'label': 'Өнөөдөр',
          'times': ['18:00–19:00', '19:00–20:00', '20:00–21:00'],
        },
        {
          'date': day(1),
          'label': 'Маргааш',
          'times': [for (var h = 10; h < 21; h++) '$h:00–${h + 1}:00'],
        },
      ];
    on('GET /api/app/settings', (_, _) => catalog['settings']);
    on('GET /api/app/animals', (_, _) => catalog['animals']);
    on('GET /api/app/products', (_, _) => catalog['products']);
    on('GET /api/app/me', (_, _) => {'id': 7, 'phone': '55501234', 'name': 'Санаа', 'points': 1200});
    on(
      'GET /api/app/addresses',
      (_, _) => [
        {'id': 3, 'label': 'Гэр', 'text': 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот', 'note': ''},
      ],
    );
    on('GET /api/app/favorites', (_, _) => []);
    on('GET /api/app/notifications', (_, _) => {'items': [], 'unread': 0, 'pages': 0});
    on('GET /api/app/orders', (_, _) => {'items': [], 'pages': 0});
  }

  void on(String key, Handler h) => _handlers[key] = h;

  /// 'POST /api/app/cart/preview' гэх мэт дуудлагын биеүүд
  List<Map<String, dynamic>> bodies(String key) => calls.where((c) => c.$1 == key).map((c) => c.$2).toList();

  List<Map<String, dynamic>> product(bool Function(Map<String, dynamic>) test) =>
      (catalog['products'] as List).cast<Map<String, dynamic>>().where(test).toList();

  Product productByCode(String code) => Product.fromJson(product((p) => p['code'] == code).single);

  late final MockClient client = MockClient((req) async {
    final key = '${req.method} ${req.url.path}';
    final body = req.body.isEmpty ? <String, dynamic>{} : (jsonDecode(req.body) as Map).cast<String, dynamic>();
    calls.add((key, body));
    if (offline) throw const SocketException('offline');
    var h = _handlers[key];
    if (h == null) {
      // /api/app/orders/12 → 'GET /api/app/orders/:id'
      final generic = key.replaceAll(RegExp(r'/\d+'), '/:id');
      h = _handlers[generic];
    }
    if (h == null) return http.Response(jsonEncode({'message': 'Ийм хаяг олдсонгүй.'}), 404);
    final out = await h(body, req);
    final reply = out is Reply ? out : Reply(200, out);
    return http.Response.bytes(utf8.encode(jsonEncode(reply.body)), reply.status, headers: {'content-type': 'application/json; charset=utf-8'});
  });
}

/// Утасны хэмжээ (393×852) + апп. [token] өгвөл нэвтэрсэн, [guest] бол "Эхлээд цэс үзэх".
Future<AppState> pumpApp(WidgetTester t, FakeBackend backend, {String? token, bool guest = false, bool reduceMotion = true}) async {
  t.view.physicalSize = const Size(393 * 3, 852 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  if (reduceMotion) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  FlutterSecureStorage.setMockInitialValues({ApiClient.tokenKey: ?token});
  final app = AppState(ApiClient(baseUrl: 'http://test', client: backend.client));
  await app.init();
  if (guest) app.browseAsGuest();
  await t.pumpWidget(NandinApp(state: app));
  await settle(t);
  return app;
}

/// pumpAndSettle-ийн оронд: эргэлддэг spinner, хөвөх зураг байсан ч зогсохгүй
Future<void> settle(WidgetTester t, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Энэ хуудсыг шууд root navigator дээр нээнэ
Future<void> open(WidgetTester t, AppState app, Widget page) async {
  unawaited(app.navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => page)));
  await settle(t);
}

/// Товчийг (Pressable-ийн semantics label эсвэл текстээр) олж дарна
Future<void> tapText(WidgetTester t, String text) async {
  final f = find.text(text);
  expect(f, findsWidgets, reason: '"$text" олдсонгүй');
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: false);
  await settle(t);
}

Future<void> tapLabel(WidgetTester t, String label) async {
  final f = find.bySemanticsLabel(label);
  expect(f, findsWidgets, reason: '"$label" олдсонгүй');
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: false);
  await settle(t);
}

/// Дээд хуудасны "Буцах" товч
Future<void> back(WidgetTester t) async {
  await t.tap(find.byWidgetPredicate((w) => w is IconBtn && w.label == 'Буцах').last, warnIfMissed: false);
  await settle(t);
}

/// Захиалгын жишээ (сервер буцаадаг хэлбэр)
Map<String, dynamic> orderJson({
  int id = 12,
  int number = 1043,
  String status = 'new',
  String paymentMethod = 'cash',
  String paymentStatus = 'unpaid',
  int total = 37900,
  bool canCancel = true,
}) => {
  'id': id,
  'number': number,
  'status': status,
  'type': 'normal',
  'addressLabel': 'Гэр',
  'addressText': 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот',
  'asap': true,
  'timeSlot': '',
  'paymentMethod': paymentMethod,
  'paymentStatus': paymentStatus,
  'paidAmount': 0,
  'subtotal': total - 5000,
  'discount': 0,
  'promoPct': 0,
  'pointsUsed': 0,
  'deliveryFee': 5000,
  'total': total,
  'refundAmount': 0,
  'dueAmount': 0,
  'canCancel': canCancel,
  'statusLabel': 'Шинэ',
  'items': [
    {
      'productId': 1,
      'productName': 'Махан пицца',
      'unit': 'piece',
      'quantity': 1,
      'packs': {},
      'options': [],
      'unitPrice': 32900,
      'discountPct': 0,
      'total': total - 5000,
    },
  ],
  'courier': null,
};
