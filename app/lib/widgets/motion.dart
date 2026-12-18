import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Системийн "Reduce motion" (route-ийн хугацаа гэх мэт context-гүй газар)
bool get systemReduceMotion => WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

/// Урагш орох хуудас баруунаас гулсаж (34%), доорх хуудас зүүн тийш (−26%) бүдгэрнэ.
/// Буцахад эсрэгээр: доорх хуудас зүүнээс гулсаж ирнэ (demo nx-fw / nx-bk).
class SlideRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;

  SlideRoute({required this.builder, super.settings});

  @override
  Duration get transitionDuration => systemReduceMotion ? Duration.zero : const Duration(milliseconds: 340);

  @override
  Duration get reverseTransitionDuration => systemReduceMotion ? Duration.zero : const Duration(milliseconds: 300);

  @override
  bool get opaque => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) => builder(context);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (reduceMotion(context)) return child;
    final a = CurvedAnimation(parent: animation, curve: ease, reverseCurve: ease.flipped);
    final s = CurvedAnimation(parent: secondaryAnimation, curve: ease, reverseCurve: ease.flipped);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-.26, 0)).animate(s),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(s),
        child: SlideTransition(
          position: Tween(begin: const Offset(.34, 0), end: Offset.zero).animate(a),
          child: FadeTransition(opacity: a, child: child),
        ),
      ),
    );
  }
}

Future<T?> push<T>(BuildContext context, Widget page, {String? name}) => Navigator.of(context, rootNavigator: true).push<T>(
  SlideRoute(
    builder: (_) => page,
    settings: RouteSettings(name: name),
  ),
);

/// Жагсаалтын мөрүүд 40ms зайтай дараалан гарна (эхний 10 мөр, demo .stg)
class Stagger extends StatefulWidget {
  final int index;
  final Widget child;
  const Stagger({super.key, required this.index, required this.child});

  @override
  State<Stagger> createState() => _StaggerState();
}

class _StaggerState extends State<Stagger> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context) || widget.index >= 10) {
      _c.value = 1;
    } else {
      _timer = Timer(Duration(milliseconds: 90 + widget.index * 40), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: ease);
    return AnimatedBuilder(
      animation: a,
      builder: (_, child) => Opacity(
        opacity: .3 + .7 * a.value,
        child: Transform.translate(offset: Offset(0, 8 * (1 - a.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

/// [trigger] өөрчлөгдөхөд "pop" (1 → [scale] → 1). Зүрх, төлөвийн алхам, сагсны товч.
class Pop extends StatefulWidget {
  final Object? trigger;
  final double scale;
  final Widget child;
  const Pop({super.key, required this.trigger, this.scale = 1.3, required this.child});

  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void didUpdateWidget(Pop old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = _c.value;
        final k = t < .5 ? Curves.easeOut.transform(t * 2) : 1 - Curves.easeIn.transform((t - .5) * 2);
        return Transform.scale(scale: 1 + (widget.scale - 1) * k, child: child);
      },
      child: widget.child,
    );
  }
}

/// Анх гарахдаа доороос (40px) гулсаж, тодорно (сагсны товч)
class SlideUpIn extends StatefulWidget {
  final Widget child;
  const SlideUpIn({super.key, required this.child});

  @override
  State<SlideUpIn> createState() => _SlideUpInState();
}

class _SlideUpInState extends State<SlideUpIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed) {
      if (reduceMotion(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: ease);
    return AnimatedBuilder(
      animation: a,
      builder: (_, child) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, 40 * (1 - a.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

/// Товч дарахад 0.97 хүртэл жижгэрч, бүдгэрнэ (demo button:active)
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool selected;
  final bool button;

  const Pressable({super.key, required this.child, this.onTap, this.label, this.selected = false, this.button = true});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final still = reduceMotion(context);
    return Semantics(
      button: widget.button,
      enabled: enabled,
      selected: widget.selected,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        // Шошго өгсөн бол дотор талын текстийг давхар уншуулахгүй
        child: AnimatedOpacity(
          opacity: !enabled ? .45 : (_down ? .75 : 1),
          duration: const Duration(milliseconds: 90),
          child: AnimatedScale(
            scale: _down && !still ? .97 : 1,
            duration: still ? Duration.zero : const Duration(milliseconds: 120),
            curve: ease,
            child: widget.label != null ? ExcludeSemantics(child: widget.child) : widget.child,
          ),
        ),
      ),
    );
  }
}

/// Сагс руу нисэх зураг: эх байрлалаас сагсны товчны зураг руу (520ms, demo fly)
class CartFly {
  /// Сагсны товчнууд (shell болон дэлгэрэнгүй хуудас бүр өөрийн түлхүүртэй)
  static final _targets = <GlobalKey>[];

  static void register(GlobalKey key) => _targets.add(key);
  static void unregister(GlobalKey key) => _targets.remove(key);

  /// Одоо харагдаж буй хуудасны сагсны товч
  static Rect? currentTarget() {
    for (final k in _targets.reversed) {
      final ctx = k.currentContext;
      if (ctx == null) continue;
      final route = ModalRoute.of(ctx);
      if (route == null || route.isCurrent) return rectOf(k);
    }
    return null;
  }

  static Rect? rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  static void start(BuildContext context, Rect? source, Widget image) {
    if (source == null || reduceMotion(context)) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Flight(source: source, image: image, onDone: () => entry.remove()),
    );
    overlay.insert(entry);
  }
}

class _Flight extends StatefulWidget {
  final Rect source;
  final Widget image;
  final VoidCallback onDone;
  const _Flight({required this.source, required this.image, required this.onDone});

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  Rect? _target;

  @override
  void initState() {
    super.initState();
    // Сагсны товч энэ frame-д л гарч ирж магадгүй тул дараагийн frame-д хэмжинэ
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final size = MediaQuery.sizeOf(context);
      _target = CartFly.currentTarget() ?? Rect.fromCenter(center: Offset(size.width / 2, size.height - 120), width: 44, height: 44);
      _c.forward().whenComplete(widget.onDone);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.source;
    return Positioned(
      left: s.left,
      top: s.top,
      width: s.width,
      height: s.height,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final t = Curves.easeIn.transform(_c.value);
            final tg = _target;
            if (tg == null) return Opacity(opacity: 0, child: child);
            final end = tg.center - s.center;
            final mid = Offset(end.dx * .5, end.dy * .5 - 70);
            final Offset at;
            final double scale;
            if (t < .45) {
              final k = t / .45;
              at = Offset.lerp(Offset.zero, mid, k)!;
              scale = 1 - .2 * k;
            } else {
              final k = (t - .45) / .55;
              at = Offset.lerp(mid, end, k)!;
              scale = .8 - .64 * k;
            }
            return Transform.translate(
              offset: at,
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: widget.image,
        ),
      ),
    );
  }
}
