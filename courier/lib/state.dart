import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'models.dart';

const sessionExpiredMessage = 'Нэвтрэлтийн хугацаа дууссан. Дахин нэвтэрнэ үү.';
const notCourierMessage = 'Энэ апп зөвхөн хүргэлтийн ажилтанд зориулагдсан.';

/// GET /orders?scope=… — available (бэлэн), mine (миний явагдаж буй), today (өнөөдөр хүргэсэн)
enum Scope { available, mine, today }

/// Нэг жагсаалтын төлөв
class OrderList {
  List<Order> items = const [];
  bool loading = false;
  bool loaded = false;

  /// Сүүлийн ачааллын алдаа (өмнөх өгөгдөл байвал хэвээр харуулна)
  ApiException? error;
}

/// Гадны апп нээх (утас, газрын зураг). Тестэд солино.
typedef Launcher = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Хүргэлтийн аппын нийтлэг төлөв: нэвтэрсэн ажилтан, захиалгын жагсаалтууд.
class CourierState extends ChangeNotifier {
  final ApiClient api;
  final Launcher launcher;

  /// Апп нээлттэй үед жагсаалтыг шинэчлэх давтамж (realtime 5-р алхамд)
  final Duration pollInterval;

  CourierState(this.api, {Launcher? launcher, this.pollInterval = const Duration(seconds: 15)}) : launcher = launcher ?? _launchExternal {
    api.onUnauthorized = _onUnauthorized;
  }

  Staff? staff;
  final lists = {for (final s in Scope.values) s: OrderList()};

  /// demo knav: Захиалга (бэлэн), Замд (миний хүргэлт), Түүх (өнөөдөр)
  static const jobsTab = 0, runTab = 1, earnTab = 2;
  int tab = jobsTab;

  /// "Замд" дээр харуулж буй захиалга (хэд хэдэн хүргэлттэй үед)
  int? runId;

  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  final navigatorKey = GlobalKey<NavigatorState>();

  /// Нэвтрэх, гарах бүрт нэмэгдэнэ: хуучин session-ий хариуг үл тооно
  int _session = 0;
  Timer? _poll;
  Future<void>? _startLoad;

  bool get loggedIn => api.hasToken;

  OrderList list(Scope s) => lists[s]!;

  /// Бэлэн захиалгууд: хэн ч аваагүй нь (өөрийн авсныг "Миний хүргэлт"-д харуулна)
  List<Order> get available => list(Scope.available).items.where((o) => o.courierId == null || o.courierId != staff?.id).toList();
  /// Замд явж буй нь эхэнд, дараа нь авсан (бэлэн) нь
  List<Order> get mine => [...list(Scope.mine).items.where((o) => o.onTheWay), ...list(Scope.mine).items.where((o) => !o.onTheWay)];
  List<Order> get today => list(Scope.today).items;

  /// "Замд" дэлгэцийн захиалга: сонгосон нь, эс бөгөөс эхнийх
  Order? get run {
    final list = mine;
    for (final o in list) {
      if (o.id == runId) return o;
    }
    return list.isEmpty ? null : list.first;
  }

  void showRun(int id) {
    runId = id;
    notifyListeners();
  }

  /// Өнөөдөр хаалган дээр авсан нийт дүн
  int get collectedToday => today.fold(0, (s, o) => s + o.collectedAmount);

  /// Апп асахад: хадгалсан token-г уншаад жагсаалтуудыг ард нь ачаална.
  Future<void> start() async {
    await api.loadToken();
    if (loggedIn) _startLoad = Future.wait([refreshMe(), refreshAll()]);
  }

  /// [start] + ачаалал дуустал хүлээнэ (тестэд)
  Future<void> init() async {
    await start();
    await _startLoad;
  }

  // ---------- Нэвтрэлт ----------

  /// Код + PIN. Серверийн алдааг (буруу PIN, хэт олон оролдлого) [ApiException]-ээр шиднэ.
  Future<void> login(String code, String pin) async {
    final data = await api.post('/login', {'code': code, 'pin': pin});
    final token = data is Map ? data['token'] : null;
    if (token is! String || token.isEmpty) throw const ApiException(badResponseMessage);
    final s = Staff.fromJson(data['staff']);
    // Дэлгүүрийн ажилтан энэ аппаар нэвтрэхгүй (token хадгалахгүй)
    if (!s.isCourier) throw const ApiException(notCourierMessage, status: 403);
    await api.setToken(token);
    _session++;
    staff = s;
    tab = jobsTab;
    runId = null;
    _clearLists();
    notifyListeners();
    unawaited(refreshAll());
  }

  Future<void> logout() async {
    stopPolling();
    await api.setToken(null);
    _signedOut();
  }

  void _onUnauthorized() {
    stopPolling();
    _signedOut();
    showMessage(sessionExpiredMessage);
  }

  void _signedOut() {
    _session++;
    staff = null;
    tab = jobsTab;
    runId = null;
    _clearLists();
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
    notifyListeners();
  }

  void _clearLists() {
    for (final s in Scope.values) {
      lists[s] = OrderList();
    }
  }

  Future<void> refreshMe() async {
    final session = _session;
    try {
      final me = Staff.fromJson(await api.get('/me'));
      if (session != _session) return;
      staff = me;
      notifyListeners();
    } on ApiException catch (_) {
      // Жагсаалтын алдаа дэлгэц дээр гарна
    }
  }

  // ---------- Жагсаалт ----------

  Future<void> refresh(Scope scope) async {
    if (!loggedIn) return;
    final session = _session;
    final l = list(scope);
    l.loading = true;
    notifyListeners();
    try {
      final items = listItems(await api.get('/orders', query: {'scope': scope.name})).map(Order.fromJson).toList();
      if (session != _session) return;
      l
        ..items = items
        ..loaded = true
        ..error = null;
    } on ApiException catch (e) {
      if (session != _session) return;
      l.error = e;
    } finally {
      if (session == _session) {
        l.loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshAll() => Future.wait(Scope.values.map(refresh));

  /// Апп нээлттэй (foreground) үед [pollInterval] тутам шинэчилнэ
  void startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(pollInterval, (_) {
      if (loggedIn) refreshAll();
    });
  }

  void stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  void goTab(int i) {
    if (tab == i) return;
    tab = i;
    notifyListeners();
  }

  // ---------- Үйлдэл ----------

  /// "Авч явах": бэлэн захиалгыг өөртөө аваад "Замд" руу шилжинэ (demo take). Амжилттай бол true.
  Future<bool> take(Order order) async {
    final ok = await _act(() => api.post('/orders/${order.id}/take'));
    if (ok) {
      runId = order.id;
      goTab(runTab);
    }
    return ok;
  }

  /// "Замд гарлаа" (ready → on_the_way), "Хүргэж өгсөн" (on_the_way → delivered)
  Future<bool> setStatus(Order order, String status) async {
    final ok = await _act(() => api.post('/orders/${order.id}/status', {'status': status}));
    if (ok && status == 'delivered') {
      // demo fin(): бэлэн захиалга байвал "Захиалга", үгүй бол "Түүх"
      runId = null;
      goTab(available.isNotEmpty ? jobsTab : earnTab);
      showMessage('Хүргэлт баталгаажлаа');
    }
    return ok;
  }

  /// Серверийн мессежийг харуулна. 409/404 (өөр ажилтан авсан, төлөв өөрчлөгдсөн) бол жагсаалтыг шинэчилнэ.
  Future<bool> _act(Future<dynamic> Function() call) async {
    try {
      await call();
      await refreshAll();
      return true;
    } on ApiException catch (e) {
      showMessage(e.message);
      if (e.status == 409 || e.status == 404) await refreshAll();
      return false;
    }
  }

  // ---------- Гадны апп ----------

  Future<void> open(Uri uri, String failMessage) async {
    if (!await launcher(uri)) showMessage(failMessage);
  }

  void showMessage(String text) {
    final m = messengerKey.currentState;
    if (m == null) return;
    m
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}

class CourierScope extends InheritedNotifier<CourierState> {
  const CourierScope({super.key, required CourierState super.notifier, required super.child});

  /// Өөрчлөлтийг сонсоно (дахин зурна)
  static CourierState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CourierScope>()!.notifier!;

  /// Сонсохгүйгээр уншина (товчны үйлдэл, initState)
  static CourierState read(BuildContext context) => context.getInheritedWidgetOfExactType<CourierScope>()!.notifier!;
}
