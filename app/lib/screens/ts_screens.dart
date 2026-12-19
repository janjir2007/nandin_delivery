import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/art.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'cart_screen.dart';

/// Цагаан сарын бүлгийн тайлбар (demo TS). Түлхүүр нь барааны image.
class TsGroupInfo {
  final String title;
  final String subtitle;
  final Color bg;
  final List<(String, String)> info;
  const TsGroupInfo(this.title, this.subtitle, this.bg, this.info);
}

const _keep = ('Хадгалах', 'Түүхийг хөлдөөж, чанасныг хөргөгчинд 3 хоног');
const tsGroups = {
  'uuts': TsGroupInfo('Ууц', 'Бүтэн хонины ууц', C.tsBg, [('Юу ирэх вэ', '1 бүтэн ууц, сүүлтэй'), _keep]),
  'uvch': TsGroupInfo('Өвчүү', 'Бүтэн үхрийн өвчүү', C.pink, [('Юу ирэх вэ', '1 бүтэн өвчүү'), _keep]),
};

/// Цагаан сарын бараа нээх: уут (бууз, банш) → ширхэгээр, бусад → хэмжээгээр
void openTsProduct(BuildContext context, Product p) {
  if (p.byPack) {
    push<void>(context, TsBulkScreen(product: p));
  } else {
    push<void>(context, TsItemScreen(group: p.image, initial: p.id));
  }
}

/// Нэг бүлгийн хэмжээнүүд (Ууц: жижиг, дунд, том)
List<Product> tsSizes(AppState app, String group) =>
    app.inCategory('ts').where((p) => !p.byPack && p.image == group).toList()..sort((a, b) => a.price.compareTo(b.price));

/// "Хонины ууц, жижиг" → "Жижиг"
String tsSizeLabel(Product p) {
  final i = p.name.lastIndexOf(', ');
  final s = i < 0 ? p.name : p.name.substring(i + 2);
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Цагаан сарын сагсны товч (доод хэсэгт)
class _TsCartFoot extends StatelessWidget {
  const _TsCartFoot();

  @override
  Widget build(BuildContext context) {
    final b = CartScope.of(context).ts;
    if (b.isEmpty) return const SizedBox.shrink();
    return Foot(
      child: Btn(
        'Захиалга (${b.count})',
        kind: BtnKind.blue,
        onTap: () => push<void>(context, const CartScreen(type: 'ts')),
        trailing: b.preview != null ? Money(b.preview!.subtotal) : const SizedBox.shrink(),
      ),
    );
  }
}

/// Цагаан сарын нүүр: Ууц / Өвчүү / Бууз / Банш
class TsScreen extends StatelessWidget {
  const TsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final ts = app.inCategory('ts');
    final groups = <String>[];
    for (final p in ts.where((p) => !p.byPack)) {
      if (!groups.contains(p.image)) groups.add(p.image);
    }
    final packs = ts.where((p) => p.byPack).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayLight,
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
                      Container(
                        padding: EdgeInsets.fromLTRB(22, top + 54, 22, 48),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(begin: Alignment(-.17, -1), end: Alignment(.17, 1), colors: [Color(0xFF2F6FC0), Color(0xFF12366C)]),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Positioned(right: -44, bottom: -8, width: 218, child: Art('idee')),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 220,
                                  child: Semantics(
                                    header: true,
                                    child: Text('Цагаан сарын захиалга', style: heading(34, color: Colors.white).copyWith(height: 1.04)),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const SizedBox(
                                  width: 190,
                                  child: Text('Ууц, өвчүүгээ эртхэн захиалаад баярын өмнө хүлээн ав', style: TextStyle(color: C.blueText)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -26),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
                          decoration: const BoxDecoration(
                            color: C.bg,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, g) in groups.indexed) ...[
                                if (i > 0) const SizedBox(height: 12),
                                Stagger(index: i, child: _big(context, app, g)),
                              ],
                              if (packs.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final (i, p) in packs.indexed) ...[
                                      if (i > 0) const SizedBox(width: 12),
                                      Expanded(
                                        child: Stagger(index: groups.length + i, child: _half(context, p)),
                                      ),
                                    ],
                                    if (packs.length == 1) const Expanded(child: SizedBox()),
                                  ],
                                ),
                              ],
                              if (ts.isEmpty) const EmptyState(art: 'uuts', title: 'Одоогоор бараа алга', text: 'Удахгүй нэмэгдэнэ.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const _TsCartFoot(),
              ],
            ),
            const FixedBack(),
          ],
        ),
      ),
    );
  }

  Widget _big(BuildContext context, AppState app, String g) {
    final info = tsGroups[g];
    final sizes = tsSizes(app, g);
    final title = info?.title ?? sizes.first.name;
    return Pressable(
      onTap: () => push<void>(context, TsItemScreen(group: g)),
      label: title,
      child: Container(
        constraints: const BoxConstraints(minHeight: 164),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: info?.bg ?? Colors.white, borderRadius: BorderRadius.circular(30)),
        child: Stack(
          children: [
            Positioned(right: -22, bottom: 2, width: 212, child: Art(g)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              child: SizedBox(
                height: 120,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: 190,
                      child: Text(title, style: heading(31).copyWith(height: 1.02, fontWeight: FontWeight.w800)),
                    ),
                    SizedBox(width: 150, child: Text(info?.subtitle ?? sizes.first.subtitle, style: const TextStyle(fontSize: 15, height: 1.35))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// .bg1.hf: хагас өргөнтэй (бууз, банш) + "−10% хүртэл"
  Widget _half(BuildContext context, Product p) => Pressable(
    onTap: () => push<void>(context, TsBulkScreen(product: p)),
    label: '${p.name}, ${p.subtitle}, 10% хүртэл хөнгөлөлт',
    child: Container(
      height: 166,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
      child: Stack(
        children: [
          Positioned(right: -14, bottom: -2, width: 132, child: ProductImage(p)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: heading(23).copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(p.subtitle, style: const TextStyle(fontSize: 14, height: 1.35)),
              ],
            ),
          ),
          const Positioned(left: 14, bottom: 14, child: OffPill('−10% хүртэл', size: 15)),
        ],
      ),
    ),
  );
}

/// Зураг, буцах товчтой толгой (.stage)
class _Stage extends StatelessWidget {
  final Color bg;
  final Widget art;
  final GlobalKey? artKey;
  const _Stage({required this.bg, required this.art, this.artKey});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Container(
          height: top + 256,
          color: bg,
          padding: EdgeInsets.only(top: top + 10, bottom: 26),
          alignment: Alignment.center,
          child: SizedBox(
            key: artKey,
            width: 286,
            child: AspectRatio(aspectRatio: 4 / 3, child: art),
          ),
        ),
      ],
    );
  }
}

/// Ууц, өвчүү: хэмжээ, бэлтгэл, тоо
class TsItemScreen extends StatefulWidget {
  final String group;
  final int? initial;
  const TsItemScreen({super.key, required this.group, this.initial});

  @override
  State<TsItemScreen> createState() => _TsItemScreenState();
}

class _TsItemScreenState extends State<TsItemScreen> {
  final _art = GlobalKey();
  int? _size;
  final _picked = <int, int>{};
  int _n = 1;
  int? _price;
  bool _quoting = false;
  int _seq = 0;

  Product? _product(AppState app) {
    final sizes = tsSizes(app, widget.group);
    if (sizes.isEmpty) return null;
    return sizes.firstWhere((p) => p.id == _size, orElse: () => sizes.firstWhere((p) => p.inStock, orElse: () => sizes.first));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_size == null) {
      final app = AppScope.read(context);
      final sizes = tsSizes(app, widget.group);
      _size = widget.initial ?? sizes.where((p) => p.inStock).firstOrNull?.id ?? sizes.firstOrNull?.id;
      _quote();
    }
  }

  List<int> _options(Product p) =>
      [for (final g in p.optionGroups) _picked[g.id] ?? g.initial?.id ?? -1]
          .where((id) => p.optionGroups.any((g) => g.options.any((o) => o.id == id)))
          .toList();

  CartLine? _line() {
    final p = _product(AppScope.read(context));
    return p == null ? null : CartLine(product: p, options: _options(p), quantity: _n);
  }

  Future<void> _quote() async {
    final line = _line();
    if (line == null) return;
    final seq = ++_seq;
    setState(() => _quoting = true);
    try {
      final r = await CartScope.read(context).quote('ts', [line]);
      if (!mounted || seq != _seq) return;
      setState(() {
        _price = r.lines.firstOrNull?.total;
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

  void _add(Product p) {
    final line = _line();
    if (line == null) return;
    CartScope.read(context).add(line);
    CartFly.start(context, CartFly.rectOf(_art), SizedBox.expand(child: ProductImage(p)));
    AppScope.read(context).showMessage('${p.name} нэмэгдлээ');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final info = tsGroups[widget.group];
    final sizes = tsSizes(app, widget.group);
    final p = _product(app);
    if (p == null) {
      return const Scaffold(
        body: Column(
          children: [
            PageHeader(''),
            Expanded(child: Loading()),
          ],
        ),
      );
    }
    final title = info?.title ?? p.name;
    final options = p.optionGroups;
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
                      _Stage(bg: info?.bg ?? C.tsBg, art: ProductImage(p), artKey: _art),
                      Transform.translate(
                        offset: const Offset(0, -26),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                          decoration: const BoxDecoration(
                            color: C.bg,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(header: true, child: Text(title, style: heading(32))),
                              Text(info?.subtitle ?? p.subtitle, style: mute),
                              if (p.description.isNotEmpty) ...[const SizedBox(height: 18), Text(p.description)],
                              const SizedBox(height: 18),
                              Text('Хэмжээ', style: heading(18)),
                              const SizedBox(height: 10),
                              for (final s in sizes) ...[
                                _SizeCard(
                                  product: s,
                                  selected: s.id == p.id,
                                  onTap: s.inStock
                                      ? () {
                                          setState(() => _size = s.id);
                                          _quote();
                                        }
                                      : null,
                                ),
                                const SizedBox(height: 10),
                              ],
                              for (final g in options) ...[
                                const SizedBox(height: 8),
                                Text(g.title, style: heading(18)),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final o in g.options)
                                      OptChip(
                                        '${o.name}${o.priceDelta != 0 ? ' ${delta(o.priceDelta)}' : ''}',
                                        blue: true,
                                        selected: (_picked[g.id] ?? g.initial?.id) == o.id,
                                        onTap: () {
                                          setState(() => _picked[g.id] = o.id);
                                          _quote();
                                        },
                                      ),
                                  ],
                                ),
                              ],
                              if (info != null) ...[const SizedBox(height: 18), InfoRows(info.info)],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Foot(
                  child: Row(
                    children: [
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
                      Expanded(
                        child: Btn(
                          p.inStock ? 'Нэмэх' : 'Дууссан',
                          kind: BtnKind.blue,
                          onTap: p.inStock ? () => _add(p) : null,
                          trailing: _price != null
                              ? Money(_price!)
                              : _quoting
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
                const _TsCartFoot(),
              ],
            ),
            const FixedBack(),
          ],
        ),
      ),
    );
  }
}

/// .sz: хэмжээний radio карт
class _SizeCard extends StatelessWidget {
  final Product product;
  final bool selected;
  final VoidCallback? onTap;
  const _SizeCard({required this.product, required this.selected, this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: Pressable(
      onTap: onTap,
      label: '${tsSizeLabel(product)}, ${product.inStock ? product.subtitle : 'дууссан'}, ${money(product.price)}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? C.blueBg : Colors.white,
          border: Border.all(color: selected ? C.blue : C.line, width: 2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            RadioDot(selected: selected, color: C.blue),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tsSizeLabel(product), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3)),
                  Text(product.inStock ? product.subtitle : 'Дууссан', style: muteS),
                ],
              ),
            ),
            Money(product.price, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    ),
  );
}

/// Бууз, банш: хэдэн ширхэг → сервер хамгийн цөөн уутаар (5 → 2 → 1 кг) тооцно; кг-ийн хөнгөлөлт
class TsBulkScreen extends StatefulWidget {
  final Product product;
  const TsBulkScreen({super.key, required this.product});

  @override
  State<TsBulkScreen> createState() => _TsBulkScreenState();
}

class _TsBulkScreenState extends State<TsBulkScreen> {
  final _art = GlobalKey();
  final _input = TextEditingController();
  late List<int> _presets;
  late int _max;

  /// Ширхэгээр (сервер уутанд хуваана) эсвэл гараар сонгосон уут
  int? _pieces;
  Map<int, int>? _packs;
  final _picked = <int, int>{};

  PricedLine? _line;
  bool _quoting = false;
  int _seq = 0;
  Timer? _debounce;
  final _presetPrices = <int, PricedLine>{};

  Product get p => widget.product;
  double get _per => p.piecesPerKg ?? 1;

  @override
  void initState() {
    super.initState();
    final buuz = _per < 50;
    _presets = buuz ? const [100, 250, 500, 1000] : const [200, 400, 800, 1600];
    _max = buuz ? 5000 : 10000;
    _pieces = _presets.first;
    _input.text = '$_pieces';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seq == 0) {
      _quote(now: true);
      _quotePresets();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  List<int> get _options => [for (final g in p.optionGroups) ?(_picked[g.id] ?? g.initial?.id)];

  CartLine _make({int? pieces, Map<int, int>? packs}) => CartLine(product: p, options: _options, pieces: pieces, packs: packs);

  CartLine get _current => _packs != null ? _make(packs: _packs) : _make(pieces: _pieces ?? 1);

  void _quote({bool now = false}) {
    _debounce?.cancel();
    setState(() => _quoting = true);
    Future<void> run() async {
      final seq = ++_seq;
      try {
        final r = await CartScope.read(context).quote('ts', [_current]);
        if (!mounted || seq != _seq) return;
        setState(() {
          _line = r.lines.firstOrNull;
          _quoting = false;
        });
      } on ApiException catch (_) {
        if (!mounted || seq != _seq) return;
        setState(() => _quoting = false);
      }
    }

    if (now) {
      unawaited(run());
    } else {
      _debounce = Timer(const Duration(milliseconds: 250), () => unawaited(run()));
    }
  }

  /// Бэлэн тоонуудын үнэ (тус бүрийг серверээс)
  Future<void> _quotePresets() async {
    final cart = CartScope.read(context);
    await Future.wait([
      for (final n in _presets)
        cart
            .quote('ts', [_make(pieces: n)])
            .then((r) {
              final l = r.lines.firstOrNull;
              if (l != null && mounted) setState(() => _presetPrices[n] = l);
            })
            .catchError((Object _) {}),
    ]);
  }

  void _setPieces(int n) {
    setState(() {
      _pieces = n.clamp(1, _max);
      _packs = null;
      _input.text = '$_pieces';
    });
    _quote();
  }

  void _stepPack(int size, int dir) {
    final current = {...(_packs ?? _line?.packs ?? const <int, int>{})};
    current[size] = ((current[size] ?? 0) + dir).clamp(0, 999);
    final kg = current.entries.fold<int>(0, (t, e) => t + e.key * e.value);
    if (kg < 1 || kg * _per > _max + _per) return;
    setState(() {
      _packs = current;
      _pieces = null;
      _input.text = '${(kg * _per).round()}';
    });
    _quote();
  }

  void _add() {
    final l = _line;
    if (l == null) return;
    // Серверийн хуваасан уутаар сагсална (сагсанд ± кг-аар)
    CartScope.read(context).add(_make(packs: l.packs));
    CartFly.start(context, CartFly.rectOf(_art), SizedBox.expand(child: ProductImage(p)));
    AppScope.read(context).showMessage('${kgText(l.quantity)} кг ${p.name.toLowerCase()} нэмэгдлээ');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = _line;
    final packs = _packs ?? l?.packs ?? const <int, int>{};
    final kg = _packs != null ? _packs!.entries.fold<int>(0, (t, e) => t + e.key * e.value).toDouble() : (l?.quantity ?? 0);
    final info = <(String, String)>[
      if (p.ingredients.isNotEmpty) ('Орц', p.ingredients),
      if (_per < 50) ('Жигнэх', 'Хөлдүүгээр нь 20–25 минут') else ('Чанах', 'Буцалсан усанд 8–10 минут'),
      ('Хадгалах', '−18°C-д 3 сар'),
    ];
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
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      _Stage(bg: C.tsBg, art: ProductImage(p), artKey: _art),
                      Transform.translate(
                        offset: const Offset(0, -26),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                          decoration: const BoxDecoration(
                            color: C.bg,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(header: true, child: Text(p.name, style: heading(32))),
                              const SizedBox(height: 20),
                              Text('Хэдэн ширхэг хэрэгтэй вэ?', style: heading(18)),
                              const SizedBox(height: 10),
                              GridView.count(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 1.75,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                children: [for (final n in _presets) _preset(n)],
                              ),
                              const SizedBox(height: 10),
                              FieldBox(
                                child: Row(
                                  children: [
                                    const Text('Өөр тоо', style: TextStyle(fontWeight: FontWeight.w500)),
                                    Expanded(
                                      child: TextField(
                                        key: const Key('pieces'),
                                        controller: _input,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, fontFeatures: tabular),
                                        decoration: const InputDecoration(border: InputBorder.none),
                                        onChanged: (v) {
                                          final n = int.tryParse(v);
                                          if (n == null || n < 1) return;
                                          setState(() {
                                            _pieces = n.clamp(1, _max);
                                            _packs = null;
                                          });
                                          _quote();
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text('ширхэг', style: mute),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text('Таны авах уут', style: heading(18)),
                              const SizedBox(height: 10),
                              RowsBox(
                                children: [
                                  for (final z in const [5, 2, 1])
                                    Container(
                                      constraints: const BoxConstraints(minHeight: 60),
                                      decoration: const BoxDecoration(
                                        border: Border(bottom: BorderSide(color: C.line)),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('$z кг уут', style: const TextStyle(fontWeight: FontWeight.w700)),
                                                Text('${(z * _per).round()} ширхэг орчим', style: muteS),
                                              ],
                                            ),
                                          ),
                                          QtyStepper(
                                            value: '${packs[z] ?? 0}',
                                            minusLabel: '$z кг уут хасах',
                                            plusLabel: '$z кг уут нэмэх',
                                            onMinus: (packs[z] ?? 0) > 0 && kg > z ? () => _stepPack(z, -1) : null,
                                            onPlus: l == null && _packs == null ? null : () => _stepPack(z, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                  SizedBox(
                                    height: 54,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Нийт ${kgText(kg)} кг', style: const TextStyle(fontWeight: FontWeight.w700)),
                                        Text('${(kg * _per).round()} ширхэг орчим', style: const TextStyle(fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              for (final g in p.optionGroups) ...[
                                const SizedBox(height: 20),
                                Text(g.title, style: heading(18)),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final o in g.options)
                                      OptChip(
                                        o.name,
                                        blue: true,
                                        selected: (_picked[g.id] ?? g.initial?.id) == o.id,
                                        onTap: () {
                                          setState(() => _picked[g.id] = o.id);
                                          _quote();
                                        },
                                      ),
                                  ],
                                ),
                              ],
                              if (p.description.isNotEmpty) ...[const SizedBox(height: 20), Text(p.description)],
                              const SizedBox(height: 20),
                              InfoRows(info),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Foot(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if ((l?.discountPct ?? 0) > 0)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.fromLTRB(9, 9, 14, 9),
                          decoration: BoxDecoration(color: C.hot, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  '−${l!.discountPct}%',
                                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600, fontFeatures: tabular),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text('Цагаан сарын кг-ийн хөнгөлөлт', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                              ),
                            ],
                          ),
                        ),
                      Btn(
                        p.inStock ? '${kgText(kg)} кг нэмэх' : 'Дууссан',
                        kind: BtnKind.blue,
                        onTap: p.inStock && l != null && !_quoting ? _add : null,
                        trailing: l == null
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (l.discountPct > 0)
                                    Text(
                                      money(l.fullTotal),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: C.blueText,
                                        decoration: TextDecoration.lineThrough,
                                        decorationColor: C.blueText,
                                        height: 1.15,
                                      ),
                                    ),
                                  Money(l.total, style: const TextStyle(height: 1.15)),
                                ],
                              ),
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

  /// .q1: бэлэн тоо (100 ш → үнэ, хөнгөлөлт)
  Widget _preset(int n) {
    final on = _packs == null && _pieces == n;
    final price = _presetPrices[n];
    return Pressable(
      onTap: () => _setPieces(n),
      selected: on,
      label: '$n ширхэг${price != null ? ', ${money(price.total)}' : ''}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 11),
        decoration: BoxDecoration(
          color: on ? C.blueBg : Colors.white,
          border: Border.all(color: on ? C.blue : C.line, width: on ? 3 : 2),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$n ',
                        style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w700, fontFeatures: tabular),
                      ),
                      const TextSpan(
                        text: 'ш',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  style: const TextStyle(height: 1.2),
                ),
                if (price != null) Money(price.total, style: const TextStyle(fontSize: 15)),
              ],
            ),
            if ((price?.discountPct ?? 0) > 0) Positioned(right: 0, bottom: 0, child: OffPill('−${price!.discountPct}%', size: 15)),
          ],
        ),
      ),
    );
  }
}
