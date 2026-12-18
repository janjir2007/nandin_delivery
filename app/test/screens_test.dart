import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nandin_app/screens/menu_screens.dart';
import 'package:nandin_app/screens/ts_screens.dart';
import 'package:nandin_app/widgets/motion.dart';

import 'support.dart';

/// Үндсэн дэлгэцүүд жинхэнэ seed каталогоор алдаагүй зурагдана (overflow гэх мэт)
void main() {
  testWidgets('home: animal swipe, cut chips, pick card, sections', (t) async {
    final b = FakeBackend();
    await pumpApp(t, b, guest: true);
    expect(find.text('Аль хэсгийг нь авах вэ?'), findsOneWidget);
    for (final a in ['Үхэр', 'Хонь', 'Тахиа', 'Гахай']) {
      expect(find.text(a), findsOneWidget);
    }
    expect(find.text('Жинлэх'), findsOneWidget);
    // Анхны хэсэг: үхрийн "Хаа" (диаграмын эхнийх)
    expect(find.text('Үхрийн хааны цул'), findsOneWidget);

    await tapText(t, 'Хонь');
    expect(find.text('Хонины хааны цул'), findsOneWidget);
    // Chip-ээр хэсэг солих
    await tapText(t, 'Нурууны стейк');
    expect(find.text('Хонины нурууны стейк'), findsOneWidget);

    await t.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle(t);
    expect(find.text('Цагаан сарын захиалга'), findsOneWidget);
    expect(find.text('Халуунаар нь'), findsOneWidget);
  });

  testWidgets('menu: big buttons → category with chips; search', (t) async {
    final b = FakeBackend();
    await pumpApp(t, b, guest: true);
    await tapText(t, 'Цэс');
    expect(find.byType(BigCategoryButton), findsNWidgets(3));
    await tapText(t, 'Халуун хоол');
    expect(find.text('Махан пицца'), findsOneWidget);
    await tapText(t, 'Тахиа');
    expect(find.text('Махан пицца'), findsNothing);
    expect(find.text('Шарсан тахиа'), findsOneWidget);
    await back(t);
    await settle(t);

    await t.enterText(find.byType(TextField).first, 'бууз');
    await settle(t);
    expect(find.text('Үхрийн махтай бууз'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'zzz');
    await settle(t);
    expect(find.text('Ийм бараа олдсонгүй'), findsOneWidget);
  });

  testWidgets('Tsagaan Sar: landing, size picker, buuz by pieces', (t) async {
    final b = FakeBackend();
    b.on('POST /api/app/cart/preview', (body, _) {
      final it = (body['items'] as List).first as Map;
      final pieces = it['pieces'] as int? ?? 0;
      // Сервер: 100 ш → 4 кг, 1000 ш → 35 кг (−10%)
      final kg = pieces >= 1000 ? 35 : (pieces > 0 ? 4 : 1);
      return {
        'type': 'ts',
        'lines': [
          {
            'productId': it['productId'],
            'productName': 'Бууз',
            'unit': it['pieces'] != null || it['packs'] != null ? 'pack' : 'piece',
            'quantity': kg,
            'packs': kg == 35 ? {'5': 7} : {'2': 2},
            'discountPct': kg == 35 ? 10 : 0,
            'fullTotal': 26000 * kg,
            'total': kg == 35 ? 819000 : 26000 * kg,
          },
        ],
        'unavailable': [],
        'subtotal': 0,
        'deliveryFee': 5000,
        'total': 0,
      };
    });
    final app = await pumpApp(t, b, guest: true);
    await open(t, app, const TsScreen());
    expect(find.text('Ууц'), findsOneWidget);
    expect(find.text('Өвчүү'), findsOneWidget);
    expect(find.text('−10% хүртэл'), findsNWidgets(2));

    await tapText(t, 'Ууц');
    expect(find.text('Жижиг'), findsOneWidget);
    expect(find.text('Том'), findsOneWidget);
    await back(t);
    await settle(t);

    await tapText(t, 'Бууз');
    expect(find.text('Хэдэн ширхэг хэрэгтэй вэ?'), findsOneWidget);
    expect(find.text('Нийт 4 кг'), findsOneWidget);
    await t.tap(find.textContaining('1000', findRichText: true).first);
    await settle(t);
    expect(find.text('Нийт 35 кг'), findsOneWidget);
    expect(find.text('Цагаан сарын кг-ийн хөнгөлөлт'), findsOneWidget);
    expect(find.text('819,000₮'), findsWidgets);
    expect(b.bodies('POST /api/app/cart/preview').last['items'][0]['pieces'], 1000);
  });

  testWidgets('reduce motion: staggered rows appear at once', (t) async {
    await t.pumpWidget(const MaterialApp(home: Stagger(index: 3, child: Text('мөр'))));
    // Анимацитай: эхэндээ бүдэг (0.3)
    expect(t.widget<Opacity>(find.ancestor(of: find.text('мөр'), matching: find.byType(Opacity))).opacity, closeTo(.3, .01));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(seconds: 1));
    expect(t.widget<Opacity>(find.ancestor(of: find.text('мөр'), matching: find.byType(Opacity))).opacity, 1);

    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(const MaterialApp(home: Stagger(index: 3, child: Text('шууд'))));
    expect(t.widget<Opacity>(find.ancestor(of: find.text('шууд'), matching: find.byType(Opacity))).opacity, 1);
  });
}
