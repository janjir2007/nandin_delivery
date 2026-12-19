import 'package:material_ui/material_ui.dart';

import '../labels.dart';
import '../theme.dart';
import 'motion.dart';

const _weekHead = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
const _offDay = Color(0xFFC9B8B3);

/// Цагаан сарын хүргэх өдрийн сарын хуанли (demo cal()): Даваагаар эхэлнэ, ‹ › сар солино.
/// Зөвхөн [days] (yyyy-MM-dd, өсөх дарааллаар) сонгогдоно, бусад нь бүдэг. Сонгосон өдөр улаан.
class TsCalendar extends StatefulWidget {
  final List<String> days;
  final String? selected;
  final ValueChanged<String> onPick;

  const TsCalendar({super.key, required this.days, required this.onPick, this.selected});

  @override
  State<TsCalendar> createState() => _TsCalendarState();
}

class _TsCalendarState extends State<TsCalendar> {
  /// Сонгох өдөртэй сарууд (жил*12 + сар-1)
  late final List<int> _months = [
    for (final d in widget.days.map(DateTime.parse)) d.year * 12 + d.month - 1,
  ].toSet().toList();
  late int _at = _initial();

  int _initial() {
    final sel = widget.selected == null ? null : DateTime.tryParse(widget.selected!);
    final i = sel == null ? -1 : _months.indexOf(sel.year * 12 + sel.month - 1);
    return i < 0 ? 0 : i;
  }

  void _move(int dir) => setState(() => _at = (_at + dir).clamp(0, _months.length - 1));

  @override
  Widget build(BuildContext context) {
    final days = widget.days.toSet();
    final ym = _months[_at];
    final year = ym ~/ 12;
    final month = ym % 12 + 1;
    final first = DateTime(year, month);
    final offset = first.weekday - 1; // Даваа = 0
    final count = DateTime(year, month + 1, 0).day;
    String md(String iso) => tsDayLabel(iso).split(', ').first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('Хүргэх боломжтой: ${md(widget.days.first)} – ${md(widget.days.last)}', style: const TextStyle(fontSize: 14, color: C.mute)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              _MonthBtn('‹', label: 'Өмнөх сар', onTap: _at > 0 ? () => _move(-1) : null),
              Expanded(
                child: Text(
                  '$year оны $month-р сар',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              _MonthBtn('›', label: 'Дараах сар', onTap: _at < _months.length - 1 ? () => _move(1) : null),
            ],
          ),
        ),
        GridView.count(
          crossAxisCount: 7,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // Утасны өргөнд нүд ~47×47 (хүрэх талбай ≥44)
          childAspectRatio: 1,
          children: [
            for (final h in _weekHead)
              ExcludeSemantics(
                child: Center(
                  child: Text(h, style: const TextStyle(fontSize: 12, color: C.mute)),
                ),
              ),
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (var d = 1; d <= count; d++) _day(isoDate(DateTime(year, month, d)), d, days),
          ],
        ),
      ],
    );
  }

  Widget _day(String iso, int d, Set<String> days) {
    if (!days.contains(iso)) {
      return ExcludeSemantics(
        child: Center(
          child: Text('$d', style: const TextStyle(color: _offDay, fontFeatures: tabular)),
        ),
      );
    }
    final on = widget.selected == iso;
    final date = DateTime.parse(iso);
    return Pressable(
      key: ValueKey('day-$iso'),
      selected: on,
      label: '${date.month}-р сарын $d, ${weekdays[date.weekday - 1]}',
      onTap: () => widget.onPick(iso),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? C.red : Colors.white,
          border: Border.all(color: on ? C.red : C.line, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          '$d',
          style: TextStyle(fontWeight: FontWeight.w600, color: on ? Colors.white : C.ink, fontFeatures: tabular),
        ),
      ),
    );
  }
}

/// .calh .ib: 44×44 хүрээтэй товч, идэвхгүй бол бүдэг
class _MonthBtn extends StatelessWidget {
  final String text;
  final String label;
  final VoidCallback? onTap;
  const _MonthBtn(this.text, {required this.label, this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: C.line, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text, style: const TextStyle(fontSize: 22, height: 1)),
    ),
  );
}
