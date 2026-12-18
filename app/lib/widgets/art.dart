import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';

/// assets/art/-д байгаа зургийн түлхүүрүүд (demo-ийн art())
const artKeys = {
  'steak', 'pork', 'pchop', 'belly', 'leg', 'drum', 'breast', 'wing', 'tail', 'godon', 'shead', 'thigh', 'crice', 'burg', 'nugg', 'strip', //
  'bckt', 'pzp', 'pzm', 'pzc', 'pzb', 'pzh', 'pzu', 'pzq', 'pzg', 'fchi', 'fwin', 'roast', 'uvch', 'idee', 'uuts', 'loin', 'horse', 'ribs', //
  'cribs', 'pribs', 'mince', 'buuz', 'fbuuz', 'fbansh', 'khu', 'tsui', 'soup', 'gul',
};

/// Ангиллын орлох зураг (түлхүүр олдохгүй үед)
String fallbackArt(String category) => switch (category) {
  'hot' => 'pzp',
  'frozen' => 'fbuuz',
  'ts' => 'uuts',
  _ => 'steak',
};

/// demo-ийн SVG зураг (viewBox 200×150)
class Art extends StatelessWidget {
  final String artKey;
  final double? width;
  final double? height;
  final BoxFit fit;

  const Art(this.artKey, {super.key, this.width, this.height, this.fit = BoxFit.contain});

  @override
  Widget build(BuildContext context) {
    final key = artKeys.contains(artKey) ? artKey : 'steak';
    return ExcludeSemantics(
      child: SvgPicture.asset('assets/art/$key.svg', width: width, height: height, fit: fit),
    );
  }
}

/// Барааны зураг: /uploads/... бол серверээс, эс бөгөөс image түлхүүрээр asset-аас.
class ProductImage extends StatelessWidget {
  final Product product;
  final double? width;
  final double? height;

  const ProductImage(this.product, {super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final image = product.image;
    if (image.startsWith('/uploads/')) {
      final api = AppScope.read(context).api;
      return Image.network(
        api.fileUrl(image),
        width: width,
        height: height,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => Art(fallbackArt(product.category), width: width, height: height),
      );
    }
    return Art(artKeys.contains(image) ? image : fallbackArt(product.category), width: width, height: height);
  }
}

/// .pic: ангиллын өнгөтэй дэвсгэр дээр зураг, дууссан бол "Дууссан" шошго, зураг бүдэг
class ProductPic extends StatelessWidget {
  final Product product;
  final double? width;
  final double height;
  final double radius;
  final bool showTag;

  const ProductPic(this.product, {super.key, this.width, required this.height, this.radius = 20, this.showTag = true});

  @override
  Widget build(BuildContext context) {
    final out = !product.inStock;
    final uploaded = product.image.startsWith('/uploads/');
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        color: categoryColor(product.category),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: out ? .35 : 1,
                child: uploaded ? ProductImage(product) : FractionallySizedBox(widthFactor: .88, child: ProductImage(product)),
              ),
            ),
            if (out && showTag)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9)),
                  child: const Text('Дууссан', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
