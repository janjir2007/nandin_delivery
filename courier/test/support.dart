import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_courier/api.dart';
import 'package:nandin_courier/main.dart';
import 'package:nandin_courier/state.dart';

typedef Handler = FutureOr<Object?> Function(Map<String, dynamic> body, http.Request req);

/// Хариу + статус (алдааны хариуд)
class Reply {
  final int status;
  final Object? body;
  const Reply(this.status, this.body);
}

const me = {'id': 2, 'code': 'K-01', 'name': 'Э. Бат-Эрдэнэ', 'role': 'courier', 'phone': '88112233'};
const _labels = {'ready': 'Хүргэлтэд бэлэн', 'on_the_way': 'Замд явна', 'delivered': 'Хүргэсэн'};

/// Серверийн оронд: /api/staff-ийн хүргэлтийн дүрмийг (scope, авах, төлөв) санах ойд дуурайна.
class FakeBackend {
  final calls = <(String, Map<String, dynamic>)>[];
  final _handlers = <String, Handler>{};
  final orders = <Map<String, dynamic>>[];
  bool offline = false;

  FakeBackend() {
    on('POST /api/staff/login', (body, _) {
      if (body['code'] == 'K-01' && body['pin'] == '1234') return {'token': 'tok-k01', 'staff': me};
      return const Reply(401, {'message': 'Код эсвэл PIN буруу байна.'});
    });
    on('GET /api/staff/me', (_, _) => me);
    on('GET /api/staff/orders', (_, req) {
      final scope = req.url.queryParameters['scope'] ?? 'available';
      final mine = me['id'];
      return orders.where((o) {
        return switch (scope) {
          'available' => o['status'] == 'ready' && (o['courierId'] == null || o['courierId'] == mine),
          'mine' => o['courierId'] == mine && ['ready', 'on_the_way'].contains(o['status']),
          _ => o['courierId'] == mine && o['status'] == 'delivered',
        };
      }).map(view).toList();
    });
    on('POST /api/staff/orders/:id/take', (_, req) {
      final o = byId(req);
      if (o['status'] != 'ready') return const Reply(409, {'message': '«Замд явна» төлөвтэй захиалгыг авах боломжгүй.'});
      if (o['courierId'] != null && o['courierId'] != me['id']) return const Reply(409, {'message': 'Энэ захиалгыг өөр хүргэлтийн ажилтан авсан.'});
      o['courierId'] = me['id'];
      return view(o);
    });
    on('POST /api/staff/orders/:id/status', (body, req) {
      final o = byId(req);
      final to = body['status'];
      final ok = (o['status'] == 'ready' && to == 'on_the_way') || (o['status'] == 'on_the_way' && to == 'delivered');
      if (!ok) return const Reply(409, {'message': 'Энэ төлөв рүү шилжүүлэх боломжгүй.'});
      if (o['courierId'] != null && o['courierId'] != me['id']) return const Reply(409, {'message': 'Энэ захиалгыг өөр хүргэлтийн ажилтан авсан.'});
      o['courierId'] = me['id'];
      if (to == 'delivered') {
        o['collectedAmount'] = collect(o);
        o['paymentStatus'] = 'paid';
        o['dueAmount'] = 0;
        o['deliveredAt'] = DateTime.now().toUtc().toIso8601String();
      }
      o['status'] = to;
      return view(o);
    });
  }

  Map<String, dynamic> byId(http.Request req) {
    final id = int.parse(RegExp(r'/orders/(\d+)').firstMatch(req.url.path)!.group(1)!);
    return orders.firstWhere((o) => o['id'] == id);
  }

  static int collect(Map<String, dynamic> o) {
    if (['delivered', 'cancelled'].contains(o['status'])) return 0;
    return o['paymentStatus'] == 'unpaid' ? o['total'] as int : o['dueAmount'] as int;
  }

  /// Серверийн view(): statusLabel, toCollect нэмнэ
  static Map<String, dynamic> view(Map<String, dynamic> o) => {...o, 'statusLabel': _labels[o['status']] ?? '', 'toCollect': collect(o)};

  void on(String key, Handler h) => _handlers[key] = h;

  List<Map<String, dynamic>> bodies(String key) => calls.where((c) => c.$1 == key).map((c) => c.$2).toList();
  int count(String key) => calls.where((c) => c.$1 == key).length;

  late final MockClient client = MockClient((req) async {
    final key = '${req.method} ${req.url.path}';
    final body = req.body.isEmpty ? <String, dynamic>{} : (jsonDecode(req.body) as Map).cast<String, dynamic>();
    calls.add((key, body));
    if (offline) throw const SocketException('offline');
    var h = _handlers[key];
    h ??= _handlers[key.replaceAll(RegExp(r'/\d+'), '/:id')];
    if (h == null) return http.Response(jsonEncode({'message': 'Ийм хаяг олдсонгүй.'}), 404);
    final out = await h(body, req);
    final reply = out is Reply ? out : Reply(200, out);
    return http.Response.bytes(utf8.encode(jsonEncode(reply.body)), reply.status, headers: {'content-type': 'application/json; charset=utf-8'});
  });
}

/// Захиалгын жишээ (сервер буцаадаг хэлбэр)
Map<String, dynamic> orderJson({
  int id = 12,
  int number = 1043,
  String status = 'ready',
  int? courierId,
  String paymentMethod = 'cash',
  String paymentStatus = 'unpaid',
  int total = 64800,
  int dueAmount = 0,
  String addressText = 'Хан-Уул, 15-р хороо, 24-р байр, 56 тоот',
  double? lat = 47.8921,
  double? lng = 106.9057,
}) => {
  'id': id,
  'number': number,
  'status': status,
  'type': 'normal',
  'addressLabel': 'Гэр',
  'addressText': addressText,
  'addressNote': 'Орцны код 1234',
  'lat': lat,
  'lng': lng,
  'phone': '99112233',
  'customerName': 'Санаа',
  'note': 'Хаалганы хонх эвдэрсэн',
  'asap': true,
  'timeSlot': '',
  'paymentMethod': paymentMethod,
  'paymentStatus': paymentStatus,
  'total': total,
  'dueAmount': dueAmount,
  'collectedAmount': 0,
  'courierId': courierId,
  'deliveredAt': null,
  'items': [
    {'productName': 'Махан пицца', 'unit': 'piece', 'quantity': 1, 'packs': {}, 'options': [{'name': 'Том'}], 'total': 32900},
    {'productName': 'Үхрийн гол махан стейк', 'unit': 'kg', 'quantity': 1.5, 'packs': {}, 'options': [], 'total': 26900, 'weighedKg': 1.7},
  ],
  'courier': null,
};

/// Утасны хэмжээ (393×852) + апп. [token] өгвөл нэвтэрсэн.
Future<CourierState> pumpApp(WidgetTester t, FakeBackend backend, {String? token, List<Uri>? launched, bool reduceMotion = true}) async {
  t.view.physicalSize = const Size(393 * 3, 852 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  if (reduceMotion) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  FlutterSecureStorage.setMockInitialValues({ApiClient.tokenKey: ?token});
  final state = CourierState(
    ApiClient(baseUrl: 'http://test', client: backend.client),
    launcher: (uri) async {
      launched?.add(uri);
      return true;
    },
  );
  await state.init();
  await t.pumpWidget(CourierApp(state: state));
  await settle(t);
  return state;
}

/// pumpAndSettle-ийн оронд: эргэлддэг spinner байсан ч зогсохгүй
Future<void> settle(WidgetTester t, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Товчийг текстээр олж дарна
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
