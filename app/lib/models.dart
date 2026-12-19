// API-ийн JSON → Dart. Мөнгөн дүн бүгд серверээс ирнэ, апп нэмж хасахгүй (CLAUDE.md).

int _int(dynamic v) => v is int
    ? v
    : v is num
    ? v.round()
    : int.tryParse('$v') ?? 0;
int? _intOrNull(dynamic v) => v == null ? null : _int(v);
double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
double? _numOrNull(dynamic v) => v == null ? null : _num(v);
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

class Customer {
  final int id;
  final String phone;
  final String name;
  final int points;

  const Customer({required this.id, required this.phone, this.name = '', this.points = 0});

  factory Customer.fromJson(dynamic json) {
    final j = _map(json);
    return Customer(id: _int(j['id']), phone: _str(j['phone']), name: _str(j['name']), points: _int(j['points']));
  }
}

class Address {
  final int id;
  final String label;
  final String text;
  final String note;

  const Address({required this.id, required this.label, required this.text, this.note = ''});

  factory Address.fromJson(dynamic json) {
    final j = _map(json);
    return Address(id: _int(j['id']), label: _str(j['label']), text: _str(j['text']), note: _str(j['note']));
  }
}

/// Хүргэх цагийн өдөр (/settings slotDays): серверийн УБ цагаар тооцсон 1 цагийн завсрууд
class SlotDay {
  final String date; // yyyy-MM-dd
  final String label; // Өнөөдөр | Маргааш
  final List<String> times; // "15:00–16:00"

  const SlotDay({required this.date, required this.label, this.times = const []});

  factory SlotDay.fromJson(dynamic json) {
    final j = _map(json);
    return SlotDay(
      date: _str(j['date']),
      label: _str(j['label']),
      times: (j['times'] is List ? j['times'] as List : const []).whereType<String>().toList(),
    );
  }
}

/// Ажлын цаг, нээлттэй эсэх, хүргэлтийн төлбөр (/settings)
class ShopSettings {
  final bool isOpen;
  final bool openNow;
  final int openHour;
  final int closeHour;
  final String hours;
  final int deliveryFee;

  /// Цагаан сарын хүргэх өдрүүд (yyyy-MM-dd, хоёулаа орно). null бол урьдчилсан захиалга авахгүй.
  final String? tsFrom;
  final String? tsTo;

  /// Хүргэх цагууд: өнөөдрийн үлдсэн, маргаашийн (ажлын цагаас, backend тооцно)
  final List<SlotDay> slotDays;

  const ShopSettings({
    this.isOpen = true,
    this.openNow = true,
    this.openHour = 10,
    this.closeHour = 21,
    this.hours = '10:00–21:00',
    this.deliveryFee = 5000,
    this.tsFrom,
    this.tsTo,
    this.slotDays = const [],
  });

  factory ShopSettings.fromJson(dynamic json) {
    final j = _map(json);
    return ShopSettings(
      isOpen: _bool(j['isOpen'], true),
      openNow: _bool(j['openNow'], true),
      openHour: _int(j['openHour'] ?? 10),
      closeHour: _int(j['closeHour'] ?? 21),
      hours: _str(j['hours']),
      deliveryFee: _int(j['deliveryFee']),
      tsFrom: j['tsFrom'] is String ? j['tsFrom'] as String : null,
      tsTo: j['tsTo'] is String ? j['tsTo'] as String : null,
      slotDays: _list(j['slotDays']).map(SlotDay.fromJson).toList(),
    );
  }
}

class OptionItem {
  final int id;
  final String name;
  final String note;
  final int priceDelta;
  final bool isDefault;

  const OptionItem({required this.id, required this.name, this.note = '', this.priceDelta = 0, this.isDefault = false});

  factory OptionItem.fromJson(dynamic json) {
    final j = _map(json);
    return OptionItem(
      id: _int(j['id']),
      name: _str(j['name']),
      note: _str(j['note']),
      priceDelta: _int(j['priceDelta']),
      isDefault: _bool(j['isDefault']),
    );
  }
}

class OptionGroup {
  final int id;
  final String title;
  final String type; // single | multi
  final List<OptionItem> options;

  const OptionGroup({required this.id, required this.title, required this.type, required this.options});

  bool get multi => type == 'multi';

  /// single бүлгийн анхны сонголт (isDefault, байхгүй бол эхнийх) — серверийн дүрэмтэй ижил
  OptionItem? get initial => multi || options.isEmpty ? null : options.firstWhere((o) => o.isDefault, orElse: () => options.first);

  factory OptionGroup.fromJson(dynamic json) {
    final j = _map(json);
    return OptionGroup(
      id: _int(j['id']),
      title: _str(j['title']),
      type: _str(j['type']),
      options: _list(j['options']).map(OptionItem.fromJson).toList(),
    );
  }
}

class Product {
  final int id;
  final String code;
  final String name;
  final String subtitle;
  final String cut;
  final String unit; // piece | kg | pack
  final int price; // piece: 1 ширхэг, kg/pack: 1 кг
  final double? piecesPerKg;
  final String description;
  final String ingredients;
  final String image;
  final bool inStock;
  final bool featured;
  final String category; // hot | frozen | raw | ts
  final String? animal; // cow | sheep | chicken | pig
  final List<OptionGroup> optionGroups;

  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.price,
    required this.category,
    this.code = '',
    this.subtitle = '',
    this.cut = '',
    this.piecesPerKg,
    this.description = '',
    this.ingredients = '',
    this.image = '',
    this.inStock = true,
    this.featured = false,
    this.animal,
    this.optionGroups = const [],
  });

  bool get byKg => unit == 'kg';
  bool get byPack => unit == 'pack';
  bool get isTs => category == 'ts';

  /// Анхны сонголтууд (single бүлэг бүрийн default)
  List<int> get defaultOptions => [for (final g in optionGroups) ?g.initial?.id];

  factory Product.fromJson(dynamic json) {
    final j = _map(json);
    final animal = _map(j['animal']);
    return Product(
      id: _int(j['id']),
      code: _str(j['code']),
      name: _str(j['name']),
      subtitle: _str(j['subtitle']),
      cut: _str(j['cut']),
      unit: _str(j['unit']),
      price: _int(j['price']),
      piecesPerKg: _numOrNull(j['piecesPerKg']),
      description: _str(j['description']),
      ingredients: _str(j['ingredients']),
      image: _str(j['image']),
      inStock: _bool(j['inStock'], true),
      featured: _bool(j['featured']),
      category: _str(_map(j['category'])['key']),
      animal: animal['key'] is String ? animal['key'] as String : null,
      optionGroups: _list(j['optionGroups']).map(OptionGroup.fromJson).toList(),
    );
  }
}

class Animal {
  final int id;
  final String key;
  final String name;

  const Animal({required this.id, required this.key, required this.name});

  factory Animal.fromJson(dynamic json) {
    final j = _map(json);
    return Animal(id: _int(j['id']), key: _str(j['key']), name: _str(j['name']));
  }
}

/// Сагсны нэг мөр (апп талд). Зөвхөн юу, хэд гэдгийг хадгална — үнийг сервер тооцно.
class CartLine {
  final Product product;
  final List<int> options;

  /// piece: ширхэг (1–20)
  final int quantity;

  /// kg: 0.5–5 (0.1 нарийвчлал); pack: бүхэл кг (сервер 5→2→1 уутаар хуваана)
  final double kg;

  /// pack: гараар сонгосон уутнууд {5: 1, 2: 1}
  final Map<int, int>? packs;

  /// pack: хүссэн ширхэг (сервер хамгийн цөөн уутаар тооцно)
  final int? pieces;

  CartLine({required this.product, List<int>? options, this.quantity = 1, this.kg = 1, this.packs, this.pieces}) : options = [...?options]..sort();

  /// Нэг бараа, ижил сонголттой мөрүүдийг нэгтгэнэ
  String get key => '${product.id}|${options.join(',')}';

  CartLine copyWith({int? quantity, double? kg, Map<int, int>? packs, int? pieces, bool clearPack = false}) => CartLine(
    product: product,
    options: options,
    quantity: quantity ?? this.quantity,
    kg: kg ?? this.kg,
    packs: clearPack ? null : packs ?? this.packs,
    pieces: clearPack ? null : pieces ?? this.pieces,
  );

  Map<String, dynamic> toJson() {
    final base = <String, dynamic>{'productId': product.id, 'options': options};
    if (product.unit == 'piece') return {...base, 'quantity': quantity};
    if (product.unit == 'kg') return {...base, 'kg': kg};
    if (packs != null) return {...base, 'packs': packs!.map((k, v) => MapEntry('$k', v))};
    if (pieces != null) return {...base, 'pieces': pieces};
    return {...base, 'kg': kg.round()};
  }
}

class LineOption {
  final String group;
  final String name;
  const LineOption(this.group, this.name);

  factory LineOption.fromJson(dynamic json) {
    final j = _map(json);
    return LineOption(_str(j['group']), _str(j['name']));
  }
}

/// Серверийн тооцсон мөр (cart preview болон захиалгын мөр)
class PricedLine {
  final int productId;
  final String productName;
  final String unit;
  final double quantity; // piece: ширхэг, kg: кг, pack: нийт кг
  final Map<int, int> packs;
  final int pieces;
  final List<LineOption> options;
  final int discountPct;
  final int fullTotal; // хөнгөлөлтгүй (preview)
  final int total;
  final double? weighedKg;

  const PricedLine({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.total,
    this.packs = const {},
    this.pieces = 0,
    this.options = const [],
    this.discountPct = 0,
    int? fullTotal,
    this.weighedKg,
  }) : fullTotal = fullTotal ?? total;

  factory PricedLine.fromJson(dynamic json) {
    final j = _map(json);
    final total = _int(j['total']);
    return PricedLine(
      productId: _int(j['productId']),
      productName: _str(j['productName']),
      unit: _str(j['unit']),
      quantity: _num(j['quantity']),
      packs: _packs(j['packs']),
      pieces: _int(j['pieces']),
      options: _list(j['options']).map(LineOption.fromJson).toList(),
      discountPct: _int(j['discountPct']),
      fullTotal: _intOrNull(j['fullTotal']) ?? total,
      total: total,
      weighedKg: _numOrNull(j['weighedKg']),
    );
  }
}

class Unavailable {
  final int productId;
  final String reason;
  const Unavailable(this.productId, this.reason);
}

/// POST /cart/preview
class CartPreview {
  final String type;
  final List<PricedLine> lines;
  final List<Unavailable> unavailable;
  final int subtotal;
  final int promoPct;
  final int discount;
  final int pointsUsed;
  final int deliveryFee;
  final int total;
  final int pointsEarned;
  final bool approximate;
  final bool openNow;

  const CartPreview({
    this.type = 'normal',
    this.lines = const [],
    this.unavailable = const [],
    this.subtotal = 0,
    this.promoPct = 0,
    this.discount = 0,
    this.pointsUsed = 0,
    this.deliveryFee = 0,
    this.total = 0,
    this.pointsEarned = 0,
    this.approximate = false,
    this.openNow = true,
  });

  factory CartPreview.fromJson(dynamic json) {
    final j = _map(json);
    return CartPreview(
      type: _str(j['type']),
      lines: _list(j['lines']).map(PricedLine.fromJson).toList(),
      unavailable: _list(j['unavailable']).map((u) => Unavailable(_int(u['productId']), _str(u['reason']))).toList(),
      subtotal: _int(j['subtotal']),
      promoPct: _int(j['promoPct']),
      discount: _int(j['discount']),
      pointsUsed: _int(j['pointsUsed']),
      deliveryFee: _int(j['deliveryFee']),
      total: _int(j['total']),
      pointsEarned: _int(j['pointsEarned']),
      approximate: _bool(j['approximate']),
      openNow: _bool(j['openNow'], true),
    );
  }
}

class Courier {
  final String name;
  final String phone;
  const Courier(this.name, this.phone);
}

class Order {
  final int id;
  final int number;
  final String status; // new | preparing | ready | on_the_way | delivered | cancelled
  final String type; // normal | ts
  final String addressLabel;
  final String addressText;
  final String? deliveryDate; // ts: YYYY-MM-DD
  final bool asap;
  final String timeSlot;
  final String paymentMethod; // qpay | card | cash
  final String paymentStatus; // unpaid | paid | refunded
  final int paidAmount;
  final int subtotal;
  final String promoCode;
  final int promoPct;
  final int discount;
  final int pointsUsed;
  final int deliveryFee;
  final int total;
  final int refundAmount;
  final int dueAmount;
  final int pointsEarned;
  final String cancelReason;
  final String rejectReason;
  final String cancelledBy;
  final bool confirmed;
  final bool canCancel;
  final DateTime? createdAt;
  final List<PricedLine> items;
  final Courier? courier;

  const Order({
    required this.id,
    required this.number,
    required this.status,
    this.type = 'normal',
    this.addressLabel = '',
    this.addressText = '',
    this.deliveryDate,
    this.asap = true,
    this.timeSlot = '',
    this.paymentMethod = 'cash',
    this.paymentStatus = 'unpaid',
    this.paidAmount = 0,
    this.subtotal = 0,
    this.promoCode = '',
    this.promoPct = 0,
    this.discount = 0,
    this.pointsUsed = 0,
    this.deliveryFee = 0,
    this.total = 0,
    this.refundAmount = 0,
    this.dueAmount = 0,
    this.pointsEarned = 0,
    this.cancelReason = '',
    this.rejectReason = '',
    this.cancelledBy = '',
    this.confirmed = false,
    this.canCancel = false,
    this.createdAt,
    this.items = const [],
    this.courier,
  });

  bool get isTs => type == 'ts';
  bool get cancelled => status == 'cancelled';
  bool get delivered => status == 'delivered';
  bool get finished => cancelled || delivered;
  bool get awaitingQpay => paymentMethod == 'qpay' && paymentStatus == 'unpaid' && !cancelled;

  /// kg-ийн барааг жинлээгүй бол дүн ойролцоо
  bool get approximate => items.any((i) => i.unit == 'kg' && i.weighedKg == null);

  factory Order.fromJson(dynamic json) {
    final j = _map(json);
    final c = _map(j['courier']);
    return Order(
      id: _int(j['id']),
      number: _int(j['number']),
      status: _str(j['status']),
      type: _str(j['type']),
      addressLabel: _str(j['addressLabel']),
      addressText: _str(j['addressText']),
      deliveryDate: j['deliveryDate'] is String ? j['deliveryDate'] as String : null,
      asap: _bool(j['asap'], true),
      timeSlot: _str(j['timeSlot']),
      paymentMethod: _str(j['paymentMethod']),
      paymentStatus: _str(j['paymentStatus']),
      paidAmount: _int(j['paidAmount']),
      subtotal: _int(j['subtotal']),
      promoCode: _str(j['promoCode']),
      promoPct: _int(j['promoPct']),
      discount: _int(j['discount']),
      pointsUsed: _int(j['pointsUsed']),
      deliveryFee: _int(j['deliveryFee']),
      total: _int(j['total']),
      refundAmount: _int(j['refundAmount']),
      dueAmount: _int(j['dueAmount']),
      pointsEarned: _int(j['pointsEarned']),
      cancelReason: _str(j['cancelReason']),
      rejectReason: _str(j['rejectReason']),
      cancelledBy: _str(j['cancelledBy']),
      confirmed: j['confirmedAt'] != null,
      canCancel: _bool(j['canCancel']),
      createdAt: _date(j['createdAt']),
      items: _list(j['items']).map(PricedLine.fromJson).toList(),
      courier: c.isEmpty ? null : Courier(_str(c['name']), _str(c['phone'])),
    );
  }
}

/// POST /orders/:id/pay (mock: жишээ QR + банкны жагсаалт)
class Invoice {
  final bool mock;
  final String invoiceId;
  final int amount;
  final String qrText;
  final String mockPayPath;

  const Invoice({required this.invoiceId, required this.amount, this.mock = false, this.qrText = '', this.mockPayPath = ''});

  factory Invoice.fromJson(dynamic json) {
    final j = _map(json);
    return Invoice(
      mock: _bool(j['mock']),
      invoiceId: _str(j['invoiceId']),
      amount: _int(j['amount']),
      qrText: _str(j['qrText']),
      mockPayPath: _str(j['mockPayPath']),
    );
  }
}

class AppNotification {
  final int id;
  final String title;
  final String body;
  final bool read;
  final int? orderId;
  final DateTime? createdAt;

  const AppNotification({required this.id, required this.title, this.body = '', this.read = false, this.orderId, this.createdAt});

  factory AppNotification.fromJson(dynamic json) {
    final j = _map(json);
    return AppNotification(
      id: _int(j['id']),
      title: _str(j['title']),
      body: _str(j['body']),
      read: _bool(j['read']),
      orderId: _intOrNull(j['orderId']),
      createdAt: _date(j['createdAt']),
    );
  }
}

/// Хуудаслагдсан жагсаалт { items, pages }
List<Map<String, dynamic>> pageItems(dynamic data) => data is Map ? _list(data['items']) : _list(data);
