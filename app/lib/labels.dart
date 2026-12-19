import 'models.dart';

/// 32900 → "32,900₮" (мөнгийг сервер тооцно, энд зөвхөн харуулна)
String money(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  return '${amount < 0 ? '−' : ''}$digits₮';
}

/// Сонголтын нэмэгдэл: "+5,000₮", "−8,000₮"
String delta(int amount) => amount < 0 ? money(amount) : '+${money(amount)}';

/// 1200 → "1,200" (оноо)
String points(int n) => money(n).replaceAll('₮', '');

/// 1.0 → "1", 1.5 → "1.5" (0.1 кг нарийвчлал)
String kgText(double kg) {
  final r = (kg * 10).round() / 10;
  return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toStringAsFixed(1);
}

/// 55501234 → "5550-1234"
String formatPhone(String v) => v.length > 4 ? '${v.substring(0, 4)}-${v.substring(4)}' : v;

const statusLabels = {
  'new': 'Шинэ',
  'preparing': 'Бэлтгэж байна',
  'ready': 'Хүргэлтэд бэлэн',
  'on_the_way': 'Замд явна',
  'delivered': 'Хүргэсэн',
  'cancelled': 'Цуцалсан',
};

/// Захиалгын явцын гарчиг (demo TT)
const statusTitles = {
  'new': 'Захиалга дэлгүүрт очлоо',
  'preparing': 'Таны захиалгыг бэлтгэж байна',
  'ready': 'Хүргэлтэд бэлэн',
  'on_the_way': 'Хүргэлт таны зүг явж байна',
  'delivered': 'Захиалга хүргэгдлээ',
  'cancelled': 'Захиалга цуцлагдлаа',
};

const statusOrder = ['new', 'preparing', 'ready', 'on_the_way', 'delivered'];

int statusIndex(String status) => statusOrder.indexOf(status);

const paymentMethods = ['qpay', 'card', 'cash'];
const paymentLabels = {'qpay': 'QPay', 'card': 'Банкны карт', 'cash': 'Бэлнээр'};

/// Захиалагч цуцлах шалтгаан (demo CXR)
const cancelReasons = ['Санамсаргүй захиалсан', 'Хаяг буруу', 'Удаж байна', 'Өөр шалтгаан'];

const addressKinds = ['Гэр', 'Ажил', 'Бусад'];

/// DateTime.weekday (1 = Даваа … 7 = Ням)
const weekdays = ['Даваа', 'Мягмар', 'Лхагва', 'Пүрэв', 'Баасан', 'Бямба', 'Ням'];

const asapLabel = 'Аль болох хурдан';

/// "Үхрийн гол махан стейк" → "Гол махан стейк" (нүүрний хэсгийн chip)
String cutChipLabel(Product p) {
  final s = p.name.replaceFirst(RegExp(r'^(Үхрийн|Хонины|Тахианы|Гахайн) '), '');
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Пицца эсэх (Халуун хоолны "Пицца / Тахиа" шүүлтүүр)
bool isPizza(Product p) => p.name.toLowerCase().contains('пицца');

/// Захиалсан хэмжээ: "1.5 кг", "3 ш", "6 кг"
String qtyText(String unit, double quantity) => unit == 'piece' ? '${quantity.round()} ш' : '${kgText(quantity)} кг';

/// Уутнууд: "5 кг × 1, 2 кг × 1"
String packsText(Map<int, int> packs) => [5, 2, 1].where((s) => (packs[s] ?? 0) > 0).map((s) => '$s кг × ${packs[s]}').join(', ');

/// Сонголтуудын товч: "Том, Бяслагтай зах, + Мөөг"
String optionsText(List<LineOption> options) => options.map((o) => o.name).join(', ');

/// yyyy-MM-dd
String isoDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "2027-02-03" → "2/3, Лхагва"
String tsDayLabel(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.month}/${d.day}, ${weekdays[d.weekday - 1]}';
}

/// Товлосон хүргэлтийн өдөр: "Өнөөдөр", "Маргааш", эсвэл "12/21"
String slotDay(String? ymd, DateTime now) {
  if (ymd == null || ymd.isEmpty) return '';
  if (ymd == isoDate(now)) return 'Өнөөдөр';
  if (ymd == isoDate(DateTime(now.year, now.month, now.day + 1))) return 'Маргааш';
  return tsDayLabel(ymd).split(', ').first;
}

String hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

const sessionExpiredMessage = 'Нэвтрэлтийн хугацаа дууссан. Дахин нэвтэрнэ үү.';
