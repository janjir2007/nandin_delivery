import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// reference/demo.html-ийн SVG зураг (assets/art/<key>.svg, viewBox 200×150)
class Art extends StatelessWidget {
  final String artKey;
  final double? width;
  final double? height;

  const Art(this.artKey, {super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SvgPicture.asset('assets/art/$artKey.svg', width: width, height: height),
  );
}
