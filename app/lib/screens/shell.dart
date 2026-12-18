import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/art.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'menu_screens.dart';
import 'order_screens.dart';
import 'profile_screens.dart';

/// Табын хуудасны доод зай: доод цэс (+ сагсны товч)
double tabBottomPad(BuildContext context) {
  final cart = CartScope.of(context);
  return MediaQuery.paddingOf(context).bottom + 10 + (cart.normal.isEmpty ? 88 : 156);
}

/// 4 таб (Нүүр, Цэс, Захиалга, Профайл). Дэлгэрэнгүй хуудсууд root navigator дээр бүтэн дэлгэцээр нээгдэнэ.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _visited = <int>{AppState.homeTab};
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        final app = AppScope.read(context);
        app.refreshSettings();
        if (app.loggedIn) {
          app.refreshActive();
          app.refreshUnread();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Widget _root(int i) => switch (i) {
    AppState.homeTab => const HomeScreen(),
    AppState.menuTab => const MenuScreen(),
    AppState.ordersTab => const OrdersScreen(),
    _ => const ProfileScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    _visited.add(app.tab);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: app.tab == AppState.homeTab ? overlayLight : overlayDark,
      child: PopScope(
        canPop: app.tab == AppState.homeTab,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) app.goTab(AppState.homeTab);
        },
        child: Scaffold(
          backgroundColor: C.bg,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              Positioned.fill(
                child: _TabFade(
                  index: app.tab,
                  child: IndexedStack(
                    index: app.tab,
                    children: [
                      for (var i = 0; i < 4; i++) _visited.contains(i) ? TickerMode(enabled: app.tab == i, child: _root(i)) : const SizedBox.shrink(),
                    ],
                  ),
                ),
              ),
              if (!keyboard) ...[
                // Доод цэсний ард бүдэгрэх (demo .phone:has(.nav)::after)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 118 + bottom,
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00FFF7F4), C.bg],
                          stops: [0, .78],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(left: 16, right: 16, bottom: bottom + 10 + 78, child: const CartPill()),
                Positioned(left: 16, right: 16, bottom: bottom + 10, child: const _BottomNav()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Таб солиход fade (demo nx-fd)
class _TabFade extends StatefulWidget {
  final int index;
  final Widget child;
  const _TabFade({required this.index, required this.child});

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);

  @override
  void didUpdateWidget(_TabFade old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    return FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween<double>(begin: .985, end: 1).animate(a), child: widget.child),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav();

  static const _items = [('home', 'Нүүр'), ('find', 'Цэс'), ('list', 'Захиалга'), ('me', 'Профайл')];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final still = reduceMotion(context);
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x334A0611), blurRadius: 30, offset: Offset(0, 10)),
          BoxShadow(color: Color(0x264A0611), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: Semantics(
                selected: app.tab == i,
                button: true,
                label: _items[i].$2 + (i == AppState.ordersTab && app.active.isNotEmpty ? ', ${app.active.length} идэвхтэй' : ''),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => app.goTab(i),
                  child: AnimatedContainer(
                    duration: still ? Duration.zero : const Duration(milliseconds: 180),
                    height: 50,
                    decoration: BoxDecoration(color: app.tab == i ? C.rose : Colors.transparent, borderRadius: BorderRadius.circular(21)),
                    child: ExcludeSemantics(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AppIcon(_items[i].$1, color: app.tab == i ? C.red : C.mute),
                              if (i == AppState.ordersTab && app.active.isNotEmpty) Positioned(top: -4, right: -9, child: Badge2(app.active.length)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _items[i].$2,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.1,
                              color: app.tab == i ? C.red : C.mute,
                              fontWeight: app.tab == i ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// .cpill: "Сагс (n)", сүүлийн 3 барааны зураг, серверийн тооцсон дүн
class CartPill extends StatefulWidget {
  const CartPill({super.key});

  @override
  State<CartPill> createState() => _CartPillState();
}

class _CartPillState extends State<CartPill> {
  final _target = GlobalKey(debugLabel: 'cartTarget');

  @override
  void initState() {
    super.initState();
    CartFly.register(_target);
  }

  @override
  void dispose() {
    CartFly.unregister(_target);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartScope.of(context);
    final b = cart.normal;
    if (b.isEmpty) return const SizedBox.shrink();
    final last = b.lines.length > 3 ? b.lines.sublist(b.lines.length - 3) : b.lines;
    return SlideUpIn(
      child: ValueListenableBuilder<int>(
        valueListenable: cart.pulse,
        builder: (context, pulse, child) => Pop(trigger: pulse, scale: 1.05, child: child!),
        child: Pressable(
          onTap: () => push<void>(context, const CartScreen(type: 'normal')),
          label: 'Сагс, ${b.count} бараа',
          child: Container(
            height: 62,
            padding: const EdgeInsets.fromLTRB(9, 0, 18, 0),
            decoration: BoxDecoration(
              color: C.ink,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [BoxShadow(color: Color(0x4D26110F), blurRadius: 26, offset: Offset(0, 12))],
            ),
            child: Row(
              children: [
                // Зургууд 14px давхцана (demo .thumbs span{margin-left:-14px})
                SizedBox(
                  key: _target,
                  width: 44 + 30.0 * (last.length - 1),
                  height: 44,
                  child: Stack(
                    children: [
                      for (var i = 0; i < last.length; i++)
                        Positioned(
                          left: 30.0 * i,
                          top: 0,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: categoryColor(last[i].product.category),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: C.ink, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            alignment: Alignment.center,
                            child: ProductImage(last[i].product, width: 40),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Сагс (${b.count})',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
                if (b.preview != null)
                  Money(
                    b.preview!.subtotal,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  )
                else if (b.loading)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
