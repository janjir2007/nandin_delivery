import 'models.dart';

/// 32900 → "32,900₮" (мөнгийг сервер тооцно, энд зөвхөн харуулна)
String money(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  return '${amount < 0 ? '−' : ''}$digits₮';
}

/// 1.0 → "1", 1.5 → "1.5" (0.1 кг нарийвчлал)
String kgText(double kg) {
  final r = (kg * 10).round() / 10;
  return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toStringAsFixed(1);
}

/// 55501234 → "5550-1234"
String formatPhone(String v) => v.length > 4 ? '${v.substring(0, 4)}-${v.substring(4)}' : v;

String hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// DateTime.weekday (1 = Даваа … 7 = Ням)
const weekdays = ['Даваа', 'Мягмар', 'Лхагва', 'Пүрэв', 'Баасан', 'Бямба', 'Ням'];

/// "2027-02-03" → "2/3, Лхагва"
String dayLabel(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.month}/${d.day}, ${weekdays[d.weekday - 1]}';
}

const paymentLabels = {'qpay': 'QPay', 'card': 'Банкны карт', 'cash': 'Бэлнээр'};

/// Захиалсан хэмжээ (demo qt, тасрахгүй зай): "1.5 кг" (жинлэсэн бол жинлэсэн жин), "3 ш", "5 кг × 1, 1 кг × 1"
String lineQty(OrderLine l) {
  const nb = '\u00a0';
  if (l.unit == 'piece') return '${l.quantity.round()}${nb}ш';
  if (l.unit == 'pack' && l.packs.isNotEmpty) {
    return [5, 2, 1].where((s) => (l.packs[s] ?? 0) > 0).map((s) => '$s${nb}кг × ${l.packs[s]}').join(', ');
  }
  return '${kgText(l.weighedKg ?? l.quantity)}${nb}кг';
}

/// Хүргэх цаг (demo o.tm): "Аль болох хурдан", "Маргааш 18:00–19:00", "2/3, Лхагва" (Цагаан сар)
String whenText(Order o) {
  if (o.type == 'ts' && o.deliveryDate != null) return dayLabel(o.deliveryDate!);
  if (!o.asap && o.timeSlot.isNotEmpty) {
    // Энгийн захиалгын товлосон цаг: "Өнөөдөр 18:00–19:00", "Маргааш 10:00–11:00"
    final d = o.deliveryDate;
    if (d == null) return o.timeSlot;
    final now = DateTime.now();
    String iso(DateTime x) => '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    final day = d == iso(now)
        ? 'Өнөөдөр'
        : d == iso(DateTime(now.year, now.month, now.day + 1))
        ? 'Маргааш'
        : dayLabel(d).split(', ').first;
    return '$day ${o.timeSlot}';
  }
  return 'Аль болох хурдан';
}

/// Дүнгийн мөрийн шошго (demo run: "Бэлнээр авах" / "Төлсөн, QPay")
String collectLabel(Order o) {
  if (o.toCollect <= 0) return 'Төлсөн, ${paymentLabels[o.paymentMethod] ?? o.paymentMethod}';
  if (o.paymentStatus == 'paid') return 'Жингийн зөрүү авах';
  return switch (o.paymentMethod) {
    'card' => 'Картаар авах',
    'cash' => 'Бэлнээр авах',
    _ => 'Авах дүн',
  };
}

/// Дүнгийн мөрийн дүн: авах дүн, эсвэл төлөгдсөн бол нийт
int collectAmount(Order o) => o.toCollect > 0 ? o.toCollect : o.total;

/// "Газрын зураг нээх": координат байвал түүгээр, үгүй бол хаягийн текстээр Google Maps
Uri mapsUri(Order o) {
  final query = o.hasCoords ? '${o.lat},${o.lng}' : o.addressText;
  return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': query});
}

/// Утас залгах
Uri telUri(String phone) => Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), ''));
