import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/icons.dart';
import '../widgets/map.dart';
import '../widgets/ui.dart';
import 'shell.dart';

// ---------- Авах захиалга (demo cour.jobs, scope=available) ----------

class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
    final s = app.staff;
    return TabPage(
      scopes: const [Scope.available],
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Semantics(header: true, child: Text('Авах захиалга', style: heading(28))),
          ),
          Row(
            children: [
              Expanded(
                child: Text(s == null ? 'King Tower' : '${s.name} (${s.code}), King Tower', style: mute, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 12),
              MiniBtn('Гарах', onTap: app.logout),
            ],
          ),
        ],
      ),
      empty: const EmptyState(art: 'fchi', title: 'Бэлэн захиалга алга', text: 'Дэлгүүр захиалга бэлдмэгц энд гарч ирнэ.'),
      children: [for (final o in app.available) JobCard(o, key: ValueKey('job-${o.id}'))],
    );
  }
}

/// Бэлэн захиалгын карт: №, цаг, хаяг, барааны тоо, авах дүн, "Авч явах"
class JobCard extends StatefulWidget {
  final Order order;
  const JobCard(this.order, {super.key});

  @override
  State<JobCard> createState() => _JobCardState();
}

class _JobCardState extends State<JobCard> {
  bool _busy = false;

  Future<void> _take() async {
    setState(() => _busy = true);
    await CourierScope.read(context).take(widget.order);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('№${o.number}', style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
              ),
              StatusPill(whenText(o)),
            ],
          ),
          const SizedBox(height: 10),
          _Address(o.addressText),
          const SizedBox(height: 10),
          Text('${o.itemCount} бүтээгдэхүүн', style: muteS),
          const SizedBox(height: 10),
          _AmountRow(o),
          const SizedBox(height: 10),
          Btn(
            'Авч явах',
            busy: _busy,
            onTap: _take,
            trailing: const AppIcon('go', size: 20, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _Address extends StatelessWidget {
  final String text;
  const _Address(this.text);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AppIcon('pin', size: 22, color: C.ink),
      const SizedBox(width: 12),
      Expanded(
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
      ),
    ],
  );
}

/// "Бэлнээр авах 64,800₮" / "Төлсөн, QPay 40,000₮"
class _AmountRow extends StatelessWidget {
  final Order order;
  final TextStyle style;
  const _AmountRow(this.order, {this.style = const TextStyle(fontWeight: FontWeight.w700)});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(collectLabel(order), style: style.copyWith(color: order.toCollect > 0 ? C.ink : C.ok))),
      const SizedBox(width: 12),
      Money(collectAmount(order), style: style),
    ],
  );
}

// ---------- Замд (demo cour.run, scope=mine) ----------

class RunScreen extends StatelessWidget {
  const RunScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
    Future<void> reload() => app.refresh(Scope.mine);
    final status = loadState(app, const [Scope.mine], reload);
    if (status != null) {
      return Padding(
        padding: EdgeInsets.only(bottom: navSpace(context)),
        child: Center(child: status),
      );
    }
    final o = app.run;
    if (o == null) {
      return RefreshIndicator(
        color: C.red,
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 6, 0, navSpace(context)),
          children: [
            EmptyState(
              art: 'fbuuz',
              title: 'Идэвхтэй хүргэлт алга',
              action: Btn('Захиалга авах', expand: false, onTap: () => app.goTab(CourierState.jobsTab)),
            ),
          ],
        ),
      );
    }
    final stale = staleError(app, const [Scope.mine]);
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: C.red,
            onRefresh: reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                DeliveryMap(progress: .6, moving: o.onTheWay, idle: o.ready),
                // .trk: газрын зургийн дээгүүр 30px гарсан бөөрөнхий хэсэг
                Transform.translate(
                  offset: const Offset(0, -30),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                    decoration: const BoxDecoration(
                      color: C.bg,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (stale != null) ...[StaleBanner(error: stale, onRetry: reload), const SizedBox(height: 12)],
                        if (app.mine.length > 1) ...[_RunPicker(current: o), const SizedBox(height: 12)],
                        RunDetails(o, key: ValueKey('run-${o.id}')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _RunFoot(o, key: ValueKey('foot-${o.id}-${o.status}')),
      ],
    );
  }
}

/// Хэд хэдэн хүргэлттэй үед: №-ээр сонгох
class _RunPicker extends StatelessWidget {
  final Order current;
  const _RunPicker({required this.current});

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in app.mine)
          Semantics(
            selected: o.id == current.id,
            child: Pressable(
              onTap: () => app.showRun(o.id),
              label: '№${o.number}',
              selected: o.id == current.id,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: o.id == current.id ? C.ink : C.pink, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  '№${o.number}',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: o.id == current.id ? Colors.white : C.deep),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// №, хаяг, захиалагч + залгах, тэмдэглэл, газрын зураг, бараа, авах дүн
class RunDetails extends StatelessWidget {
  final Order order;
  const RunDetails(this.order, {super.key});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final app = CourierScope.read(context);
    final notes = [if (o.addressNote.isNotEmpty) o.addressNote, if (o.note.isNotEmpty) o.note];
    final name = o.customerName.trim().isEmpty ? 'Захиалагч' : o.customerName.trim();
    const gap = SizedBox(height: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('№${o.number}', style: mute),
        Semantics(header: true, child: Text(o.addressText, style: heading(24))),
        gap,
        Row(
          children: [
            Avatar(name.characters.first.toUpperCase()),
            const SizedBox(width: 12),
            Expanded(
              child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            IconBtn(
              'call',
              label: 'Захиалагч руу залгах',
              bg: C.pink,
              color: C.deep,
              onTap: o.phone.isEmpty ? null : () => app.open(telUri(o.phone), 'Утас залгаж чадсангүй.'),
            ),
          ],
        ),
        if (notes.isNotEmpty) ...[
          gap,
          NoteBox(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Тэмдэглэл: ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: notes.join('. ')),
                ],
              ),
            ),
          ),
        ],
        gap,
        Btn('Газрын зураг нээх', icon: 'map', kind: BtnKind.alt, onTap: () => app.open(mapsUri(o), 'Газрын зураг нээж чадсангүй.')),
        gap,
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final l in o.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ItemRow(l),
                ),
              Container(
                padding: const EdgeInsets.only(top: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: C.line)),
                ),
                child: _AmountRow(o),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// demo items(): "Нэр, сонголт  1.7 кг" ............ дүн
class _ItemRow extends StatelessWidget {
  final OrderLine line;
  const _ItemRow(this.line);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: line.options.isEmpty ? line.productName : '${line.productName}, ${line.options.join(', ').toLowerCase()}'),
              const TextSpan(text: ' '),
              TextSpan(
                text: lineQty(line),
                style: const TextStyle(color: C.mute, fontFeatures: tabular),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 14, height: 1.35),
        ),
      ),
      const SizedBox(width: 12),
      Money(line.total, style: const TextStyle(fontSize: 14)),
    ],
  );
}

/// .foot.nv: "Замд гарлаа" (ready → on_the_way) эсвэл "Хүргэж өгсөн" (on_the_way → delivered)
class _RunFoot extends StatefulWidget {
  final Order order;
  const _RunFoot(this.order, {super.key});

  @override
  State<_RunFoot> createState() => _RunFootState();
}

class _RunFootState extends State<_RunFoot> {
  bool _busy = false;

  Future<void> _go(String status) async {
    final app = CourierScope.read(context);
    if (status == 'delivered' && await confirmHandover(context, widget.order) != true) return;
    if (!mounted) return;
    setState(() => _busy = true);
    await app.setStatus(widget.order, status);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Container(
      padding: EdgeInsets.fromLTRB(18, 12, 18, navSpace(context)),
      decoration: const BoxDecoration(
        color: C.card,
        border: Border(top: BorderSide(color: C.line)),
      ),
      child: o.onTheWay
          ? Btn('Хүргэж өгсөн', icon: 'check', busy: _busy, onTap: () => _go('delivered'))
          : Btn('Замд гарлаа', icon: 'bike', busy: _busy, onTap: o.ready ? () => _go('on_the_way') : null),
    );
  }
}

/// "Хүлээлгэж өгөх": авах дүнг дахин харуулж баталгаажуулна
Future<bool?> confirmHandover(BuildContext context, Order o) => showSheet<bool>(
  context,
  title: 'Хүлээлгэж өгөх',
  builder: (ctx) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('№${o.number}, ${o.addressText}', style: muteS, maxLines: 2, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 12),
      Box(child: _AmountRow(o, style: heading(20))),
      const SizedBox(height: 12),
      NoteBox(child: Text(o.toCollect > 0 ? 'Мөнгөө авсны дараа баталгаажуулна уу.' : 'Төлбөр төлөгдсөн. Мөнгө авахгүй.')),
      const SizedBox(height: 12),
      Btn('Баталгаажуулах', onTap: () => Navigator.of(ctx).pop(true)),
      GhostBtn('Болих', onTap: () => Navigator.of(ctx).pop(false)),
    ],
  ),
);
