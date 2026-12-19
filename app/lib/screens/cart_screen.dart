import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/art.dart';
import '../widgets/calendar.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/order_widgets.dart';
import '../widgets/ui.dart';
import 'auth_screens.dart';
import 'home_screen.dart';
import 'order_screens.dart';
import 'pay_screen.dart';

/// Сагс. [type]: normal (энгийн) эсвэл ts (Цагаан сарын урьдчилсан захиалга — өдөр сонгоно).
/// Мөр бүрийн үнэ, хөнгөлөлт, нийт дүнг серверийн /cart/preview-оос л харуулна.
class CartScreen extends StatefulWidget {
  final String type;
  const CartScreen({super.key, required this.type});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _note = TextEditingController();
  final _noteFocus = FocusNode();
  final _promo = TextEditingController();
  String? _promoError;
  bool _promoBusy = false;
  bool _busy = false;

  bool get _ts => widget.type == 'ts';

  @override
  void initState() {
    super.initState();
    _noteFocus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = AppScope.read(context);
      final cart = CartScope.read(context);
      _note.text = cart.note;
      app.refreshSettings();
      cart.refresh(widget.type, now: true);
    });
  }

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    _promo.dispose();
    super.dispose();
  }

  Future<void> _applyPromo() async {
    setState(() {
      _promoBusy = true;
      _promoError = null;
    });
    final err = await CartScope.read(context).applyPromo(widget.type, _promo.text);
    if (!mounted) return;
    setState(() {
      _promoBusy = false;
      _promoError = err;
    });
    if (err == null) _promo.clear();
  }

  void _addressSheet() {
    final app = AppScope.read(context);
    if (app.addresses.isEmpty) {
      push<void>(context, const AddressFormScreen());
      return;
    }
    showSheet<void>(
      context,
      title: 'Хаана хүргэх вэ?',
      builder: (ctx) {
        final cart = CartScope.of(ctx);
        final list = AppScope.of(ctx).addresses;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RowsBox(
              children: [
                for (final (i, a) in list.indexed)
                  RadioRow(
                    label: '${a.label}, ${a.text}',
                    selected: cart.address?.id == a.id,
                    last: i == list.length - 1,
                    onTap: () {
                      cart.setAddress(a.id);
                      Navigator.of(ctx).pop();
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.label, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.25)),
                        Text(a.text, style: muteS),
                      ],
                    ),
                  ),
              ],
            ),
            GhostBtn(
              'Шинэ хаяг нэмэх',
              onTap: () {
                Navigator.of(ctx).pop();
                push<void>(context, const AddressFormScreen());
              },
            ),
          ],
        );
      },
    );
  }

  /// "Хэзээ хүргэх вэ?": Аль болох хурдан (хаалттай үед идэвхгүй), Өнөөдөр, Маргааш — цагууд серверийн slotDays-аас
  void _timeSheet() {
    unawaited(AppScope.read(context).refreshSettings());
    showSheet<void>(
      context,
      title: 'Хэзээ хүргэх вэ?',
      builder: (ctx) {
        final s = AppScope.of(ctx).settings;
        final cart = CartScope.of(ctx);
        final chosen = cart.validSlot;
        void pick(DeliverySlot v) {
          cart.setSlot(v);
          Navigator.of(ctx).pop();
        }

        final asapOn = chosen?.asap ?? false;
        final days = s.slotDays.where((d) => d.times.isNotEmpty).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              inMutuallyExclusiveGroup: true,
              checked: asapOn,
              child: Pressable(
                key: const Key('asap'),
                onTap: s.openNow ? () => pick(const DeliverySlot.asap()) : null,
                label: s.openNow ? '$asapLabel, ~45 мин' : '$asapLabel, одоо хаалттай',
                selected: asapOn,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 58),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: C.line, width: 1.5),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(text: asapLabel),
                              TextSpan(
                                text: s.openNow ? ' · ~45 мин' : ' · одоо хаалттай',
                                style: const TextStyle(color: C.mute, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      RadioDot(selected: asapOn),
                    ],
                  ),
                ),
              ),
            ),
            for (final d in days) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 16, 0, 8),
                child: Semantics(
                  header: true,
                  child: Text(d.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 48),
                children: [
                  for (final t in d.times)
                    _SlotButton(
                      key: ValueKey('slot-${d.date}-$t'),
                      text: t,
                      label: '${d.label} $t',
                      selected: chosen != null && chosen.date == d.date && chosen.time == t,
                      onTap: () => pick(DeliverySlot(d.date, t, d.label)),
                    ),
                ],
              ),
            ],
            if (days.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text('Одоогоор товлох цаг алга. Түр хүлээгээд дахин оролдоно уу.', style: mute),
              ),
          ],
        );
      },
    );
  }

  /// "Аль өдөр хүргэх вэ?": сарын хуанли (tsFrom–tsTo, маргаашаас хойш)
  void _daySheet() {
    showSheet<void>(
      context,
      title: 'Аль өдөр хүргэх вэ?',
      builder: (ctx) {
        final cart = CartScope.of(ctx);
        final days = tsDays(AppScope.of(ctx).settings, DateTime.now());
        if (days.isEmpty) return const Text('Цагаан сарын урьдчилсан захиалга одоогоор авахгүй байна.', style: mute);
        return TsCalendar(
          days: days,
          selected: cart.tsDay,
          onPick: (d) {
            cart.setTsDay(d);
            Navigator.of(ctx).pop();
          },
        );
      },
    );
  }

  void _paySheet() {
    showSheet<void>(
      context,
      title: 'Төлбөрийн хэлбэр',
      builder: (ctx) {
        final cart = CartScope.of(ctx);
        return RowsBox(
          children: [
            for (final (i, m) in paymentMethods.indexed)
              RadioRow(
                label: paymentLabels[m]!,
                selected: cart.payment == m,
                last: i == paymentMethods.length - 1,
                onTap: () {
                  cart.setPayment(m);
                  Navigator.of(ctx).pop();
                },
                child: Row(
                  children: [
                    AppIcon(paymentIcons[m]!),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(paymentLabels[m]!),
                          if (m != 'qpay') const Text('Хүргэлтийн үед төлнө', style: muteS),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _order() async {
    final app = AppScope.read(context);
    final cart = CartScope.read(context);
    if (!app.loggedIn) {
      startLogin(context);
      return;
    }
    if (cart.address == null) return _addressSheet();
    if (_ts && cart.tsDay == null) return _daySheet();
    if (!_ts && cart.validSlot == null) return _timeSheet();
    setState(() => _busy = true);
    try {
      cart.note = _note.text;
      final order = await cart.place(widget.type);
      if (!mounted) return;
      final nav = Navigator.of(context, rootNavigator: true);
      nav.popUntil((r) => r.isFirst);
      app.goTab(AppState.homeTab);
      app.showMessage('Захиалга өгөгдлөө');
      if (order.paymentMethod == 'qpay') {
        await nav.push(SlideRoute<void>(builder: (_) => PayScreen(order: order)));
      } else {
        await nav.push(SlideRoute<void>(builder: (_) => TrackScreen(orderId: order.id)));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      app.showMessage(e.message);
      cart.refresh(widget.type, now: true);
      if (e.status == 409 || e.status == 400) unawaited(app.refreshSettings());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cart = CartScope.of(context);
    final b = cart.bag(widget.type);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: Scaffold(
        backgroundColor: C.bg,
        body: Column(
          children: [
            PageHeader(_ts ? 'Цагаан сарын захиалга' : 'Сагс'),
            if (b.isEmpty)
              Expanded(
                child: SingleChildScrollView(
                  child: EmptyState(
                    art: 'fbuuz',
                    title: 'Сагс хоосон байна',
                    action: Btn(
                      'Цэс үзэх',
                      expand: false,
                      onTap: () {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        app.goTab(AppState.menuTab);
                      },
                    ),
                  ),
                ),
              )
            else ...[
              Expanded(child: _body(app, cart, b)),
              Foot(child: _foot(app, cart, b)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _body(AppState app, CartState cart, CartBag b) {
    final priced = b.priced;
    final p = b.preview;
    final slot = cart.validSlot;
    final mixed = b.lines.any((l) => l.product.category == 'hot') && b.lines.any((l) => l.product.category != 'hot');
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      children: [
        for (final (i, l) in b.lines.indexed)
          Stagger(
            index: i,
            child: _CartLineRow(type: widget.type, index: i, line: l, priced: priced[i], bag: b),
          ),
        if (!_ts && !app.settings.openNow) ShutNotice(settings: app.settings, margin: const EdgeInsets.only(top: 18)),
        const SizedBox(height: 18),
        RowsBox(
          children: [
            if (app.loggedIn)
              cart.address == null
                  ? PkRow(icon: 'pin', title: 'Хаана хүргэх вэ?', subtitle: 'Хаягаа сонгоно уу', need: true, onTap: _addressSheet)
                  : PkRow(icon: 'pin', title: cart.address!.label, subtitle: cart.address!.text, onTap: _addressSheet),
            if (_ts)
              cart.tsDay == null
                  ? PkRow(icon: 'clock', title: 'Аль өдөр хүргэх вэ?', subtitle: 'Өдрөө сонгоно уу', need: true, onTap: _daySheet)
                  : PkRow(icon: 'clock', title: tsDayLabel(cart.tsDay!), subtitle: 'Хүргэх өдөр', onTap: _daySheet)
            else
              slot == null
                  ? PkRow(icon: 'clock', title: 'Хүргэх цаг', subtitle: 'Цагаа сонгоно уу', need: true, onTap: _timeSheet)
                  : PkRow(icon: 'clock', title: slot.label, subtitle: 'Хүргэх цаг · солих бол дарна уу', onTap: _timeSheet),
            PkRow(
              icon: paymentIcons[cart.payment]!,
              title: paymentLabels[cart.payment]!,
              subtitle: cart.payment == 'qpay' ? null : 'Хүргэлтийн үед төлнө',
              onTap: _paySheet,
              last: true,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _NoteField(controller: _note, focus: _noteFocus, onChanged: (v) => cart.note = v),
        const SizedBox(height: 12),
        _promoField(cart),
        if (app.loggedIn && (app.customer?.points ?? 0) > 0)
          Container(
            constraints: const BoxConstraints(minHeight: 60),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Оноо ашиглах', style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('${points(app.customer!.points)} оноотой', style: muteS),
                    ],
                  ),
                ),
                AppSwitch(value: cart.usePoints, label: 'Оноо ашиглах', onChanged: () => cart.togglePoints(widget.type)),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: p != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedOpacity(opacity: b.loading ? .55 : 1, duration: const Duration(milliseconds: 150), child: SummaryRows.preview(p)),
                    if (mixed)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Халуун, хүйтэн барааг тусдаа уутанд хийж хамт авчирна.', style: muteS),
                      ),
                  ],
                )
              : b.error != null
              ? _PreviewError(error: b.error!, onRetry: () => cart.refresh(widget.type, now: true))
              : const Loading(),
        ),
        if (p != null && b.error != null) _PreviewError(error: b.error!, onRetry: () => cart.refresh(widget.type, now: true)),
      ],
    );
  }

  Widget _promoField(CartState cart) {
    final p = cart.bag(widget.type).preview;
    if (cart.promo != null) {
      return Box(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${cart.promo}${(p?.promoPct ?? 0) > 0 ? ', ${p!.promoPct}% хямдарлаа' : ''}',
                style: const TextStyle(color: C.ok, fontWeight: FontWeight.w700),
              ),
            ),
            Pressable(
              onTap: () => cart.removePromo(widget.type),
              label: 'Урамшууллын код хасах',
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFF8EBE6), borderRadius: BorderRadius.circular(12)),
                child: const Text(
                  'Хасах',
                  style: TextStyle(color: C.deep, fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: _promoError != null ? C.red : C.field, width: 1.5),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.centerLeft,
                child: TextField(
                  key: const Key('promo'),
                  controller: _promo,
                  maxLength: 14,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: (_) => _applyPromo(),
                  onChanged: (_) {
                    if (_promoError != null) setState(() => _promoError = null);
                  },
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                    hintText: 'Урамшууллын код',
                    hintStyle: TextStyle(color: C.mute),
                    isDense: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Pressable(
              onTap: _promoBusy ? null : _applyPromo,
              label: 'Урамшууллын код хэрэглэх',
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(15)),
                child: _promoBusy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.deep))
                    : const Text(
                        'Хэрэглэх',
                        style: TextStyle(color: C.deep, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ),
        ErrorText(_promoError),
      ],
    );
  }

  Widget _foot(AppState app, CartState cart, CartBag b) {
    final p = b.preview;
    if (b.hasUnavailable) {
      return Btn('Дууссан барааг хасах', onTap: () => cart.dropUnavailable(widget.type));
    }
    if (app.loggedIn && cart.address == null) return Btn('Хаягаа сонгох', icon: 'pin', onTap: _addressSheet);
    if (app.loggedIn && _ts && cart.tsDay == null) return Btn('Өдрөө сонгох', icon: 'clock', onTap: _daySheet);
    if (app.loggedIn && !_ts && cart.validSlot == null) return Btn('Цагаа сонгох', icon: 'clock', onTap: _timeSheet);
    final label = !app.loggedIn ? 'Нэвтрээд захиалах' : (cart.payment == 'qpay' ? 'QPay-ээр төлөх' : 'Захиалах');
    return Btn(
      label,
      key: const Key('order'),
      busy: _busy,
      onTap: p == null || b.loading ? null : _order,
      trailing: p == null ? const SizedBox.shrink() : Money(p.total, prefix: p.approximate ? '≈ ' : '', key: const Key('total')),
    );
  }
}

/// Сагсны нэг мөр
class _CartLineRow extends StatelessWidget {
  final String type;
  final int index;
  final CartLine line;
  final PricedLine? priced;
  final CartBag bag;
  const _CartLineRow({required this.type, required this.index, required this.line, required this.priced, required this.bag});

  @override
  Widget build(BuildContext context) {
    final p = line.product;
    final x = priced;
    final reason = bag.unavailableReason(line);
    final hot = p.category == 'hot';
    final opts = x?.options ?? const <LineOption>[];
    final per = p.piecesPerKg;
    final qty = x != null ? qtyText(x.unit, x.quantity) : (p.unit == 'piece' ? '${line.quantity} ш' : '${kgText(line.kg)} кг');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductPic(p, width: 92, height: 78, radius: 17, showTag: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${p.name}${!hot && opts.isNotEmpty ? ', ${optionsText(opts).toLowerCase()}' : ''}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.25),
                ),
                if (hot && opts.isNotEmpty) Text(optionsText(opts), style: muteS),
                if (x != null && x.packs.isNotEmpty)
                  Text('${packsText(x.packs)}${per != null ? '\n${(x.quantity * per).round()} ширхэг орчим' : ''}', style: muteS),
                if (reason != null)
                  Text(
                    reason,
                    style: const TextStyle(color: C.red, fontWeight: FontWeight.w600, fontSize: 14),
                  )
                else if (!p.inStock)
                  const Text(
                    'Дууссан байна',
                    style: TextStyle(color: C.red, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (x != null && x.discountPct > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                money(x.fullTotal),
                                style: const TextStyle(color: C.mute, fontSize: 14, decoration: TextDecoration.lineThrough, decorationColor: C.mute),
                              ),
                              const SizedBox(width: 6),
                              OffPill('−${x.discountPct}%'),
                            ],
                          ),
                        if (x != null)
                          Money(x.total, style: const TextStyle(fontWeight: FontWeight.w700))
                        else if (bag.loading && reason == null)
                          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      ],
                    ),
                    QtyStepper(
                      value: qty,
                      small: true,
                      minusLabel: '${p.name} хасах',
                      plusLabel: '${p.name} нэмэх',
                      onMinus: () {
                        final removed = CartScope.read(context).change(type, index, -1);
                        if (removed != null) AppScope.read(context).showMessage('$removed хасагдлаа');
                      },
                      onPlus: () => CartScope.read(context).change(type, index, 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  const _NoteField({required this.controller, required this.focus, required this.onChanged});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    height: 50,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: focus.hasFocus ? C.red : C.field, width: 1.5),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const AppIcon('list', size: 21, color: C.mute),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            label: 'Хүргэгчид үлдээх тэмдэглэл',
            child: TextField(
              controller: controller,
              focusNode: focus,
              maxLength: 140,
              onChanged: onChanged,
              decoration: const InputDecoration(
                border: InputBorder.none,
                counterText: '',
                hintText: 'Хүргэгчид хэлэх зүйл…',
                hintStyle: TextStyle(color: C.mute),
                isDense: true,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Үнэ тооцоолж чадаагүй (интернэтгүй г.м)
class _PreviewError extends StatelessWidget {
  final ApiException error;
  final VoidCallback onRetry;
  const _PreviewError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => NoteBox(
    child: Row(
      children: [
        Expanded(child: Text(error.message)),
        const SizedBox(width: 8),
        Pressable(
          onTap: onRetry,
          label: 'Дахин оролдох',
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(12)),
            child: const Text(
              'Дахин оролдох',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ),
      ],
    ),
  );
}

/// .sw: асаах/унтраах
class AppSwitch extends StatelessWidget {
  final bool value;
  final String label;
  final VoidCallback onChanged;
  const AppSwitch({super.key, required this.value, required this.label, required this.onChanged});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    toggled: value,
    label: label,
    child: GestureDetector(
      onTap: onChanged,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 54,
          height: 32,
          padding: const EdgeInsets.all(4),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: value ? C.ok : C.radio, borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          ),
        ),
      ),
    ),
  );
}

/// "Хэзээ хүргэх вэ?" sheet-ийн цагийн товч (demo .days.tms)
class _SlotButton extends StatelessWidget {
  final String text;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SlotButton({super.key, required this.text, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    selected: selected,
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? C.red : Colors.white,
        border: Border.all(color: selected ? C.red : C.line, width: 1.5),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : C.ink, fontFeatures: tabular),
      ),
    ),
  );
}
