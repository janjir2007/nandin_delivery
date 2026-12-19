import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'labels.dart';
import 'models.dart';

/// Аппын нийтлэг төлөв: нэвтэрсэн захиалагч, каталог, хаяг, дуртай бараа, идэвхтэй захиалга.
class AppState extends ChangeNotifier {
  final ApiClient api;

  AppState(this.api) {
    api.onUnauthorized = _onUnauthorized;
  }

  Customer? customer;

  /// "Эхлээд цэс үзэх": нэвтрэлгүй үзэж байна
  bool guest = false;

  ShopSettings settings = const ShopSettings();
  List<Animal> animals = [];
  List<Product> products = [];
  bool catalogLoading = false;
  bool catalogLoaded = false;
  ApiException? catalogError;

  List<Address> addresses = [];
  Set<int> favorites = {};
  int unread = 0;
  List<Order> active = [];

  static const homeTab = 0, menuTab = 1, ordersTab = 2, meTab = 3;
  int tab = homeTab;

  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  final navigatorKey = GlobalKey<NavigatorState>();

  late final CartState cart = CartState(this);

  /// Нэвтрэх, гарах бүрт нэмэгдэнэ: хуучин session-ий хариуг үл тооно
  int _session = 0;

  bool get loggedIn => api.hasToken;
  bool get entered => loggedIn || guest;

  /// Шинэ дугаар: нэрээ оруулаагүй байна
  bool get needsName => loggedIn && customer != null && customer!.name.trim().isEmpty;

  Future<void>? _catalogLoad;
  Future<void>? _accountLoad;

  /// Апп асахад: хадгалсан token-г уншаад каталог, бүртгэлийг ард нь ачаална.
  Future<void> start() async {
    await api.loadToken();
    _catalogLoad = loadCatalog();
    if (loggedIn) _accountLoad = refreshAccount();
  }

  /// [start] + ачаалал дуустал хүлээнэ (тестэд)
  Future<void> init() async {
    await start();
    await _catalogLoad;
    await _accountLoad;
  }

  // ---------- Каталог ----------

  Future<void> loadCatalog() async {
    catalogLoading = true;
    catalogError = null;
    notifyListeners();
    try {
      final results = await Future.wait([api.get('/settings'), api.get('/animals'), api.get('/products')]);
      settings = ShopSettings.fromJson(results[0]);
      cart._checkTsDay();
      animals = pageItems(results[1]).map(Animal.fromJson).toList();
      products = pageItems(results[2]).map(Product.fromJson).toList();
      catalogLoaded = true;
    } on ApiException catch (e) {
      catalogError = e;
    } finally {
      catalogLoading = false;
      notifyListeners();
    }
  }

  /// Ажлын цаг (нээлттэй эсэх) сагсанд орох бүрт шинэчлэгдэнэ
  Future<void> refreshSettings() async {
    try {
      settings = ShopSettings.fromJson(await api.get('/settings'));
      cart._checkTsDay();
      notifyListeners();
    } on ApiException catch (_) {
      // Хуучин утгаараа үлдэнэ
    }
  }

  Product? product(int id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Product> inCategory(String key) => products.where((p) => p.category == key).toList();

  // ---------- Бүртгэл ----------

  Future<void> refreshAccount() async {
    await Future.wait([refreshMe(), refreshAddresses(), refreshFavorites(), refreshUnread(), refreshActive()]);
  }

  Future<T?> _guard<T>(Future<T> Function() load) async {
    if (!loggedIn) return null;
    final session = _session;
    try {
      final value = await load();
      return session == _session ? value : null;
    } on ApiException catch (_) {
      return null;
    }
  }

  Future<void> refreshMe() async {
    final me = await _guard(() async => Customer.fromJson(await api.get('/me')));
    if (me == null) return;
    customer = me;
    notifyListeners();
  }

  Future<void> refreshAddresses() async {
    final list = await _guard(() async => pageItems(await api.get('/addresses')).map(Address.fromJson).toList());
    if (list == null) return;
    addresses = list;
    notifyListeners();
  }

  Future<void> refreshFavorites() async {
    final ids = await _guard(() async => pageItems(await api.get('/favorites')).map((p) => Product.fromJson(p).id).toSet());
    if (ids == null) return;
    favorites = ids;
    notifyListeners();
  }

  Future<void> refreshUnread() async {
    final n = await _guard(() async {
      final data = await api.get('/notifications', query: {'limit': '1'});
      return data is Map && data['unread'] is int ? data['unread'] as int : 0;
    });
    if (n == null) return;
    unread = n;
    notifyListeners();
  }

  Future<void> refreshActive() async {
    final list = await _guard(
      () async => pageItems(await api.get('/orders', query: {'scope': 'active', 'limit': '20'})).map(Order.fromJson).toList(),
    );
    if (list == null) return;
    active = list;
    notifyListeners();
  }

  /// 1) Утсанд код илгээнэ. Mock бол true (апп "Демо код" гэж харуулна).
  Future<bool> sendCode(String phone) async {
    final data = await api.post('/auth/send-code', {'phone': phone});
    return data is Map && data['mock'] == true;
  }

  /// 2) Код шалгана. Шинэ (нэргүй) захиалагч бол true.
  Future<bool> verify(String phone, String code) async {
    final data = await api.post('/auth/verify', {'phone': phone, 'code': code});
    final token = data is Map ? data['token'] : null;
    if (token is! String || token.isEmpty) throw const ApiException(badResponseMessage);
    await api.setToken(token);
    _session++;
    customer = Customer.fromJson(data['customer']);
    guest = false;
    addresses = [];
    favorites = {};
    notifyListeners();
    final isNew = data['isNew'] == true;
    unawaited(refreshAccount());
    return isNew;
  }

  Future<void> saveName(String name) async {
    customer = Customer.fromJson(await api.put('/me', {'name': name}));
    notifyListeners();
  }

  Future<Address> addAddress({required String label, required String text, String note = ''}) async {
    final a = Address.fromJson(await api.post('/addresses', {'label': label, 'text': text, 'note': note}));
    addresses = [...addresses, a];
    cart.addressId = a.id;
    notifyListeners();
    return a;
  }

  Future<void> deleteAddress(Address a) async {
    await api.delete('/addresses/${a.id}');
    addresses = addresses.where((x) => x.id != a.id).toList();
    if (cart.addressId == a.id) cart.addressId = null;
    notifyListeners();
  }

  /// Дуртай бараа: шууд солиод, алдаа гарвал буцаана
  Future<void> toggleFavorite(Product p) async {
    final on = !favorites.contains(p.id);
    favorites = on ? {...favorites, p.id} : ({...favorites}..remove(p.id));
    notifyListeners();
    try {
      if (on) {
        await api.put('/favorites/${p.id}');
      } else {
        await api.delete('/favorites/${p.id}');
      }
      showMessage(on ? 'Дуртай бараанд нэмлээ' : 'Дуртай бараанаас хаслаа');
    } on ApiException catch (e) {
      favorites = on ? ({...favorites}..remove(p.id)) : {...favorites, p.id};
      notifyListeners();
      showMessage(e.message);
    }
  }

  Future<void> markNotificationsRead() async {
    if (unread == 0) return;
    unread = 0;
    notifyListeners();
    await _guard(() => api.post('/notifications/read-all'));
  }

  void browseAsGuest() {
    guest = true;
    notifyListeners();
  }

  Future<void> logout() async {
    await api.setToken(null);
    _clear();
  }

  void _clear() {
    _session++;
    customer = null;
    guest = false;
    addresses = [];
    favorites = {};
    unread = 0;
    active = [];
    tab = homeTab;
    cart.resetCheckout();
    notifyListeners();
  }

  void _onUnauthorized() {
    _clear();
    showMessage(sessionExpiredMessage);
  }

  void goTab(int index) {
    if (tab != index) {
      tab = index;
      notifyListeners();
    }
  }

  void showMessage(String text) {
    final messenger = messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(milliseconds: 2600)));
  }

  @override
  void dispose() {
    cart.dispose();
    super.dispose();
  }
}

// ---------- Сагс ----------

/// Нэг төрлийн сагс (энгийн, Цагаан сар). Үнийг серверийн /cart/preview-оос л авна.
class CartBag {
  final String type;
  List<CartLine> lines = [];
  CartPreview? preview;
  ApiException? error;
  bool loading = false;
  int _seq = 0;
  Timer? _debounce;

  CartBag(this.type);

  bool get isEmpty => lines.isEmpty;
  int get count => lines.length;

  /// Мөр бүрийн серверийн үнэ. Зарагдахгүй (unavailable) мөрөнд null.
  List<PricedLine?> get priced {
    final p = preview;
    if (p == null) return List.filled(lines.length, null);
    final out = <PricedLine?>[];
    final bad = p.unavailable.map((u) => u.productId).toSet();
    var i = 0;
    for (final l in lines) {
      if (bad.contains(l.product.id) || i >= p.lines.length) {
        out.add(null);
      } else {
        out.add(p.lines[i++]);
      }
    }
    return out;
  }

  String? unavailableReason(CartLine l) {
    for (final u in preview?.unavailable ?? const <Unavailable>[]) {
      if (u.productId == l.product.id) return u.reason;
    }
    return null;
  }

  bool get hasUnavailable => preview?.unavailable.isNotEmpty ?? false;
}

class CartState extends ChangeNotifier {
  final AppState app;
  CartState(this.app);

  final normal = CartBag('normal');
  final ts = CartBag('ts');

  CartBag bag(String type) => type == 'ts' ? ts : normal;

  String? promo;
  bool usePoints = false;
  String payment = 'qpay';
  int? addressId;

  /// Хүргэх цаг. Анхдагч утгагүй: захиалагч заавал сонгоно (demo noT).
  DeliverySlot? slot;

  /// Цагаан сар: хүргэх өдөр (yyyy-MM-dd)
  String? tsDay;
  String note = '';

  /// Сагс руу нэмэх бүрт нэмэгдэнэ (сагсны товч "pop")
  final pulse = ValueNotifier<int>(0);

  static const debounce = Duration(milliseconds: 250);

  Address? get address {
    final list = app.addresses;
    if (list.isEmpty) return null;
    return list.firstWhere((a) => a.id == addressId, orElse: () => list.first);
  }

  /// Барааны сагсанд байгаа хэмжээ (карт дээрх тэмдэг): piece → ширхэг, бусад → мөрийн тоо
  num inCart(Product p) {
    final lines = bag(p.isTs ? 'ts' : 'normal').lines.where((l) => l.product.id == p.id);
    if (p.unit == 'piece') return lines.fold<int>(0, (t, l) => t + l.quantity);
    return lines.length;
  }

  void add(CartLine line) {
    final b = bag(line.product.isTs ? 'ts' : 'normal');
    final i = b.lines.indexWhere((l) => l.key == line.key);
    if (i < 0) {
      b.lines = [...b.lines, line];
    } else {
      final old = b.lines[i];
      final merged = switch (line.product.unit) {
        'piece' => old.copyWith(quantity: (old.quantity + line.quantity).clamp(1, 20)),
        'kg' => old.copyWith(kg: ((old.kg + line.kg) * 10).round().clamp(5, 50) / 10),
        _ => old.copyWith(kg: (_packKg(b, i) + _lineKg(line)).toDouble(), clearPack: true),
      };
      b.lines = [...b.lines]..[i] = merged;
    }
    pulse.value++;
    _changed(b);
  }

  int _lineKg(CartLine l) {
    if (l.packs != null) return l.packs!.entries.fold(0, (t, e) => t + e.key * e.value);
    return l.kg.round();
  }

  /// pack мөрийн одоогийн нийт кг: серверийн тооцсоноор, эс бөгөөс апп талын утгаар
  int _packKg(CartBag b, int i) {
    final priced = b.priced;
    final p = i < priced.length ? priced[i] : null;
    if (p != null) return p.quantity.round();
    return b.lines[i].pieces != null ? 1 : _lineKg(b.lines[i]);
  }

  /// Сагсанд ± дарах: ширхэг ±1, кг ±0.5, уут ±1 кг. Доод хэмжээнээс бага болбол мөр хасагдана.
  /// Хасагдсан барааны нэрийг буцаана.
  String? change(String type, int index, int dir) {
    final b = bag(type);
    if (index < 0 || index >= b.lines.length) return null;
    final l = b.lines[index];
    CartLine? next;
    switch (l.product.unit) {
      case 'piece':
        final q = l.quantity + dir;
        next = q < 1 ? null : l.copyWith(quantity: q.clamp(1, 20));
      case 'kg':
        if (dir < 0 && l.kg > .5) {
          next = l.copyWith(kg: ((l.kg - .5) * 10).round().clamp(5, 50) / 10);
        } else if (dir < 0) {
          next = null;
        } else {
          next = l.copyWith(kg: ((l.kg + .5) * 10).round().clamp(5, 50) / 10);
        }
      default:
        final kg = _packKg(b, index) + dir;
        next = kg < 1 ? null : l.copyWith(kg: kg.clamp(1, 200).toDouble(), clearPack: true);
    }
    b.lines = [...b.lines];
    if (next == null) {
      b.lines.removeAt(index);
    } else {
      b.lines[index] = next;
    }
    _changed(b);
    return next == null ? l.product.name : null;
  }

  void dropUnavailable(String type) {
    final b = bag(type);
    final bad = b.preview?.unavailable.map((u) => u.productId).toSet() ?? {};
    b.lines = b.lines.where((l) => !bad.contains(l.product.id)).toList();
    _changed(b);
  }

  void clear(String type) {
    final b = bag(type);
    b.lines = [];
    b.preview = null;
    b.error = null;
    notifyListeners();
  }

  /// Гарах үед: сонголтуудыг цэвэрлэнэ (сагс хэвээр)
  void resetCheckout() {
    promo = null;
    usePoints = false;
    addressId = null;
    note = '';
    for (final b in [normal, ts]) {
      if (b.lines.isNotEmpty) refresh(b.type, now: true);
    }
  }

  void _changed(CartBag b) {
    notifyListeners();
    refresh(b.type);
  }

  Map<String, dynamic> _body(String type, {String? promoCode}) {
    final b = bag(type);
    final code = promoCode ?? promo;
    return {'type': type, 'items': b.lines.map((l) => l.toJson()).toList(), 'promoCode': ?code, if (usePoints && app.loggedIn) 'usePoints': true};
  }

  /// Үнийг дахин тооцуулна (debounce). [now] бол шууд.
  void refresh(String type, {bool now = false}) {
    final b = bag(type);
    b._debounce?.cancel();
    if (b.lines.isEmpty) {
      b.preview = null;
      b.error = null;
      b.loading = false;
      notifyListeners();
      return;
    }
    b.loading = true;
    if (now) {
      unawaited(_preview(b));
    } else {
      b._debounce = Timer(debounce, () => unawaited(_preview(b)));
    }
  }

  Future<void> _preview(CartBag b) async {
    final seq = ++b._seq;
    b.loading = true;
    notifyListeners();
    try {
      final p = CartPreview.fromJson(await app.api.post('/cart/preview', _body(b.type)));
      if (seq != b._seq) return;
      b.preview = p;
      b.error = null;
    } on ApiException catch (e) {
      if (seq != b._seq) return;
      // Урамшууллын код хүчингүй болсон бол хасаад дахин тооцно
      if (promo != null && e.status == 400 && e.message.contains('Урамшууллын')) {
        promo = null;
        app.showMessage(e.message);
        return _preview(b);
      }
      b.error = e;
    } finally {
      if (seq == b._seq) {
        b.loading = false;
        notifyListeners();
      }
    }
  }

  /// Бараа сагслахаас өмнөх үнэ (барааны хуудас, Цагаан сарын багц). Урамшуулал, оноогүй.
  Future<CartPreview> quote(String type, List<CartLine> lines) async =>
      CartPreview.fromJson(await app.api.post('/cart/preview', {'type': type, 'items': lines.map((l) => l.toJson()).toList()}));

  /// Урамшууллын код шалгана. Алдаа бол мессежийг буцаана.
  Future<String?> applyPromo(String type, String code) async {
    final c = code.trim().toUpperCase();
    if (c.isEmpty) return 'Кодоо оруулна уу';
    final b = bag(type);
    try {
      final p = CartPreview.fromJson(await app.api.post('/cart/preview', _body(type, promoCode: c)));
      promo = c;
      b.preview = p;
      b.error = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      if (e.status == 400) return e.message.contains('Урамшууллын') ? 'Ийм код олдсонгүй' : e.message;
      return e.message;
    }
  }

  void removePromo(String type) {
    promo = null;
    refresh(type, now: true);
  }

  void togglePoints(String type) {
    usePoints = !usePoints;
    refresh(type, now: true);
  }

  void setPayment(String method) {
    payment = method;
    notifyListeners();
  }

  void setAddress(int id) {
    addressId = id;
    notifyListeners();
  }

  void setSlot(DeliverySlot s) {
    slot = s;
    notifyListeners();
  }

  /// Сонгосон цаг одоо ч хүчинтэй бол түүнийг, үгүй бол null (дахин сонгуулна):
  /// "Аль болох хурдан" дэлгүүр хаагдсан бол, товлосон цаг серверийн жагсаалтаас гарсан (өнгөрсөн) бол хүчингүй.
  DeliverySlot? get validSlot {
    final s = slot;
    if (s == null) return null;
    final settings = app.settings;
    if (s.asap) return settings.openNow ? s : null;
    return settings.slotDays.any((d) => d.date == s.date && d.times.contains(s.time)) ? s : null;
  }

  /// Сонгосон өдөр админы шинэ мужаас гадуур болсон бол дахин сонгуулна
  void _checkTsDay() {
    if (tsDay != null && !tsDays(app.settings, DateTime.now()).contains(tsDay)) tsDay = null;
  }

  void setTsDay(String day) {
    tsDay = day;
    notifyListeners();
  }

  /// Захиалга үүсгэнэ. Сагс, урамшуулал, оноог цэвэрлэнэ.
  Future<Order> place(String type) async {
    final b = bag(type);
    final a = address;
    if (a == null) throw const ApiException('Хаягаа сонгоно уу.');
    final when = validSlot;
    if (type != 'ts' && when == null) throw const ApiException('Хүргэх цагаа сонгоно уу.');
    final body = {
      ..._body(type),
      'addressId': a.id,
      'paymentMethod': payment,
      if (type == 'ts') 'deliveryDate': tsDay,
      if (type != 'ts' && when!.asap) 'asap': true,
      if (type != 'ts' && !when!.asap) ...{'deliveryDate': when.date, 'timeSlot': when.time},
      if (note.trim().isNotEmpty) 'note': note.trim(),
    };
    final order = Order.fromJson(await app.api.post('/orders', body));
    b.lines = [];
    b.preview = null;
    b.error = null;
    promo = null;
    usePoints = false;
    note = '';
    if (type == 'ts') tsDay = null;
    if (type != 'ts') slot = null;
    notifyListeners();
    unawaited(app.refreshMe());
    unawaited(app.refreshActive());
    return order;
  }

  /// Хуучин захиалгыг энгийн сагсанд нэмнэ. Олдоогүй барааны шалтгааныг буцаана.
  Future<List<String>> reorder(Order order) async {
    final data = await app.api.post('/orders/${order.id}/reorder');
    final skipped = <String>[];
    if (data is Map) {
      for (final s in (data['skipped'] is List ? data['skipped'] as List : const [])) {
        if (s is Map && s['reason'] is String) skipped.add(s['reason'] as String);
      }
      for (final it in (data['items'] is List ? data['items'] as List : const [])) {
        if (it is! Map) continue;
        final p = app.product(it['productId'] is int ? it['productId'] as int : -1);
        if (p == null) {
          skipped.add('Бараа олдсонгүй.');
          continue;
        }
        final options = (it['options'] is List ? it['options'] as List : const []).whereType<int>().toList();
        final packs = it['packs'] is Map
            ? {
                for (final e in (it['packs'] as Map).entries)
                  if (int.tryParse('${e.key}') != null && e.value is int && e.value as int > 0) int.parse('${e.key}'): e.value as int,
              }
            : null;
        add(
          CartLine(
            product: p,
            options: options,
            quantity: it['quantity'] is int ? it['quantity'] as int : 1,
            kg: it['kg'] is num ? (it['kg'] as num).toDouble() : 1,
            packs: packs,
          ),
        );
      }
    }
    return skipped;
  }

  @override
  void dispose() {
    normal._debounce?.cancel();
    ts._debounce?.cancel();
    pulse.dispose();
    super.dispose();
  }
}

/// Сагсанд сонгосон хүргэх цаг: "Аль болох хурдан" ([date] null) эсвэл өдөр + 1 цагийн завсар
class DeliverySlot {
  final String? date; // yyyy-MM-dd
  final String time; // "18:00–19:00"
  final String day; // Өнөөдөр | Маргааш

  const DeliverySlot.asap() : date = null, time = '', day = '';
  const DeliverySlot(this.date, this.time, this.day);

  bool get asap => date == null;

  /// Сагсанд: "Аль болох хурдан", "Өнөөдөр 18:00–19:00"
  String get label => asap ? asapLabel : '$day $time';

  @override
  bool operator ==(Object other) => other is DeliverySlot && other.date == date && other.time == time;

  @override
  int get hashCode => Object.hash(date, time);
}

/// Цагаан сарын хүргэх өдрүүд: тохиргооны tsFrom–tsTo (админ тохируулна) дотроос маргаашаас хойших нь.
/// Тохируулаагүй эсвэл хугацаа нь өнгөрсөн бол хоосон (урьдчилсан захиалга авахгүй).
List<String> tsDays(ShopSettings s, DateTime now) {
  final from = s.tsFrom == null ? null : DateTime.tryParse(s.tsFrom!);
  final to = s.tsTo == null ? null : DateTime.tryParse(s.tsTo!);
  if (from == null || to == null) return const [];
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final days = <String>[];
  // Сервер 90 хоногоос урт мужийг зөвшөөрөхгүй; энд ч хязгаарлана
  for (
    var d = from.isBefore(tomorrow) ? tomorrow : DateTime(from.year, from.month, from.day);
    !d.isAfter(to) && days.length < 90;
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    days.add(isoDate(d));
  }
  return days;
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState super.notifier, required super.child});

  /// Өөрчлөлтийг сонсоно (дахин зурна)
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Сонсохгүйгээр уншина (товчны үйлдэл, initState)
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

class CartScope extends InheritedNotifier<CartState> {
  const CartScope({super.key, required CartState super.notifier, required super.child});

  static CartState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CartScope>()!.notifier!;
  static CartState read(BuildContext context) => context.getInheritedWidgetOfExactType<CartScope>()!.notifier!;
}
