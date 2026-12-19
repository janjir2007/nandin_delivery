// API-ийн JSON → Dart. Мөнгөн дүн бүгд серверээс ирнэ, апп нэмж хасахгүй (CLAUDE.md).

int _int(dynamic v) => v is int
    ? v
    : v is num
    ? v.round()
    : int.tryParse('$v') ?? 0;
int? _intOrNull(dynamic v) => v == null ? null : _int(v);
double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
double? _numOrNull(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
String _str(dynamic v) => v is String ? v : (v == null ? '' : '$v');
bool _bool(dynamic v, [bool def = false]) => v is bool ? v : def;
Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? v.whereType<Map<dynamic, dynamic>>().map((m) => Map<String, dynamic>.from(m)).toList() : [];
DateTime? _date(dynamic v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// { "5": 1, "2": 0, "1": 1 } → {5: 1, 1: 1} (тэгүүдгүй)
Map<int, int> _packs(dynamic v) {
  final out = <int, int>{};
  _map(v).forEach((k, n) {
    final size = int.tryParse(k);
    final count = _int(n);
    if (size != null && count > 0) out[size] = count;
  });
  return out;
}

/// Жагсаалт эсвэл { items: [...] } хариу
List<Map<String, dynamic>> listItems(dynamic data) => data is Map ? _list(data['items']) : _list(data);

/// Нэвтэрсэн ажилтан (GET /api/staff/me)
class Staff {
  final int id;
  final String code;
  final String name;
  final String role; // store | courier
  final String phone;

  const Staff({required this.id, required this.code, this.name = '', this.role = 'courier', this.phone = ''});

  bool get isCourier => role == 'courier';

  factory Staff.fromJson(dynamic json) {
    final j = _map(json);
    return Staff(id: _int(j['id']), code: _str(j['code']), name: _str(j['name']), role: _str(j['role']), phone: _str(j['phone']));
  }
}

/// Захиалгын мөр (серверт хадгалсан нэр, тоо хэмжээ, дүн)
class OrderLine {
  final String productName;
  final String unit; // piece | kg | pack
  final double quantity; // piece: ширхэг, kg: кг, pack: нийт кг
  final Map<int, int> packs;
  final int pieces;
  final List<String> options;
  final int total;
  final double? weighedKg;

  const OrderLine({
    required this.productName,
    required this.unit,
    required this.quantity,
    this.total = 0,
    this.packs = const {},
    this.pieces = 0,
    this.options = const [],
    this.weighedKg,
  });

  factory OrderLine.fromJson(dynamic json) {
    final j = _map(json);
    return OrderLine(
      productName: _str(j['productName']),
      unit: _str(j['unit']),
      quantity: _num(j['quantity']),
      packs: _packs(j['packs']),
      pieces: _int(j['pieces']),
      options: _list(j['options']).map((o) => _str(o['name'])).where((n) => n.isNotEmpty).toList(),
      total: _int(j['total']),
      weighedKg: _numOrNull(j['weighedKg']),
    );
  }
}

/// Хүргэлтийн ажилтны харах захиалга (GET /api/staff/orders)
class Order {
  final int id;
  final int number;
  final String status; // ready | on_the_way | delivered (+ бусад)
  final String statusLabel;
  final String type; // normal | ts
  final String addressLabel;
  final String addressText;
  final String addressNote;
  final double? lat;
  final double? lng;
  final String phone;
  final String customerName;
  final String note;
  final String? deliveryDate;
  final bool asap;
  final String timeSlot;
  final String paymentMethod; // qpay | card | cash
  final String paymentStatus; // unpaid | paid | refunded
  final int total;

  /// Хаалган дээр авах дүн (серверийн toCollect). 0 бол төлөгдсөн.
  final int toCollect;

  /// Хүргэхдээ авсан дүн (хүргэгдсэн захиалгад)
  final int collectedAmount;
  final int? courierId;
  final DateTime? deliveredAt;
  final List<OrderLine> items;

  const Order({
    required this.id,
    required this.number,
    required this.status,
    this.statusLabel = '',
    this.type = 'normal',
    this.addressLabel = '',
    this.addressText = '',
    this.addressNote = '',
    this.lat,
    this.lng,
    this.phone = '',
    this.customerName = '',
    this.note = '',
    this.deliveryDate,
    this.asap = true,
    this.timeSlot = '',
    this.paymentMethod = 'cash',
    this.paymentStatus = 'unpaid',
    this.total = 0,
    this.toCollect = 0,
    this.collectedAmount = 0,
    this.courierId,
    this.deliveredAt,
    this.items = const [],
  });

  bool get ready => status == 'ready';
  bool get onTheWay => status == 'on_the_way';
  bool get delivered => status == 'delivered';
  bool get hasCoords => lat != null && lng != null;

  /// Барааны тоо (мөрийн тоо)
  int get itemCount => items.length;

  factory Order.fromJson(dynamic json) {
    final j = _map(json);
    final courier = _map(j['courier']);
    return Order(
      id: _int(j['id']),
      number: _int(j['number']),
      status: _str(j['status']),
      statusLabel: _str(j['statusLabel']),
      type: _str(j['type']),
      addressLabel: _str(j['addressLabel']),
      addressText: _str(j['addressText']),
      addressNote: _str(j['addressNote']),
      lat: _numOrNull(j['lat']),
      lng: _numOrNull(j['lng']),
      phone: _str(j['phone']),
      customerName: _str(j['customerName']),
      note: _str(j['note']),
      deliveryDate: j['deliveryDate'] is String ? j['deliveryDate'] as String : null,
      asap: _bool(j['asap'], true),
      timeSlot: _str(j['timeSlot']),
      paymentMethod: _str(j['paymentMethod']),
      paymentStatus: _str(j['paymentStatus']),
      total: _int(j['total']),
      toCollect: _int(j['toCollect']),
      collectedAmount: _int(j['collectedAmount']),
      courierId: _intOrNull(j['courierId']) ?? (courier.isEmpty ? null : _intOrNull(courier['id'])),
      deliveredAt: _date(j['deliveredAt']),
      items: _list(j['items']).map(OrderLine.fromJson).toList(),
    );
  }
}
