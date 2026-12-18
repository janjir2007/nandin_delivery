import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../models.dart';
import '../theme.dart';
import 'ui.dart';

/// .sum: Бүтээгдэхүүн, хөнгөлөлт, оноо, хүргэлт, нийт — бүх дүн серверээс
class SummaryRows extends StatelessWidget {
  final int subtotal;
  final int discount;
  final int promoPct;
  final int pointsUsed;
  final int deliveryFee;
  final int total;
  final bool approximate;
  final int refund;
  final int due;

  const SummaryRows({
    super.key,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.discount = 0,
    this.promoPct = 0,
    this.pointsUsed = 0,
    this.approximate = false,
    this.refund = 0,
    this.due = 0,
  });

  factory SummaryRows.preview(CartPreview p) => SummaryRows(
    subtotal: p.subtotal,
    discount: p.discount,
    promoPct: p.promoPct,
    pointsUsed: p.pointsUsed,
    deliveryFee: p.deliveryFee,
    total: p.total,
    approximate: p.approximate,
  );

  factory SummaryRows.order(Order o) => SummaryRows(
    subtotal: o.subtotal,
    discount: o.discount,
    promoPct: o.promoPct,
    pointsUsed: o.pointsUsed,
    deliveryFee: o.deliveryFee,
    total: o.total,
    approximate: o.approximate && !o.finished,
    refund: o.cancelled ? 0 : o.refundAmount,
    due: o.finished ? 0 : o.dueAmount,
  );

  @override
  Widget build(BuildContext context) {
    Widget row(String label, int amount, {TextStyle? style, bool minus = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Money(minus ? -amount : amount, style: style),
        ],
      ),
    );
    const okStyle = TextStyle(color: C.ok);
    return Column(
      children: [
        row('Бүтээгдэхүүн', subtotal),
        if (discount > 0) row('Урамшууллын код${promoPct > 0 ? ' ($promoPct%)' : ''}', discount, style: okStyle, minus: true),
        if (pointsUsed > 0) row('Оноо', pointsUsed, style: okStyle, minus: true),
        row('Хүргэлт', deliveryFee),
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.only(top: 8),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: C.line)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(approximate ? 'Ойролцоо дүн' : 'Нийт', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19)),
              Money(total, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19)),
            ],
          ),
        ),
        if (due > 0) ...[const SizedBox(height: 6), row('Жингийн зөрүү, хүргэхэд төлнө', due)],
        if (refund > 0) ...[
          const SizedBox(height: 6),
          row(
            'Буцаан олголт',
            refund,
            style: const TextStyle(color: C.ok, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}

/// Захиалгын мөрүүд: "Стейк, хэрчсэн 1.5 кг  59,850₮"
class ItemRows extends StatelessWidget {
  final List<PricedLine> items;
  const ItemRows(this.items, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final x in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: x.productName),
                      if (x.options.isNotEmpty) TextSpan(text: ', ${optionsText(x.options).toLowerCase()}'),
                      TextSpan(
                        text: '  ${qtyText(x.unit, x.weighedKg ?? x.quantity)}',
                        style: const TextStyle(color: C.mute, fontFeatures: tabular),
                      ),
                      if (x.packs.isNotEmpty)
                        TextSpan(
                          text: ' (${packsText(x.packs)})',
                          style: const TextStyle(color: C.mute),
                        ),
                      if (x.discountPct > 0) ...[
                        const TextSpan(text: ' '),
                        WidgetSpan(alignment: PlaceholderAlignment.middle, child: OffPill('−${x.discountPct}%')),
                      ],
                    ],
                  ),
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ),
              const SizedBox(width: 12),
              Money(x.total, style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
    ],
  );
}
