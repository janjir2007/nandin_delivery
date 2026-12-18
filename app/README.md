# app — Захиалагчийн апп (Flutter)

NandinMeat King Tower-ын захиалагчийн апп. Дизайн, текст, урсгал нь `reference/demo.html`-ийн "Захиалагч" хэсгээс.

## Ажиллуулах

```bash
# 1) backend асаасан байх (backend/README.md): http://localhost:4300
cd app
flutter pub get
flutter run                                   # debug: Android эмулятор → 10.0.2.2:4300, бусад → localhost:4300
flutter run --dart-define=API_URL=http://192.168.1.10:4300   # жинхэнэ утсанд
flutter build apk --dart-define=API_URL=https://api.example.mn  # release-д API_URL заавал
```

Туршилтын захиалагч: `5550-1234`, SMS код (mock) `1234`. Өөр 8 оронтой дугаар → шинэ бүртгэл (нэр → хаяг).

## Шалгах

```bash
flutter analyze
flutter test
```

Тестүүд жинхэнэ серверт хандахгүй: `test/support.dart`-ийн `FakeBackend` (`package:http/testing.dart`) хариулна,
каталог нь seed-ээс авсан `test/fixtures/catalog.json`. Бүх тестэд Geologica ачаалж, 393×852 дэлгэцээр зурна.

| Файл | Юу шалгана |
|---|---|
| `price_test.dart` | `32,900₮` формат, кг; барааны үнийг серверээс асуух (кг, сонголт, тоо солиход), нэмэгдлийг нийлүүлж тооцохгүй |
| `cart_test.dart` | серверийн дүн, ± → илгээх хэмжээ, дууссан бараа, промо, оноо, захиалга үүсгэх, интернэтгүй үед алдаа + дахин оролдох |
| `login_test.dart` | утас → код → нэр → хаяг, бүртгэлтэй дугаар, зочин, серверийн алдаа |
| `order_test.dart` | QPay mock төлбөр, захиалга хянах, "Шинэ" үед цуцлах |
| `screens_test.dart` | нүүр (амьтан, хэсэг), цэс, ангилал, хайлт, Цагаан сар; reduce motion |

## Бүтэц (mra_youth-ийн хэв маяг)

```
lib/
  api.dart      /api/app client: token (flutter_secure_storage), алдааг монголоор, 401 → гаргана
  models.dart   JSON → Dart (Product, CartLine, CartPreview, Order, …)
  state.dart    AppState (нэвтрэлт, каталог, хаяг, дуртай, идэвхтэй захиалга), CartState (сагс + /cart/preview)
  theme.dart    demo-ийн өнгө, Geologica, анимацийн муруй
  config.dart   API_URL
  labels.dart   мөнгө, кг, төлөв, текст
  screens/      shell (табууд), auth, home, menu, product, ts, cart, pay, order, profile
  widgets/      ui, motion (хуудас шилжих, stagger, pop, сагс руу нисэх), art (SVG), animal_picker, …
assets/
  art/<key>.svg      demo-ийн хоолны зургууд — барааны `image` түлхүүрээр (pzm, loin, fbuuz …)
  animals/*.svg      нүүрний амьтад; хэсгийн өнгө PART0, PART1 … (апп сонгосныг шараар будна)
  fonts/             Geologica (OFL)
```

Админ upload хийсэн зураг (`/uploads/...`) серверээс ачаалагдана, бусад нь `assets/art/`-аас.

## Дүрэм

- **Үнийг апп тооцохгүй.** Барааны хуудас, Цагаан сарын багц, сагсны бүх дүн `POST /api/app/cart/preview`-ээс.
  Апп зөвхөн "юу, хэд" (бараа, сонголтын id, ширхэг/кг/уут)-г илгээнэ.
- Бууз, банш: ширхэг эсвэл уутыг илгээж, 5 → 2 → 1 кг-ын хуваалтыг сервер хийнэ.
- Сервер унтарсан, интернэтгүй үед монгол мессеж + "Дахин оролдох".
- Анимаци: хуудас баруунаас гулсана / буцахад зүүнээс, таб fade, жагсаалт 40ms зайтай, bottom sheet,
  сагс руу нисэх, зүрх ба төлвийн алхам "pop", товч 0.97. Reduce motion асаалттай бол бүгд унтарна.

## Demo-оос зөрсөн хэсэг (backend-ийн дүрмээр)

- QPay: эхлээд захиалга үүснэ, дараа нь төлнө (төлөөгүй бол хянах хуудсанд "QPay-ээр төлөх"). Банкны карт, бэлэн мөнгө хүргэлтийн үед төлөгдөнө.
- Ажлын цагаас гадуур энгийн захиалга өгөхгүй (сервер 409 буцаана). Цагаан сарын урьдчилсан захиалга авна.
- Цагаан сарын хүргэх өдрүүдийг админ Тохиргоонд тавина (`tsFrom`–`tsTo`); апп `/api/app/settings`-ээс уншиж, маргаашаас хойших өдрүүдийг сонгуулна. Тохируулаагүй бол баннер нуугдана.
- Газрын зураг: одоогоор жишээ маршрут (MAPS_MODE=mock), хаягийн цэг сонгохгүй. 5-р алхамд.
- Хүлээн авах код, үнэлгээ, eBarimt, долоо хоног бүр давтах — backend-д байхгүй тул энэ алхамд ороогүй.
