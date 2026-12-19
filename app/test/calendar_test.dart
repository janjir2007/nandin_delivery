import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/labels.dart';
import 'package:nandin_app/models.dart';
import 'package:nandin_app/state.dart';
import 'package:nandin_app/widgets/calendar.dart';

import 'support.dart';

/// Цагаан сарын хүргэх өдрийн сарын хуанли (demo cal())
void main() {
  Future<List<String>> pump(WidgetTester t, List<String> days, {String? selected}) async {
    final picked = <String>[];
    t.view.physicalSize = const Size(393 * 3, 852 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(18),
            child: TsCalendar(days: days, selected: selected, onPick: picked.add),
          ),
        ),
      ),
    );
    await settle(t, 4);
    return picked;
  }

  List<String> range(String from, int n) {
    final d = DateTime.parse(from);
    return [for (var i = 0; i < n; i++) isoDate(DateTime(d.year, d.month, d.day + i))];
  }

  testWidgets('Monday-first week, only allowed days selectable, selected day red', (t) async {
    // 2027-02-01 Даваа гараг
    final picked = await pump(t, range('2027-02-03', 4), selected: '2027-02-04');
    expect(find.text('Хүргэх боломжтой: 2/3 – 2/6'), findsOneWidget);
    expect(find.text('2027 оны 2-р сар'), findsOneWidget);
    for (final h in ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня']) {
      expect(find.text(h), findsOneWidget);
    }
    // 2/1 Даваа нь эхний багана (Да-ийн доор)
    expect(t.getCenter(find.text('1')).dx, closeTo(t.getCenter(find.text('Да')).dx, 1));
    expect(t.getCenter(find.text('7')).dx, closeTo(t.getCenter(find.text('Ня')).dx, 1));

    // Сонгох боломжгүй өдөр: товч биш
    expect(find.byKey(const ValueKey('day-2027-02-02')), findsNothing);
    await t.tap(find.text('2'));
    expect(picked, isEmpty);

    // Сонгосон өдөр улаан, бусад цагаан
    Color bg(String iso) => (t.widget<Container>(find.descendant(of: find.byKey(ValueKey('day-$iso')), matching: find.byType(Container)).first).decoration! as BoxDecoration).color!;
    expect(bg('2027-02-04'), const Color(0xFFA3142A));
    expect(bg('2027-02-05'), Colors.white);
    expect(find.bySemanticsLabel('2-р сарын 5, Баасан'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('day-2027-02-05')));
    expect(picked, ['2027-02-05']);
  });

  testWidgets('‹ › switch months; disabled at the ends', (t) async {
    // 1/30 – 2/3: хоёр сар
    final picked = await pump(t, range('2027-01-30', 5));
    expect(find.text('2027 оны 1-р сар'), findsOneWidget);
    expect(find.byKey(const ValueKey('day-2027-01-31')), findsOneWidget);
    expect(find.byKey(const ValueKey('day-2027-02-01')), findsNothing);

    await t.tap(find.bySemanticsLabel('Өмнөх сар'));
    await settle(t, 2);
    expect(find.text('2027 оны 1-р сар'), findsOneWidget); // эхнийх дээр идэвхгүй

    await t.tap(find.bySemanticsLabel('Дараах сар'));
    await settle(t, 2);
    expect(find.text('2027 оны 2-р сар'), findsOneWidget);
    expect(find.byKey(const ValueKey('day-2027-02-03')), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Дараах сар'));
    await settle(t, 2);
    expect(find.text('2027 оны 2-р сар'), findsOneWidget); // сүүлийнх дээр идэвхгүй

    await t.tap(find.byKey(const ValueKey('day-2027-02-02')));
    expect(picked, ['2027-02-02']);
  });

  testWidgets('opens on the month of the selected day', (t) async {
    await pump(t, range('2027-01-30', 5), selected: '2027-02-02');
    expect(find.text('2027 оны 2-р сар'), findsOneWidget);
  });

  test('tsDays: later of tomorrow/tsFrom … tsTo, up to 90 days', () {
    final now = DateTime(2027, 1, 30, 15);
    // 90 хоног (1/31 – 4/30)
    final days = tsDays(const ShopSettings(tsFrom: '2027-01-31', tsTo: '2027-04-30'), now);
    expect(days.length, 90);
    expect(days.first, '2027-01-31');
    expect(days.last, '2027-04-30');
    // Эхлэл өнгөрсөн бол маргаашаас
    expect(tsDays(const ShopSettings(tsFrom: '2027-01-10', tsTo: '2027-02-02'), now).first, '2027-01-31');
  });
}
