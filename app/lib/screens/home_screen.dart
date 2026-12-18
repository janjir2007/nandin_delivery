import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/animal_picker.dart';
import '../widgets/art.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/product_widgets.dart';
import '../widgets/ui.dart';
import 'auth_screens.dart';
import 'menu_screens.dart';
import 'order_screens.dart';
import 'profile_screens.dart';
import 'shell.dart';
import 'ts_screens.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _pager = PageController();
  int _an = 0;

  /// Амьтан бүрийн сонгосон барааны id
  final _picked = <String, int>{};

  /// Сонгосон chip: харагдахгүй байвал хажуу тийш гүйлгэнэ
  final _selChip = GlobalKey();
  int? _shownChip;

  void _revealChip(int? id) {
    if (id == null || id == _shownChip) return;
    _shownChip = id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selChip.currentContext;
      if (ctx == null || !mounted) return;
      final d = reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 300);
      // Дээш доош гүйлгэхгүй: зөвхөн chip хажуу талаас гарсан бол
      Scrollable.ensureVisible(ctx, duration: d, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      Scrollable.ensureVisible(ctx, duration: d, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    });
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _kind(int i) {
    setState(() => _an = i);
    if (reduceMotion(context)) {
      _pager.jumpToPage(i);
    } else {
      _pager.animateToPage(i, duration: const Duration(milliseconds: 420), curve: ease);
    }
  }

  List<Product> _animalProducts(AppState app, String key) => app.products.where((p) => p.category == 'raw' && p.animal == key).toList();

  Product? _selected(AppState app, String key) {
    final list = _animalProducts(app, key);
    if (list.isEmpty) return null;
    final id = _picked[key];
    final cuts = diagramCuts(key);
    return list.firstWhere(
      (p) => p.id == id,
      orElse: () => cuts.map((c) => list.where((p) => p.cut == c).firstOrNull).nonNulls.firstOrNull ?? list.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (!app.catalogLoaded) {
      return Scaffold(
        backgroundColor: C.bg,
        body: app.catalogError != null ? ErrorView(error: app.catalogError!, onRetry: app.loadCatalog) : const Loading(),
      );
    }
    final animals = app.animals.where((a) => _animalProducts(app, a.key).isNotEmpty).toList();
    if (_an >= animals.length) _an = 0;
    return RefreshIndicator(
      color: C.red,
      onRefresh: () async {
        await app.loadCatalog();
        if (app.loggedIn) await app.refreshAccount();
      },
      child: ListView(
        padding: EdgeInsets.only(bottom: tabBottomPad(context)),
        children: [
          _hero(app, animals),
          Transform.translate(offset: const Offset(0, -26), child: _sheet(app)),
        ],
      ),
    );
  }

  Widget _hero(AppState app, List<Animal> animals) {
    final a = animals.isEmpty ? null : animals[_an];
    final sel = a == null ? null : _selected(app, a.key);
    const pad = EdgeInsets.symmetric(horizontal: 18);
    return Container(
      padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 4, 0, 44),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment(-.17, -1), end: Alignment(.17, 1), colors: [C.heroTop, C.heroBottom]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Аль хэсгийг нь авах вэ?', style: heading(21.5, color: Colors.white)),
                  ),
                ),
                IconBtn('heart', label: 'Дуртай бараа', bg: C.maroon, color: Colors.white, onTap: () => _favorites(app)),
                const SizedBox(width: 8),
                IconBtn(
                  'bell',
                  label: 'Мэдэгдэл${app.unread > 0 ? ', ${app.unread} шинэ' : ''}',
                  bg: C.maroon,
                  color: Colors.white,
                  badge: app.unread > 0 ? Badge2(app.unread, bg: C.hot, fg: C.ink) : null,
                  onTap: () => app.loggedIn ? push<void>(context, const NotificationsScreen()) : startLogin(context),
                ),
              ],
            ),
          ),
          if (animals.isNotEmpty) ...[
            Padding(
              padding: pad,
              child: KindTabs(names: animals.map((x) => x.name).toList(), selected: _an, onSelect: _kind),
            ),
            const SizedBox(height: 2),
            LayoutBuilder(
              builder: (context, box) => SizedBox(
                height: AnimalDiagram.heightFor(box.maxWidth - 16),
                child: PageView.builder(
                  controller: _pager,
                  itemCount: animals.length,
                  onPageChanged: (i) => setState(() => _an = i),
                  itemBuilder: (context, i) {
                    final x = animals[i];
                    final s = _selected(app, x.key);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: ExcludeSemantics(
                        excluding: i != _an,
                        child: AnimalDiagram(
                          animal: x.key,
                          name: x.name,
                          selectedCut: s?.cut,
                          available: _animalProducts(app, x.key).map((p) => p.cut).toSet(),
                          onCut: (cut) {
                            final p = _animalProducts(app, x.key).where((p) => p.cut == cut).firstOrNull;
                            if (p != null) setState(() => _picked[x.key] = p.id);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            _cuts(app, a!, sel),
            if (sel != null) Padding(padding: pad, child: _pick(sel)),
          ],
        ],
      ),
    );
  }

  /// .cuts: тухайн амьтны бүх хэсэг
  Widget _cuts(AppState app, Animal a, Product? sel) {
    final list = _animalProducts(app, a.key);
    _revealChip(sel?.id);
    return SizedBox(
      height: 60,
      child: Semantics(
        label: '${a.name}, бүх төрөл',
        child: ListView.separated(
          key: PageStorageKey('cuts-${a.key}'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final p = list[i];
            final on = p.id == sel?.id;
            return Pressable(
              key: on ? _selChip : null,
              selected: on,
              label: cutChipLabel(p),
              onTap: () => setState(() => _picked[a.key] = p.id),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? C.hot : C.maroon, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  cutChipLabel(p),
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: on ? C.ink : C.chipText),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// .pick: сонгосон хэсэг → "Жинлэх"
  Widget _pick(Product p) => Pressable(
    onTap: () => openProduct(context, p),
    label: '${p.name}, ${money(p.price)} кг, ${p.inStock ? 'жинлэх' : 'дууссан'}',
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x5943050F), blurRadius: 26, offset: Offset(0, 12))],
      ),
      child: Row(
        children: [
          Container(
            width: 74,
            height: 62,
            decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.all(4),
            child: ProductImage(p),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.2)),
                PriceText(p),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
            decoration: BoxDecoration(color: p.inStock ? C.red : const Color(0xFFECE0DC), borderRadius: BorderRadius.circular(15)),
            child: Text(
              p.inStock ? 'Жинлэх' : 'Дууссан',
              style: TextStyle(color: p.inStock ? Colors.white : C.ink, fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
        ],
      ),
    ),
  );

  void _favorites(AppState app) {
    if (!app.loggedIn) {
      startLogin(context);
      return;
    }
    push<void>(context, const FavoritesScreen());
  }

  Widget _sheet(AppState app) {
    final s = app.settings;
    final hot = app.inCategory('hot')..sort((a, b) => (b.featured ? 1 : 0) - (a.featured ? 1 : 0));
    final frozen = app.inCategory('frozen')..sort((a, b) => (b.featured ? 1 : 0) - (a.featured ? 1 : 0));
    final other = app.inCategory('raw').where((p) => p.animal == null).toList();
    final tsOn = app.inCategory('ts').isNotEmpty && tsDays(app.settings, DateTime.now()).isNotEmpty;
    return Container(
      padding: const EdgeInsets.only(top: 20),
      decoration: const BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!s.openNow) ShutNotice(settings: s),
          if (app.active.isNotEmpty) _actives(app.active),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                for (final (i, c) in const [
                  ('hot', 'Халуун хоол', 'pzp'),
                  ('frozen', 'Хөлдөөсөн', 'fbuuz'),
                  ('raw', 'Шинэ мах', 'steak'),
                ].indexed) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: _catTile(c.$1, c.$2, c.$3))],
              ],
            ),
          ),
          if (tsOn) _tsBanner(),
          if (hot.isNotEmpty) ...[_sec('Халуунаар нь'), _row(hot)],
          if (frozen.isNotEmpty) ...[_sec('Хөргөгчиндөө нөөцлөх'), _row(frozen)],
          if (other.isNotEmpty) ...[
            _sec('Бусад мах', bottom: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                children: [for (final (i, p) in other.indexed) Stagger(index: i, child: ProductLine(p))],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sec(String t, {double bottom = 12}) => Padding(
    padding: EdgeInsets.fromLTRB(18, 26, 18, bottom),
    child: Semantics(header: true, child: Text(t, style: heading(20))),
  );

  Widget _row(List<Product> list) => SizedBox(
    height: 134 + 10 + 40 + 40,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, i) => Stagger(index: i, child: ProductCard(list[i])),
    ),
  );

  Widget _catTile(String key, String label, String art) => Pressable(
    onTap: () => push<void>(context, CategoryScreen(category: key)),
    label: label,
    child: Container(
      height: 126,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: categoryColor(key), borderRadius: BorderRadius.circular(20)),
      child: Stack(
        children: [
          Positioned(
            left: 12,
            top: 12,
            right: 12,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, height: 1.15)),
          ),
          Positioned(left: -12, right: -12, bottom: -8, child: Art(art)),
        ],
      ),
    ),
  );

  Widget _tsBanner() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
    child: Pressable(
      onTap: () => push<void>(context, const TsScreen()),
      label: 'Цагаан сарын захиалга',
      child: Container(
        constraints: const BoxConstraints(minHeight: 146),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment(-.8, -1), end: Alignment(.8, 1), colors: [Color(0xFF2763B0), Color(0xFF133A73)]),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Stack(
          children: [
            const Positioned(right: -8, bottom: 8, width: 172, child: Art('idee')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 190,
                    child: Text('Цагаан сарын захиалга', style: heading(23, color: Colors.white).copyWith(height: 1.1)),
                  ),
                  const SizedBox(height: 8),
                  const SizedBox(
                    width: 170,
                    child: Text('Ууц, өвчүү, бууз, баншаа урьдчилан захиал', style: TextStyle(fontSize: 14, color: C.blueText)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// .acts: идэвхтэй захиалгууд (шар карт)
  Widget _actives(List<Order> list) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth - 36;
      return SizedBox(
        height: 124,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final o = list[i];
            final idx = trackStep(o);
            return Align(
              alignment: Alignment.topCenter,
              widthFactor: 1,
              child: SizedBox(
                width: list.length > 1 ? w * .88 : w,
                child: Pressable(
                  onTap: () => push<void>(context, TrackScreen(orderId: o.id)),
                  label: '${orderTitle(o)}, захиалга №${o.number}',
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(color: C.hot, borderRadius: BorderRadius.circular(22)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(orderTitle(o), style: const TextStyle(fontWeight: FontWeight.w700, height: 1.25)),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              etaText(o),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '№${o.number}, ${o.items.map((x) => x.productName).join(', ')}',
                          style: const TextStyle(fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        ProgressBar(step: idx, on: C.ink, off: const Color(0x2E26110F)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
}

/// .shut: дэлгүүр хаалттай
class ShutNotice extends StatelessWidget {
  final ShopSettings settings;
  final EdgeInsets margin;
  const ShutNotice({super.key, required this.settings, this.margin = const EdgeInsets.fromLTRB(18, 0, 18, 18)});

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(20)),
    child: Row(
      children: [
        const AppIcon('clock', color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: settings.isOpen ? 'Одоо хаалттай, ${settings.openHour}:00-д нээнэ' : 'Дэлгүүр түр захиалга авахгүй байна',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: '\nАжлын цаг ${settings.hours}. Цагаан сарын урьдчилсан захиалга авна'),
              ],
            ),
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
          ),
        ),
      ],
    ),
  );
}

/// .prog: 5 алхамтай явц
class ProgressBar extends StatelessWidget {
  final int step;
  final Color on;
  final Color off;
  const ProgressBar({super.key, required this.step, this.on = C.red, this.off = C.line});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < 5; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 7,
            decoration: BoxDecoration(color: i <= step ? on : off, borderRadius: BorderRadius.circular(4)),
          ),
        ),
      ],
    ],
  );
}
