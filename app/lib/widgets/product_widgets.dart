import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../models.dart';
import '../screens/product_screen.dart';
import '../screens/ts_screens.dart';
import '../state.dart';
import '../theme.dart';
import 'art.dart';
import 'icons.dart';
import 'motion.dart';
import 'ui.dart';

/// Барааны үндсэн үнэ (каталогоос): "39,900₮ / кг"
class PriceText extends StatelessWidget {
  final Product product;
  final double size;
  const PriceText(this.product, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: money(product.price),
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: size, fontFeatures: tabular),
        ),
        if (product.byKg)
          const TextSpan(
            text: ' / кг',
            style: TextStyle(color: C.mute, fontSize: 14),
          ),
      ],
    ),
    maxLines: 1,
  );
}

/// Барааны хуудас нээнэ (Цагаан сарын бараа бол Цагаан сарын хуудас)
void openProduct(BuildContext context, Product p) {
  if (p.isTs) {
    openTsProduct(context, p);
  } else {
    push<void>(context, ProductScreen(product: p));
  }
}

/// "+": шууд сагслах. Кг-аар зарах бараа бол барааны хуудас нээнэ (жинлэх).
class PlusButton extends StatelessWidget {
  final Product product;
  final GlobalKey picKey;
  final bool inline;
  const PlusButton({super.key, required this.product, required this.picKey, this.inline = false});

  void _quick(BuildContext context) {
    final cart = CartScope.read(context);
    final p = product;
    if (p.byKg) {
      openProduct(context, p);
      return;
    }
    cart.add(CartLine(product: p, options: p.defaultOptions, quantity: 1, kg: 1));
    CartFly.start(context, CartFly.rectOf(picKey), SizedBox.expand(child: ProductImage(p)));
    AppScope.read(context).showMessage('${p.name} сагсанд нэмэгдлээ');
  }

  @override
  Widget build(BuildContext context) {
    if (!product.inStock) return const SizedBox.shrink();
    final q = CartScope.of(context).inCart(product);
    final has = q > 0;
    final bg = has ? C.red : (inline ? C.rose : Colors.white);
    final fg = has ? Colors.white : (inline ? C.red : C.ink);
    return Pressable(
      onTap: () => _quick(context),
      label: '${product.name} сагсанд нэмэх${has ? ', сагсанд $q' : ''}',
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(15),
          boxShadow: inline || has ? null : const [BoxShadow(color: Color(0x2E26110F), blurRadius: 12, offset: Offset(0, 4))],
        ),
        alignment: Alignment.center,
        child: has
            ? (product.unit == 'piece'
                  ? Text(
                      '$q',
                      style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontFeatures: tabular),
                    )
                  : AppIcon('check', size: 20, color: fg))
            : AppIcon('plus', size: 21, color: fg),
      ),
    );
  }
}

/// .pc: хэвтээ жагсаалтын карт (164 өргөн)
class ProductCard extends StatefulWidget {
  final Product product;
  const ProductCard(this.product, {super.key});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  final _pic = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return SizedBox(
      width: 164,
      child: Stack(
        children: [
          Pressable(
            onTap: () => openProduct(context, p),
            label: '${p.name}, ${money(p.price)}${p.byKg ? ' кг' : ''}${p.inStock ? '' : ', дууссан'}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductPic(p, key: _pic, height: 134),
                const SizedBox(height: 10),
                Text(
                  p.name,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.25),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                PriceText(p),
              ],
            ),
          ),
          Positioned(
            right: 8,
            top: 82,
            child: PlusButton(product: p, picKey: _pic),
          ),
        ],
      ),
    );
  }
}

/// .li: жагсаалтын мөр (зураг, нэр, тайлбар, үнэ, +)
class ProductLine extends StatefulWidget {
  final Product product;
  const ProductLine(this.product, {super.key});

  @override
  State<ProductLine> createState() => _ProductLineState();
}

class _ProductLineState extends State<ProductLine> {
  final _pic = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              onTap: () => openProduct(context, p),
              label: '${p.name}, ${money(p.price)}${p.byKg ? ' кг' : ''}${p.inStock ? '' : ', дууссан'}',
              child: Row(
                children: [
                  ProductPic(p, key: _pic, width: 92, height: 78, radius: 17, showTag: false),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.25)),
                        Text(p.inStock ? p.subtitle : 'Дууссан', style: muteS, maxLines: 1, overflow: TextOverflow.ellipsis),
                        PriceText(p),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          PlusButton(product: p, picKey: _pic, inline: true),
        ],
      ),
    );
  }
}
