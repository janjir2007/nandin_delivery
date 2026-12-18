import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/art.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/product_widgets.dart';
import '../widgets/ui.dart';
import 'shell.dart';

/// Ангиллын гарчиг, тайлбар, зураг (demo bigs)
const categoryInfo = {
  'hot': ('Халуун хоол', 'Пицца, шарсан тахиа, бургер', 'pzp'),
  'frozen': ('Хөлдөөсөн хоол', 'Бууз, банш гэртээ жигнэх', 'fbuuz'),
  'raw': ('Шинэ мах', 'Үхэр, хонь, тахиа, гахай, адуу', 'steak'),
};

/// Цэс таб: хайлт; хоосон бол Халуун / Хөлдөөсөн / Шинэ мах том товчнууд
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _q = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final q = _q.text.trim().toLowerCase();
    final results = q.isEmpty
        ? const <Product>[]
        : app.products.where((p) => !p.isTs && '${p.name} ${p.subtitle}'.toLowerCase().contains(q)).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: Material(
        color: C.bg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 6, 18, 12),
              child: Semantics(header: true, child: Text('Цэс', style: heading(28))),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: SearchField(controller: _q, focus: _focus, hint: 'Бүх бараанаас хайх', label: 'Бараа хайх', onChanged: (_) => setState(() {})),
            ),
            Expanded(
              child: !app.catalogLoaded && app.catalogError != null
                  ? ErrorView(error: app.catalogError!, onRetry: app.loadCatalog)
                  : !app.catalogLoaded
                  ? const Loading()
                  : ListView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(18, 0, 18, tabBottomPad(context)),
                      children: q.isEmpty
                          ? [
                              for (final (i, k) in categoryInfo.keys.indexed) ...[
                                if (i > 0) const SizedBox(height: 12),
                                Stagger(
                                  index: i,
                                  child: BigCategoryButton(category: k),
                                ),
                              ],
                            ]
                          : results.isEmpty
                          ? const [EmptyState(art: 'pzp', title: 'Ийм бараа олдсонгүй', text: 'Өөр үгээр хайж үзнэ үү.')]
                          : [for (final (i, p) in results.indexed) Stagger(index: i, child: ProductLine(p))],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// .find: хайлтын талбар
class SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final String label;
  final ValueChanged<String>? onChanged;
  final String icon;
  final int? maxLength;

  const SearchField({
    super.key,
    required this.controller,
    required this.focus,
    required this.hint,
    required this.label,
    this.onChanged,
    this.icon = 'find',
    this.maxLength,
  });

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
        AppIcon(icon, size: 21, color: C.mute),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            onChanged: onChanged,
            maxLength: maxLength,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(color: C.mute),
              isDense: true,
              counterText: '',
              semanticCounterText: '',
              labelText: null,
            ),
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    ),
  );
}

/// .bg1: том ангиллын товч
class BigCategoryButton extends StatelessWidget {
  final String category;
  const BigCategoryButton({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final info = categoryInfo[category]!;
    return Pressable(
      onTap: () => push<void>(context, CategoryScreen(category: category)),
      label: info.$1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 164),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: categoryColor(category), borderRadius: BorderRadius.circular(30)),
        child: Stack(
          children: [
            Positioned(right: -22, bottom: 2, width: 212, child: Art(info.$3)),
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
                      child: Text(info.$1, style: heading(31).copyWith(height: 1.02, fontWeight: FontWeight.w800)),
                    ),
                    SizedBox(width: 150, child: Text(info.$2, style: const TextStyle(fontSize: 15, height: 1.35))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Нэг ангиллын хуудас: өнгөт толгой + шүүлтүүр chip + жагсаалт
class CategoryScreen extends StatefulWidget {
  final String category;
  const CategoryScreen({super.key, required this.category});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  int _filter = -1;

  List<String> get _chips => switch (widget.category) {
    'hot' => const ['Бүгд', 'Пицца', 'Тахиа'],
    'raw' => const ['Бүгд', 'Үхэр', 'Хонь', 'Тахиа', 'Гахай', 'Адуу'],
    _ => const [],
  };

  static const _animalOrder = ['cow', 'sheep', 'chicken', 'pig'];

  bool _match(Product p) {
    if (_filter < 0) return true;
    if (widget.category == 'hot') return (_filter == 0) == isPizza(p);
    if (widget.category == 'raw') return _filter < 4 ? p.animal == _animalOrder[_filter] : p.animal == null;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final info = categoryInfo[widget.category]!;
    final list = app.inCategory(widget.category).where(_match).toList();
    final chips = _chips;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: Scaffold(
        backgroundColor: C.bg,
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.only(bottom: tabBottomPad(context)),
              children: [
                Container(
                  constraints: BoxConstraints(minHeight: MediaQuery.paddingOf(context).top + 178),
                  padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 60, 20, 44),
                  color: categoryColor(widget.category),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(right: -36, bottom: -22, width: 202, child: Art(info.$3)),
                      SizedBox(
                        width: 200,
                        child: Semantics(header: true, child: Text(info.$1, style: heading(34).copyWith(height: 1.02))),
                      ),
                    ],
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -26),
                  child: Container(
                    padding: const EdgeInsets.only(top: 16),
                    decoration: const BoxDecoration(
                      color: C.bg,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (chips.isNotEmpty)
                          SizedBox(
                            height: 54,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                              itemCount: chips.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 8),
                              itemBuilder: (_, i) => _FilterChip(chips[i], selected: _filter == i - 1, onTap: () => setState(() => _filter = i - 1)),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: list.isEmpty
                              ? const EmptyState(art: 'steak', title: 'Ийм бараа олдсонгүй', text: 'Өөр ангиллаас сонгоно уу.')
                              : Column(
                                  key: ValueKey(_filter),
                                  children: [for (final (i, p) in list.indexed) Stagger(index: i, child: ProductLine(p))],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(left: 16, top: MediaQuery.paddingOf(context).top + 2, child: const BackCircle()),
            Positioned(left: 16, right: 16, bottom: MediaQuery.paddingOf(context).bottom + 16, child: const CartPill()),
          ],
        ),
      ),
    );
  }
}

/// .chips.sub: сонгосон нь улаан
class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip(this.label, {required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    selected: selected,
    label: label,
    child: Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? C.red : Colors.white,
        border: Border.all(color: selected ? C.red : C.line, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: selected ? Colors.white : C.ink),
      ),
    ),
  );
}

/// Дуртай бараа
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = app.products.where((p) => app.favorites.contains(p.id)).toList();
    return Scaffold(
      backgroundColor: C.bg,
      body: Stack(
        children: [
          Column(
            children: [
              const PageHeader('Дуртай бараа'),
              Expanded(
                child: list.isEmpty
                    ? const SingleChildScrollView(
                        child: EmptyState(art: 'pzp', title: 'Дуртай бараа алга', text: 'Барааны зүрхэн дээр дарж энд хадгална.'),
                      )
                    : ListView(
                        padding: EdgeInsets.fromLTRB(18, 0, 18, tabBottomPad(context)),
                        children: [for (final (i, p) in list.indexed) Stagger(index: i, child: ProductLine(p))],
                      ),
              ),
            ],
          ),
          Positioned(left: 16, right: 16, bottom: MediaQuery.paddingOf(context).bottom + 16, child: const CartPill()),
        ],
      ),
    );
  }
}
