import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/icons.dart';
import '../widgets/ui.dart';
import 'shell.dart';

/// Хүргэлтийн түүх (demo cour.earn, scope=today): өнөөдөр хүргэсэн + нийт авсан мөнгө
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = CourierScope.of(context);
    final done = app.today;
    return TabPage(
      scopes: const [Scope.today],
      gap: 0,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Хүргэлтийн түүх', style: heading(28))),
          const SizedBox(height: 18),
          Text('Өнөөдөр, ${done.length}', style: heading(20)),
          if (done.isNotEmpty) ...[
            const SizedBox(height: 10),
            Box(
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Нийт авсан мөнгө', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Money(app.collectedToday, style: heading(20)),
                ],
              ),
            ),
          ],
        ],
      ),
      empty: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Хүргэлт дуусмагц энд бүртгэгдэнэ.', style: mute),
      ),
      children: [for (final o in done) _DoneRow(o, key: ValueKey('done-${o.id}'))],
    );
  }
}

/// .rest: ✓, №, хаяг, бараа, авсан мөнгө, цаг
class _DoneRow extends StatelessWidget {
  final Order order;
  const _DoneRow(this.order, {super.key});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final items = o.items.map((l) => '${l.productName} ${lineQty(l)}').join(', ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: C.okbg, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: const AppIcon('check', size: 22, color: C.ok),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('№${o.number}', style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
                Text(o.addressText, style: const TextStyle(fontSize: 14, height: 1.35)),
                if (items.isNotEmpty) Text(items, style: muteS),
                Text(o.collectedAmount > 0 ? 'Авсан ${money(o.collectedAmount)}' : 'Урьдчилж төлсөн', style: muteS),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (o.deliveredAt != null)
            Text(hhmm(o.deliveredAt!), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, fontFeatures: tabular)),
        ],
      ),
    );
  }
}
