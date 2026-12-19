import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'history_screen.dart';
import 'orders_screens.dart';

/// Доод цэсний өндөр (.hasnav: 88 + доод зай)
double navSpace(BuildContext context) => MediaQuery.paddingOf(context).bottom + 10 + 88;

/// demo knav: Захиалга, Замд, Түүх. Апп нээлттэй үед 15 секунд тутам шинэчилнэ.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late final CourierState _state = CourierScope.read(context);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _state.startPolling();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _state.refreshAll();
        _state.startPolling();
      },
      onHide: _state.stopPolling,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _state.stopPolling();
    super.dispose();
  }

  Widget _root(int i) => switch (i) {
    CourierState.jobsTab => const JobsScreen(),
    CourierState.runTab => const RunScreen(),
    _ => const HistoryScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayDark,
      child: PopScope(
        canPop: app.tab == CourierState.jobsTab,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) app.goTab(CourierState.jobsTab);
        },
        child: Scaffold(
          backgroundColor: C.bg,
          body: Stack(
            children: [
              Positioned.fill(
                child: _TabFade(
                  index: app.tab,
                  child: IndexedStack(
                    index: app.tab,
                    children: [for (var i = 0; i < 3; i++) TickerMode(enabled: app.tab == i, child: _root(i))],
                  ),
                ),
              ),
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
              Positioned(left: 16, right: 16, bottom: bottom + 10, child: const _BottomNav()),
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

/// .nav (demo knav)
class _BottomNav extends StatelessWidget {
  const _BottomNav();

  static const _items = [('bag', 'Захиалга'), ('bike', 'Замд'), ('clock', 'Түүх')];

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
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
                label: _items[i].$2,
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
                          AppIcon(_items[i].$1, color: app.tab == i ? C.red : C.mute),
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

/// Анх ачаалж байх / ачаалж чадаагүй үед харуулах (өгөгдөлтэй бол null)
Widget? loadState(CourierState app, List<Scope> scopes, VoidCallback onRetry) {
  final lists = scopes.map(app.list).toList();
  if (lists.every((l) => l.loaded)) return null;
  final ApiException? error = lists.map((l) => l.error).nonNulls.firstOrNull;
  return error == null ? const Loading() : ErrorView(error: error, onRetry: onRetry);
}

/// Өмнөх өгөгдөл байгаа ч шинэчилж чадаагүй бол алдааны мессеж
String? staleError(CourierState app, List<Scope> scopes) => scopes.map(app.list).map((l) => l.error?.message).nonNulls.firstOrNull;

/// Табын хуудас (.scr.pad.tp.hasnav): [header] + pull-to-refresh жагсаалт
class TabPage extends StatelessWidget {
  final Widget header;
  final List<Scope> scopes;
  final List<Widget> children;
  final Widget empty;
  final double gap;

  const TabPage({super.key, required this.header, required this.scopes, required this.children, required this.empty, this.gap = 14});

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    Future<void> reload() => Future.wait(scopes.map(app.refresh));
    final status = loadState(app, scopes, reload);
    final stale = staleError(app, scopes);

    final Widget body;
    if (status != null) {
      body = SliverFillRemaining(hasScrollBody: false, child: Center(child: status));
    } else if (children.isEmpty) {
      body = SliverToBoxAdapter(child: empty);
    } else {
      body = SliverList.separated(
        itemCount: children.length,
        separatorBuilder: (_, _) => SizedBox(height: gap),
        itemBuilder: (_, i) => Stagger(index: i, child: children[i]),
      );
    }

    return RefreshIndicator(
      color: C.red,
      onRefresh: reload,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(18, top + 6, 18, gap),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  if (status == null && stale != null) ...[const SizedBox(height: 12), StaleBanner(error: stale, onRetry: reload)],
                ],
              ),
            ),
          ),
          SliverPadding(padding: EdgeInsets.fromLTRB(18, 0, 18, navSpace(context)), sliver: body),
        ],
      ),
    );
  }
}

/// Хуучин жагсаалт харагдаж байхад холболт тасарсан
class StaleBanner extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const StaleBanner({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(color: C.note, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          Expanded(child: Text(error, style: const TextStyle(fontSize: 14, height: 1.35, color: C.deep))),
          const SizedBox(width: 8),
          MiniBtn('Дахин оролдох', onTap: onRetry),
        ],
      ),
    ),
  );
}
