import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'order_screens.dart';

/// Банкны апп-ууд (demo BK: нэр, үсэг, өнгө)
const banks = [
  ('Хаан банк', 'Х', Color(0xFF1D6B45)),
  ('Голомт банк', 'Г', Color(0xFF2A4FA3)),
  ('ХХБ', 'Т', Color(0xFF1F5F9E)),
  ('Төрийн банк', 'Т', Color(0xFFB0452A)),
  ('Хас банк', 'Х', Color(0xFF8A6100)),
  ('M банк', 'M', Color(0xFF26110F)),
];

const _qrLife = Duration(minutes: 10);

enum _Phase { loading, wait, check, done }

/// QPay: нэхэмжлэх үүсгээд банк сонгох / QR уншуулахыг хүлээнэ.
/// Mock горимд банк сонгоход серверийн /api/pay/mock/... дуудаж төлөгдсөнд тооцно.
class PayScreen extends StatefulWidget {
  final Order order;
  const PayScreen({super.key, required this.order});

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  Invoice? _invoice;
  ApiException? _error;
  _Phase _phase = _Phase.loading;
  String _bank = '';
  bool _notYet = false;
  DateTime _end = DateTime.now().add(_qrLife);
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _phase == _Phase.wait) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _create());
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  ApiClient get _api => AppScope.read(context).api;

  Future<void> _create() async {
    setState(() {
      _phase = _Phase.loading;
      _error = null;
      _notYet = false;
    });
    try {
      final inv = Invoice.fromJson(await _api.post('/orders/${widget.order.id}/pay'));
      if (!mounted) return;
      setState(() {
        _invoice = inv;
        _end = DateTime.now().add(_qrLife);
        _phase = _Phase.wait;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // Аль хэдийн төлөгдсөн бол шууд хянах руу
      if (e.status == 409 && e.message.contains('төлөгдсөн')) return _toTrack();
      setState(() {
        _error = e;
        _phase = _Phase.wait;
      });
    }
  }

  bool get _expired => DateTime.now().isAfter(_end);

  String get _left {
    final s = _end.difference(DateTime.now()).inSeconds.clamp(0, 99999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _payWith(String bank) async {
    final inv = _invoice;
    if (inv == null) return;
    if (!inv.mock) {
      AppScope.read(context).showMessage('Банкны аппаа нээгээд QR кодыг уншуулна уу');
      return;
    }
    setState(() {
      _phase = _Phase.check;
      _bank = bank;
    });
    try {
      await _api.postRaw(inv.mockPayPath);
      await _check(fromBank: true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.wait);
      AppScope.read(context).showMessage(e.message);
    }
  }

  Future<void> _check({bool fromBank = false}) async {
    setState(() {
      _phase = _Phase.check;
      if (!fromBank) _bank = '';
    });
    try {
      final data = await _api.get('/orders/${widget.order.id}/payment');
      if (!mounted) return;
      if (data is Map && data['paymentStatus'] == 'paid') {
        setState(() => _phase = _Phase.done);
        unawaited(AppScope.read(context).refreshActive());
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        if (mounted) _toTrack();
      } else {
        setState(() {
          _phase = _Phase.wait;
          _notYet = true;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.wait);
      AppScope.read(context).showMessage(e.message);
    }
  }

  void _toTrack() => Navigator.of(context).pushReplacement(SlideRoute<void>(builder: (_) => TrackScreen(orderId: widget.order.id)));

  @override
  Widget build(BuildContext context) {
    final inv = _invoice;
    if (_phase == _Phase.check || _phase == _Phase.done) {
      final done = _phase == _Phase.done;
      return Scaffold(
        backgroundColor: C.bg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (done)
                    Pop(
                      trigger: done,
                      child: Container(
                        width: 108,
                        height: 108,
                        decoration: const BoxDecoration(color: C.ok, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: const AppIcon('check', size: 56, color: Colors.white),
                      ),
                    )
                  else
                    const SizedBox(
                      width: 108,
                      height: 108,
                      child: CircularProgressIndicator(strokeWidth: 8, color: C.red, backgroundColor: Color(0xFFF3D5CE)),
                    ),
                  const SizedBox(height: 14),
                  Text(
                    done ? 'Төлбөр төлөгдлөө' : (_bank.isNotEmpty ? '$_bank руу шилжиж байна' : 'Төлбөр шалгаж байна'),
                    style: heading(done ? 30 : 26),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  if (done && inv != null) ...[
                    Money(inv.amount, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 14),
                    const Text('Захиалгыг дэлгүүрт илгээж байна', style: mute),
                  ] else
                    const Text('Түр хүлээнэ үү', style: mute),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: C.bg,
      body: Column(
        children: [
          const PageHeader('QPay төлбөр'),
          Expanded(
            child: _phase == _Phase.loading
                ? const Loading()
                : _error != null
                ? ErrorView(error: _error!, onRetry: _create)
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 18),
                        child: Column(
                          children: [
                            const Text('Төлөх дүн', style: mute),
                            Money(inv!.amount, key: const Key('amount'), style: heading(42).copyWith(height: 1.1, letterSpacing: -.84)),
                            if (widget.order.approximate)
                              const Text('Мах жинлэсний дараа дүн бага зэрэг өөрчлөгдөж болно', style: muteS, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                      Text('Банкны аппаар төлөх', style: heading(18)),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.6,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [for (final b in banks) _bankButton(b)],
                      ),
                      const SizedBox(height: 20),
                      Text('Өөр утсаар уншуулах', style: heading(18)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: C.line),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: [
                            Opacity(
                              opacity: _expired ? .15 : 1,
                              child: Semantics(
                                label: inv.mock ? 'Жишээ QR код' : 'QPay QR код',
                                image: true,
                                child: SvgPicture.asset('assets/art/qr_sample.svg', width: 146, height: 146, excludeFromSemantics: true),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _expired
                                  ? Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('QR кодын хугацаа дууссан', style: TextStyle(fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 8),
                                        OptChip('Шинэ код', selected: false, onTap: _create),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Хүчинтэй хугацаа', style: muteS),
                                        Text(
                                          _left,
                                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.1, fontFeatures: tabular),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                      if (_notYet)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: NoteBox(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Төлбөр хараахан ороогүй байна.',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  TextSpan(text: ' Банкны аппаар төлөөд дахин шалгана уу.'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (inv.mock)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Демо: банк сонгоход төлөгдсөнд тооцно. Бодит мөнгө шилжихгүй.', style: muteS),
                        ),
                      const SizedBox(height: 14),
                    ],
                  ),
          ),
          if (_phase == _Phase.wait && _error == null)
            Foot(
              child: Btn('Төлбөр шалгах', kind: BtnKind.alt, onTap: _expired ? null : () => _check()),
            ),
        ],
      ),
    );
  }

  Widget _bankButton((String, String, Color) b) => Pressable(
    onTap: _expired ? null : () => _payWith(b.$1),
    label: b.$1,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: C.line, width: 1.5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: b.$3, borderRadius: BorderRadius.circular(12)),
            child: Text(
              b.$2,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(b.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, height: 1.2)),
          ),
        ],
      ),
    ),
  );
}

/// Төлбөрийн төлөвийн текст (хянах хуудас)
String paymentStateText(Order o) {
  if (o.paymentStatus == 'refunded') return 'Буцаан олгоно';
  if (o.paymentStatus == 'paid') return 'Төлсөн';
  return o.paymentMethod == 'qpay' ? 'Төлөөгүй' : 'Хүргэхэд төлнө';
}
