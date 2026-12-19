import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/art.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'auth_screens.dart';

/// Барааны нэмэлт мэдээлэл (demo info()): орц, хадгалах, бэлтгэх
List<(String, String)> productInfo(Product p) {
  final buuz = p.name.toLowerCase().contains('бууз');
  return [
    if (p.ingredients.isNotEmpty) ('Орц', p.ingredients),
    if (p.category == 'raw') ...[
      ('Хадгалах', 'Хөргөгчинд 1–2 хоног, эсвэл хөлдөөнө'),
      if (p.animal == 'chicken' || p.animal == 'pig' || p.image == 'mince') ('Анхаарах', 'Дотор нь бүрэн болтол болгоно'),
    ],
    if (p.category == 'frozen') ...[
      ('Бэлтгэх', buuz ? 'Хөлдүүгээр нь 20–25 минут жигнэнэ' : 'Буцалсан усанд 8–10 минут чанана'),
      ('Хадгалах', '−18°C-д 3 сар'),
    ],
  ];
}

/// Сонголтын бүлгийг яаж харуулах: 3 баганат (хэмжээ), chip, чагт (олон сонголт)
enum OptionStyle { grid, chips, checks }

OptionStyle optionStyle(OptionGroup g, int index) {
  if (g.multi) return OptionStyle.checks;
  final rich = g.options.any((o) => o.note.isNotEmpty || o.priceDelta != 0);
  return index == 0 && g.options.length <= 3 && rich ? OptionStyle.grid : OptionStyle.chips;
}

/// "Хэдэн хүн идэх вэ?" → кг (нэг хүнд 300 г)
const _people = [(2, .6), (4, 1.2), (6, 1.8), (8, 2.4)];

class ProductScreen extends StatefulWidget {
  final Product product;
  const ProductScreen({super.key, required this.product});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _art = GlobalKey();
  double _kg = 1;
  int _n = 1;
  int _pack = 1;

  /// бүлгийн id → сонгосон сонголтын id-ууд
  final _picked = <int, List<int>>{};

  int? _price;
  bool _quoting = false;
  Timer? _debounce;
  int _seq = 0;

  Product get p => widget.product;

  @override
  void initState() {
    super.initState();
    for (final g in p.optionGroups) {
      _picked[g.id] = [?g.initial?.id];
    }
    _quote(now: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  List<int> get _options => _picked.values.expand((x) => x).toList();

  CartLine get _line =>
      CartLine(product: p, options: _options, quantity: _n, kg: p.byKg ? _kg : (_pack * _n).toDouble(), packs: p.byPack ? {_pack: _n} : null);

  /// Үнийг серверээс асууна (апп өөрөө тооцохгүй)
  void _quote({bool now = false}) {
    _debounce?.cancel();
    setState(() => _quoting = true);
    Future<void> run() async {
      final seq = ++_seq;
      try {
        final r = await CartScope.read(context).quote(p.isTs ? 'ts' : 'normal', [_line]);
        if (!mounted || seq != _seq) return;
        setState(() {
          _price = r.lines.isEmpty ? null : r.lines.first.total;
          _quoting = false;
        });
      } on ApiException catch (_) {
        if (!mounted || seq != _seq) return;
        setState(() {
          _price = null;
          _quoting = false;
        });
      }
    }

    if (now) {
      unawaited(run());
    } else {
      _debounce = Timer(const Duration(milliseconds: 200), () => unawaited(run()));
    }
  }

  void _setKg(double v) {
    final kg = (v.clamp(.5, 5) * 10).round() / 10;
    if (kg == _kg) return;
    setState(() => _kg = kg);
    _quote();
  }

  void _pick(OptionGroup g, OptionItem o) {
    setState(() {
      if (g.multi) {
        final list = _picked[g.id] ?? [];
        _picked[g.id] = list.contains(o.id) ? (list.where((x) => x != o.id).toList()) : [...list, o.id];
      } else {
        _picked[g.id] = [o.id];
      }
    });
    _quote();
  }

  void _add() {
    final app = AppScope.read(context);
    CartScope.read(context).add(_line);
    CartFly.start(context, CartFly.rectOf(_art), SizedBox.expand(child: ProductImage(p)));
    Navigator.of(context).pop();
    app.showMessage('${p.name} сагсанд нэмэгдлээ');
  }

  void _fav() {
    final app = AppScope.read(context);
    if (!app.loggedIn) {
      startLogin(context);
      return;
    }
    app.toggleFavorite(p);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final fav = app.favorites.contains(p.id);
    final stageH = top + 256;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: Scaffold(
        backgroundColor: C.bg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      Stack(
                        children: [
                          Container(
                            height: stageH,
                            color: categoryColor(p.category),
                            padding: EdgeInsets.only(top: top + 10, bottom: p.byKg ? 34 : 0),
                            alignment: Alignment.center,
                            child: SizedBox(
                              key: _art,
                              width: 286,
                              child: AspectRatio(aspectRatio: 4 / 3, child: ProductImage(p)),
                            ),
                          ),
                          Positioned(
                            right: 16,
                            top: top + 2,
                            child: Pop(
                              trigger: fav,
                              child: IconBtn('heart', label: 'Дуртай бараа', bg: Colors.white, color: C.red, fill: fav ? C.red : null, onTap: _fav),
                            ),
                          ),
                          if (p.byKg) Padding(padding: EdgeInsets.fromLTRB(14, stageH - 34, 14, 0), child: _scale()),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(header: true, child: Text(p.name, style: heading(27))),
                            if (p.subtitle.isNotEmpty) Text(p.subtitle, style: mute),
                            if (p.description.isNotEmpty) ...[const SizedBox(height: 14), Text(p.description)],
                            if (p.byPack) ...[const SizedBox(height: 14), _packGroup()],
                            for (final (i, g) in p.optionGroups.indexed) ...[const SizedBox(height: 14), _group(g, i)],
                            if (p.byKg) ...[
                              const SizedBox(height: 14),
                              const NoteBox(
                                child: Text('Нэг хүнд 300 г-аар тооцов. Дэлгүүр яг жинг баталгаажуулахад эцсийн үнэ бага зэрэг өөрчлөгдөж болно.'),
                              ),
                            ],
                            if (productInfo(p).isNotEmpty) ...[const SizedBox(height: 14), InfoRows(productInfo(p))],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Foot(
                  child: Row(
                    children: [
                      if (!p.byKg) ...[
                        QtyStepper(
                          value: '$_n',
                          onMinus: _n > 1
                              ? () {
                                  setState(() => _n--);
                                  _quote();
                                }
                              : null,
                          onPlus: _n < 20
                              ? () {
                                  setState(() => _n++);
                                  _quote();
                                }
                              : null,
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: p.inStock
                            ? Btn(
                                'Сагслах',
                                onTap: _add,
                                trailing: _price != null
                                    ? Money(_price!, prefix: p.byKg ? '≈ ' : '', key: const Key('price'))
                                    : _quoting
                                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const SizedBox.shrink(),
                              )
                            : const Btn('Дууссан'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const FixedBack(),
          ],
        ),
      ),
    );
  }

  /// .scale: жин сонгох (дугуй хэмжүүр, гулсуур, хүний тоо)
  Widget _scale() => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
    decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(24)),
    child: Column(
      children: [
        SizedBox(
          height: 132,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _GaugePainter(_kg))),
              Positioned(
                left: 0,
                right: 0,
                bottom: 4,
                child: Semantics(
                  liveRegion: true,
                  label: '${kgText(_kg)} кг',
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          _kg.toStringAsFixed(1),
                          key: const Key('kg'),
                          style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w700, height: 1, fontFeatures: tabular),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'кг',
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconBtn('minus', label: '100 грамм хасах', bg: C.scaleBtn, color: Colors.white, onTap: _kg > .5 ? () => _setKg(_kg - .1) : null),
            Expanded(
              child: SliderTheme(
                data: const SliderThemeData(
                  trackHeight: 6,
                  activeTrackColor: C.hot,
                  inactiveTrackColor: Color(0xFF5B403B),
                  thumbShape: _Thumb(),
                  overlayShape: RoundSliderOverlayShape(overlayRadius: 22),
                  overlayColor: Color(0x33FFCF5C),
                  showValueIndicator: ShowValueIndicator.never,
                  trackShape: RoundedRectSliderTrackShape(),
                ),
                child: Slider(value: _kg, min: .5, max: 5, divisions: 45, semanticFormatterCallback: (v) => '${kgText(v)} кг', onChanged: _setKg),
              ),
            ),
            IconBtn('plus', label: '100 грамм нэмэх', bg: C.scaleBtn, color: Colors.white, onTap: _kg < 5 ? () => _setKg(_kg + .1) : null),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Хэдэн хүн идэх вэ?',
          style: TextStyle(color: Color(0xFFF3DCD6), fontSize: 15, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (i, x) in _people.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Pressable(
                  onTap: () => _setKg(x.$2),
                  selected: _kg == x.$2,
                  label: '${x.$1} хүн',
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _kg == x.$2 ? C.hot : C.scaleBtn, borderRadius: BorderRadius.circular(15)),
                    child: Text(
                      '${x.$1} хүн',
                      style: TextStyle(color: _kg == x.$2 ? C.ink : Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );

  /// Бууз, банш: 1, 2, 5 кг уут
  Widget _packGroup() {
    final per = p.piecesPerKg ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Хэдэн кг уут?', style: heading(18)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final (i, z) in const [1, 2, 5].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GridOption(
                  title: '$z кг',
                  lines: [if (per > 0) '${(z * per).round()} ш орчим'],
                  selected: _pack == z,
                  onTap: () {
                    setState(() => _pack = z);
                    _quote();
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _group(OptionGroup g, int index) {
    final style = optionStyle(g, index);
    final sel = _picked[g.id] ?? const [];
    final title = p.byKg ? Text(g.title, style: heading(16)) : Text(g.title, style: heading(18));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        SizedBox(height: style == OptionStyle.checks ? 4 : 10),
        switch (style) {
          OptionStyle.grid => Row(
            children: [
              for (final (i, o) in g.options.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GridOption(
                    title: o.name,
                    lines: [if (o.note.isNotEmpty) o.note, if (o.priceDelta != 0) delta(o.priceDelta)],
                    selected: sel.contains(o.id),
                    onTap: () => _pick(g, o),
                  ),
                ),
              ],
            ],
          ),
          OptionStyle.chips => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in g.options)
                OptChip('${o.name}${o.priceDelta != 0 ? ' ${delta(o.priceDelta)}' : ''}', selected: sel.contains(o.id), onTap: () => _pick(g, o)),
            ],
          ),
          OptionStyle.checks => Column(
            children: [
              for (final (i, o) in g.options.indexed)
                CheckRow(
                  label: o.name,
                  trailing: o.priceDelta != 0 ? delta(o.priceDelta) : '',
                  selected: sel.contains(o.id),
                  last: i == g.options.length - 1,
                  onTap: () => _pick(g, o),
                ),
            ],
          ),
        },
      ],
    );
  }
}

/// .o3: 3 баганат сонголт (хэмжээ, уут)
class GridOption extends StatelessWidget {
  final String title;
  final List<String> lines;
  final bool selected;
  final VoidCallback onTap;
  const GridOption({super.key, required this.title, required this.lines, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    selected: selected,
    label: [title, ...lines].join(', '),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? C.note : Colors.white,
        border: Border.all(color: selected ? C.red : C.line, width: selected ? 3 : 2),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          for (final l in lines)
            Text(
              l,
              style: const TextStyle(fontSize: 14, height: 1.3, fontFeatures: tabular),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    ),
  );
}

/// .ex: олон сонголтын чагт мөр
class CheckRow extends StatelessWidget {
  final String label;
  final String trailing;
  final bool selected;
  final bool last;
  final VoidCallback onTap;
  const CheckRow({super.key, required this.label, required this.trailing, required this.selected, required this.onTap, this.last = false});

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    child: Pressable(
      onTap: onTap,
      label: '$label $trailing',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: C.line)),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? C.red : Colors.transparent,
                border: Border.all(color: selected ? C.red : C.radio, width: 2),
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: selected ? const AppIcon('check', size: 17, color: Colors.white) : null,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label)),
            Text(trailing, style: const TextStyle(fontFeatures: tabular)),
          ],
        ),
      ),
    ),
  );
}

/// Жингийн хэмжүүр: 46 зураас, 0.5–5 кг (demo gauge)
class _GaugePainter extends CustomPainter {
  final double kg;
  _GaugePainter(this.kg);

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / 320, size.height / 132);
    final dx = (size.width - 320 * k) / 2;
    canvas.translate(dx, 0);
    canvas.scale(k);
    for (var i = 0; i <= 45; i++) {
      final a = math.pi * (1 - i / 45);
      final big = i % 5 == 0;
      final r = big ? 98.0 : 104.0;
      final c = math.cos(a), n = -math.sin(a);
      final on = .5 + i / 10 <= kg + .001;
      final paint = Paint()
        ..color = on ? C.hot : const Color(0xFF6B4E48)
        ..strokeWidth = big ? 4 : 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(160 + c * r, 124 + n * r), Offset(160 + c * 116, 124 + n * 116), paint);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.kg != kg;
}

/// Гулсуурын бариул: цагаан төв, шар хүрээ
class _Thumb extends SliderComponentShape {
  const _Thumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(28, 28);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, 14, Paint()..color = C.hot);
    canvas.drawCircle(center, 7, Paint()..color = Colors.white);
  }
}
