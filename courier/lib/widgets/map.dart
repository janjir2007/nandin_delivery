import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'icons.dart';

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
