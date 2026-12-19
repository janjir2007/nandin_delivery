import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/order_widgets.dart';
import '../widgets/ui.dart';
import 'auth_screens.dart';
import 'cart_screen.dart';
import 'pay_screen.dart';
import 'shell.dart';

/// Явцын алхам (0–4). Цагаан сар: баталгаажсан шинэ захиалга = 1, бэлтгэж/бэлэн = 2.
int trackStep(Order o) {
  final st = statusIndex(o.status);
  if (!o.isTs) return st;
  if (st > 0) return st < 2 ? 2 : st;
  return o.confirmed ? 1 : 0;
}

String orderTitle(Order o) => o.isTs && o.confirmed && o.status == 'new' ? 'Захиалга баталгаажлаа' : statusTitles[o.status] ?? '';

/// Хүргэх хугацаа: Цагаан сар → өдөр, сонгосон цаг → цаг, хурдан → ~минут
String etaText(Order o) {
  if (o.isTs && o.deliveryDate != null) return tsDayLabel(o.deliveryDate!).split(', ').first;
  if (o.timeSlot.isNotEmpty) return '${slotDay(o.deliveryDate, DateTime.now())} ${o.timeSlot}'.trim();
  final i = statusIndex(o.status);
  return i >= 0 && i < 4 ? '~${const [45, 35, 25, 15][i]} мин' : '';
}

/// Захиалга таб: идэвхтэй ба өмнөх
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<Order>? _done;
  ApiException? _error;
  bool _wasVisible = false;

  Future<void> _load() async {
    final app = AppScope.read(context);
    if (!app.loggedIn) return;
    try {
      final results = await Future.wait([
        app.refreshActive(),
        app.api.get('/orders', query: {'scope': 'done', 'limit': '30'}),
      ]);
      if (!mounted) return;
      setState(() {
        _done = pageItems(results[1]).map(Order.fromJson).toList();
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final visible = app.tab == AppState.ordersTab;
    if (visible && !_wasVisible && app.loggedIn) scheduleMicrotask(_load);
    _wasVisible = visible;
    final title = Padding(
      padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 6, 18, 6),
      child: Semantics(header: true, child: Text('Захиалга', style: heading(28))),
    );
    if (!app.loggedIn) {
      return Material(
        color: C.bg,
        child: ListView(
          padding: EdgeInsets.only(bottom: tabBottomPad(context)),
          children: [
            title,
            EmptyState(
              art: 'pzp',
              title: 'Та нэвтрээгүй байна',
              text: 'Нэвтэрвэл захиалгаа эндээс хянана.',
              action: Btn('Нэвтрэх, бүртгүүлэх', onTap: () => startLogin(context)),
            ),
          ],
        ),
      );
    }
    final done = _done;
    final active = app.active;
    Widget body;
    if (done == null && _error != null) {
      body = ErrorView(error: _error!, onRetry: _load);
    } else if (done == null) {
      body = const Loading();
    } else if (active.isEmpty && done.isEmpty) {
      body = EmptyState(
        art: 'pzp',
        title: 'Захиалга алга байна',
        text: 'Эхний захиалгаа хийгээд эндээс хянаарай.',
        action: Btn(
          'Халуун хоол үзэх',
          expand: false,
          onTap: () {
            app.goTab(AppState.menuTab);
          },
        ),
      );
    } else {
      var i = 0;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, list) in [('Идэвхтэй', active), ('Өмнөх', done)])
            if (list.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Semantics(header: true, child: Text(label, style: heading(18))),
              ),
              for (final o in list) ...[Stagger(index: i++, child: _OrderCard(o)), const SizedBox(height: 12)],
            ],
        ],
      );
    }
    return Material(
      color: C.bg,
      child: RefreshIndicator(
        color: C.red,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: tabBottomPad(context)),
          children: [
            title,
            Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 0), child: body),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order o;
  const _OrderCard(this.o);

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: () => push<void>(context, TrackScreen(orderId: o.id)),
    label: 'Захиалга №${o.number}, ${statusLabels[o.status]}, ${money(o.total)}',
    child: Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('№${o.number}', style: const TextStyle(fontWeight: FontWeight.w700)),
              StatusPill(statusLabels[o.status] ?? o.status, ok: o.delivered),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(o.items.map((x) => x.productName).join(', '), style: muteS, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Money(o.total, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (!o.finished)
                Text(
                  etaText(o),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Захиалга хянах: газрын зураг (жишээ), явцын алхмууд, хүргэгч, дүн. 10 сек тутам шинэчилнэ.
class TrackScreen extends StatefulWidget {
  final int orderId;
  const TrackScreen({super.key, required this.orderId});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen> {
  Order? _order;
  ApiException? _error;
  Timer? _poll;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _poll = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_order != null && !_order!.finished) _load(quiet: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    final app = AppScope.read(context);
    if (!quiet) setState(() => _error = null);
    try {
      final o = Order.fromJson(await app.api.get('/orders/${widget.orderId}'));
      if (!mounted) return;
      final changed = _order != null && _order!.status != o.status;
      setState(() => _order = o);
      if (changed) unawaited(app.refreshActive());
    } on ApiException catch (e) {
      if (!mounted || quiet) return;
      setState(() => _error = e);
    }
  }

  void _cancelSheet() {
    var reason = -1;
    showSheet<void>(
      context,
      title: 'Захиалга цуцлах уу?',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RowsBox(
              children: [
                for (final (i, r) in cancelReasons.indexed)
                  RadioRow(label: r, selected: reason == i, last: i == cancelReasons.length - 1, onTap: () => set(() => reason = i), child: Text(r)),
              ],
            ),
            const SizedBox(height: 14),
            Btn(
              'Цуцлах',
              onTap: reason < 0
                  ? null
                  : () {
                      Navigator.of(ctx).pop();
                      _cancel(cancelReasons[reason]);
                    },
            ),
            GhostBtn('Үгүй, үлдээе', onTap: () => Navigator.of(ctx).pop()),
          ],
        ),
      ),
    );
  }

  Future<void> _cancel(String reason) async {
    final app = AppScope.read(context);
    setState(() => _busy = true);
    try {
      final o = Order.fromJson(await app.api.post('/orders/${widget.orderId}/cancel', {'reason': reason}));
      if (!mounted) return;
      setState(() => _order = o);
      unawaited(app.refreshActive());
      unawaited(app.refreshMe());
    } on ApiException catch (e) {
      app.showMessage(e.status == 409 ? 'Дэлгүүр бэлтгэж эхэлсэн тул цуцлах боломжгүй' : e.message);
      unawaited(_load(quiet: true));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _again() async {
    final app = AppScope.read(context);
    final o = _order;
    if (o == null) return;
    setState(() => _busy = true);
    try {
      final skipped = await CartScope.read(context).reorder(o);
      if (!mounted) return;
      if (skipped.isNotEmpty) app.showMessage(skipped.join(' '));
      final nav = Navigator.of(context, rootNavigator: true);
      nav.popUntil((r) => r.isFirst);
      app.goTab(AppState.homeTab);
      await nav.push(SlideRoute<void>(builder: (_) => const CartScreen(type: 'normal')));
    } on ApiException catch (e) {
      app.showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _home() {
    final app = AppScope.read(context);
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    app.goTab(AppState.homeTab);
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    if (o == null) {
      return Scaffold(
        backgroundColor: C.bg,
        body: Column(
          children: [
            const PageHeader('Захиалга'),
            Expanded(
              child: _error != null ? ErrorView(error: _error!, onRetry: _load) : const Loading(),
            ),
          ],
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: Scaffold(
        backgroundColor: C.bg,
        body: Column(
          children: [
            Expanded(
              child: o.cancelled
                  ? _cancelled(o)
                  // Буцах товч газрын зураг, агуулгын дээр тогтмол (demo fixBack)
                  : Stack(fit: StackFit.expand, children: [_live(o), const FixedBack()]),
            ),
            Foot(
              child: o.finished
                  ? Row(
                      children: [
                        Expanded(
                          child: Btn('Нүүр', kind: BtnKind.alt, onTap: _home),
                        ),
                        if (!o.isTs) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Btn('Дахин авах', busy: _busy, onTap: _again),
                          ),
                        ],
                      ],
                    )
                  : Btn('Өөр захиалга өгөх', icon: 'plus', kind: BtnKind.alt, onTap: _home),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cancelled(Order o) {
    final byStore = o.cancelledBy != 'customer';
    final why = (byStore && o.rejectReason.isNotEmpty ? o.rejectReason : o.cancelReason).toLowerCase();
    return Column(
      children: [
        PageHeader('Захиалга №${o.number}'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
            children: [
              Semantics(header: true, child: Text('Захиалга цуцлагдсан', style: heading(30))),
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                child: Text('${byStore ? 'Дэлгүүр цуцалсан' : 'Та цуцалсан'}${why.isNotEmpty ? ': $why' : ''}', style: mute),
              ),
              if (o.paymentStatus == 'refunded')
                Box(
                  color: C.okbg,
                  border: const Color(0xFFB9DCC8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Money(
                        o.refundAmount,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF10482D), height: 1.2),
                      ),
                      Text('${paymentLabels[o.paymentMethod]} руу буцаан олгоно', style: const TextStyle(color: Color(0xFF10482D))),
                    ],
                  ),
                )
              else
                const NoteBox(child: Text('Төлбөр аваагүй тул буцаах мөнгө байхгүй.')),
              if (o.pointsUsed > 0) ...[const SizedBox(height: 10), NoteBox(child: Text('${o.pointsUsed} оноо буцаж орсон'))],
              const SizedBox(height: 12),
              Box(child: ItemRows(o.items)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _live(Order o) {
    final step = trackStep(o);
    final steps = o.isTs
        ? const ['Захиалга өгсөн', 'Дэлгүүр баталгаажуулсан', 'Бэлтгэж байна', 'Хүргэлт замд явна', 'Хүргэгдсэн']
        : const ['Захиалга өгсөн', 'Жинлэж, бэлтгэж байна', 'Хүргэлтэд бэлэн', 'Хүргэлт замд явна', 'Хүргэгдсэн'];
    final idx = statusIndex(o.status);
    final top = MediaQuery.paddingOf(context).top;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: top),
              child: DeliveryMap(progress: const [0.0, 0.0, 0.0, .6, 1.0][idx.clamp(0, 4)], moving: o.status == 'on_the_way', idle: idx < 3),
            ),
          ],
        ),
        Transform.translate(
          offset: const Offset(0, -30),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
            decoration: const BoxDecoration(
              color: C.bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Захиалга №${o.number}', style: muteS),
                if (o.delivered)
                  Text('Сайхан хооллоорой!', style: heading(32))
                else if (o.isTs && o.deliveryDate != null) ...[
                  Text(tsDayLabel(o.deliveryDate!), style: heading(32)),
                  const Text('Энэ өдөр хүргэнэ', style: mute),
                ] else if (o.timeSlot.isNotEmpty) ...[
                  Text(o.timeSlot, style: heading(32)),
                  Text(
                    o.deliveryDate == null ? 'Сонгосон цагтаа хүргэнэ' : '${slotDay(o.deliveryDate, DateTime.now())}, сонгосон цагтаа хүргэнэ',
                    style: mute,
                  ),
                ] else
                  Semantics(
                    label: '${const [45, 35, 25, 15][idx.clamp(0, 3)]} минутын дараа',
                    child: ExcludeSemantics(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('${const [45, 35, 25, 15][idx.clamp(0, 3)]}', style: heading(46).copyWith(height: 1.05, fontFeatures: tabular)),
                          const SizedBox(width: 8),
                          const Text('минутын дараа', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                if (o.awaitingQpay) ...[
                  const SizedBox(height: 14),
                  Box(
                    color: C.note,
                    border: C.pink,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('QPay төлбөр хүлээгдэж байна', style: TextStyle(fontWeight: FontWeight.w700)),
                        const Text('Төлөгдсөний дараа дэлгүүр бэлтгэж эхэлнэ.', style: muteS),
                        const SizedBox(height: 10),
                        Btn(
                          'QPay-ээр төлөх',
                          icon: 'qr',
                          onTap: () => Navigator.of(context).pushReplacement(SlideRoute<void>(builder: (_) => PayScreen(order: o))),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _Steps(labels: steps, step: step),
                const SizedBox(height: 18),
                if (o.courier != null && (o.status == 'on_the_way' || o.status == 'ready')) ...[
                  Box(
                    child: Row(
                      children: [
                        Avatar(initials(o.courier!.name)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(o.courier!.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('Таны хүргэгч${o.courier!.phone.isNotEmpty ? ', ${formatPhone(o.courier!.phone)}' : ''}', style: muteS),
                            ],
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.center,
                          child: const AppIcon('bike', color: C.deep),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ItemRows(o.items),
                      SummaryRows.order(o),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(paymentLabels[o.paymentMethod] ?? o.paymentMethod, style: const TextStyle(fontSize: 14)),
                          Text(
                            paymentStateText(o),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: o.paymentStatus == 'paid' ? C.ok : (o.awaitingQpay ? C.red : C.mute),
                            ),
                          ),
                        ],
                      ),
                      if (o.items.any((x) => x.weighedKg != null))
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Дэлгүүр жинг баталгаажуулсан',
                            style: TextStyle(color: C.ok, fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 14, 0, 4),
                  child: Row(
                    children: [
                      const AppIcon('pin', size: 20, color: C.mute),
                      const SizedBox(width: 12),
                      Expanded(child: Text(o.addressText, style: muteS)),
                    ],
                  ),
                ),
                if (o.canCancel) GhostBtn('Захиалга цуцлах', onTap: _busy ? null : _cancelSheet),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// .steps: явцын алхмууд. Шинэ алхам идэвхжихэд дүрс нь "pop".
class _Steps extends StatelessWidget {
  final List<String> labels;
  final int step;
  const _Steps({required this.labels, required this.step});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < labels.length; i++)
        Semantics(
          label:
              '${labels[i]}${i < step
                  ? ', болсон'
                  : i == step
                  ? ', одоо'
                  : ''}',
          child: ExcludeSemantics(
            child: SizedBox(
              height: 46,
              child: Stack(
                children: [
                  if (i < labels.length - 1)
                    Positioned(left: 13.5, top: 34, height: 26, width: 3, child: ColoredBox(color: i < step ? C.red : C.stepOff)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Pop(
                          trigger: i == step ? step : null,
                          scale: 1.35,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: i == step ? C.hot : (i < step ? C.red : C.stepOff)),
                            alignment: Alignment.center,
                            child: i <= step ? AppIcon('check', size: 17, color: i == step ? C.ink : Colors.white) : null,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Text(
                            labels[i],
                            style: TextStyle(
                              color: i <= step ? C.ink : C.mute,
                              fontWeight: i == step ? FontWeight.w700 : (i < step ? FontWeight.w500 : FontWeight.w400),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// Хүргэлтийн жишээ маршрут (MAPS_MODE=mock). Хүргэгч замд явахад маркер маршрутын дагуу хөдөлнө.
class DeliveryMap extends StatefulWidget {
  final double progress;
  final bool moving;
  final bool idle;
  const DeliveryMap({super.key, required this.progress, this.moving = false, this.idle = false});

  @override
  State<DeliveryMap> createState() => _DeliveryMapState();
}

class _DeliveryMapState extends State<DeliveryMap> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 26));

  static const _pts = [Offset(60, 190), Offset(60, 120), Offset(190, 120), Offset(190, 62), Offset(322, 62)];
  static const _seg = [70.0, 130.0, 58.0, 132.0];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DeliveryMap old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.moving && !reduceMotion(context)) {
      if (!_c.isAnimating && _c.value == 0) _c.forward();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Offset _at(double t) {
    var d = t * 390;
    var i = 0;
    while (i < 3 && d > _seg[i]) {
      d -= _seg[i++];
    }
    final f = (d / _seg[i]).clamp(0.0, 1.0);
    return Offset.lerp(_pts[i], _pts[i + 1], f)!;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Хүргэлтийн жишээ маршрут',
      image: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final k = w / 390;
          return SizedBox(
            width: w,
            height: 326 * k,
            child: Stack(
              children: [
                Positioned.fill(child: SvgPicture.asset('assets/art/map.svg', fit: BoxFit.fill, excludeFromSemantics: true)),
                if (!widget.idle)
                  AnimatedBuilder(
                    animation: _c,
                    builder: (_, _) {
                      final t = widget.moving && !reduceMotion(context) ? .12 + .76 * _c.value : widget.progress;
                      final p = _at(t);
                      return Positioned(
                        left: p.dx * k - 23,
                        top: (p.dy + 64) * k - 23,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: C.hot,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          alignment: Alignment.center,
                          child: const AppIcon('bike', size: 24, color: C.ink),
                        ),
                      );
                    },
                  ),
                Positioned(
                  right: 14,
                  bottom: 40,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: const Text('Жишээ маршрут', style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
