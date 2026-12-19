# backend — NandinMeat King Tower API

Node 20+, Express 5, Sequelize 6 (PostgreSQL), JWT. Бүтэц нь mra_youth-ийн backend-ийг дагана:
`src/{config,models,routes,middleware,services}`, `migrate / seed / create-admin` скриптүүд, `node --test`.

## Суулгах

```bash
cd backend
npm install
cp .env.example .env      # DB_PASS, JWT_SECRET, ADMIN_PASSWORD-оо бөглөнө
npm run db:create         # .env-ийн DB_NAME санг үүсгэнэ (байвал алгасна)
npm run migrate           # хүснэгтүүд (өгөгдөл устгахгүй, alter)
npm run seed              # демо өгөгдөл (зөвхөн байхгүй мөрийг нэмнэ)
npm run dev               # http://localhost:4300 (файл өөрчлөгдөхөд дахин асна)
```

Production: `npm start`. Seed production-д ажиллахгүй — анхны эзэмшигчийг
`npm run create-admin -- <email> <password> ["Нэр"]`-ээр үүсгэнэ.

### Seed юу оруулдаг вэ
`reference/demo.html`-аас:
- 4 ангилал (hot, frozen, raw, ts), 4 амьтан (үхэр, хонь, тахиа, гахай)
- 49 бараа: P массивын бүх бараа (үнэ, тайлбар, орц), Цагаан сарын ууц/өвчүү (жижиг/дунд/том), бууз, банш
- Пиццаны сонголт (OPZ), тахианы сонголт (OPC), шинэ махны "Яаж бэлдэх вэ?", ЦС-ын "Бэлтгэл"/"Мах"
- Ажилтан: `D-01` (дэлгүүр), `K-01`, `K-02` (хүргэлт) — PIN `1234`
- Туршилтын захиалагч `55501234` (Санаа, 1,200 оноо, 2 хаяг) — SMS код `1234`
- Эзэмшигч админ: `.env`-ийн `ADMIN_EMAIL` / `ADMIN_PASSWORD`

## Тест

```bash
npm test
```

Тест `nandin_delivery_test` санг өөрөө үүсгэж, хүснэгтүүдийг дахин үүсгээд seed хийнэ (`.env`-ийн DB_NAME-д хүрэхгүй).
Postgres-ийн хэрэглэгч, нууц үгийг `.env`-ээс уншина.

## API

Бүх хариу JSON, алдааны мессеж монголоор: `{ "message": "..." }`. Token: `Authorization: Bearer <token>`.
Захиалагч, ажилтан, админы token тус тусдаа — нэг нь нөгөө API-д ажиллахгүй.

### `/api/app` — захиалагч
| | |
|---|---|
| `POST /auth/send-code` `{phone}` | SMS код (mock: `1234`, live: 6 оронтой). Утас бүрд өдөрт 10 удаа (УБ) |
| `POST /auth/verify` `{phone, code}` | → `{token, customer, isNew}`; шинэ бол нэрээ `PUT /me`-ээр |
| `GET /settings` | ажлын цаг, `openNow`, хүргэлтийн төлбөр, Цагаан сарын хүргэх өдрүүд `tsFrom`–`tsTo` (null бол урьдчилсан захиалга авахгүй), хүргэх цагууд `slotDays: [{ date, label: "Өнөөдөр"\|"Маргааш", times: ["15:00–16:00", …] }]` (УБ цагаар, ажлын цагаас) |
| `GET /categories`, `GET /animals` | амьтан бүр хэсгүүдтэйгээ |
| `GET /products?category=&animal=&q=&featured=true`, `GET /products/:id` | сонголтуудтай |
| `POST /cart/preview` | сагсны үнэ (нэвтрээгүй ч болно) |
| `GET/PUT /me` | нэр л засна |
| `GET/POST/PUT/DELETE /addresses` | |
| `POST /orders`, `GET /orders?scope=active\|done`, `GET /orders/:id` | |
| `POST /orders/:id/cancel` `{reason}` | зөвхөн `new` үед |
| `POST /orders/:id/reorder` | сагсны мөрүүд + шинэ үнэ, дууссан барааг `skipped` |
| `POST /orders/:id/pay`, `GET /orders/:id/payment` | QPay invoice / төлөв |
| `GET /favorites`, `PUT/DELETE /favorites/:productId` | |
| `GET /notifications`, `POST /notifications/:id/read`, `POST /notifications/read-all` | |

Сагсны мөр:
```jsonc
{ "productId": 1, "quantity": 2, "options": [12, 15] }   // piece: 1–20 ширхэг
{ "productId": 18, "kg": 1.5, "options": [40] }           // kg: 0.5–5 кг, 0.1 нарийвчлал
{ "productId": 16, "pieces": 100 }                       // pack: ширхэгээс → 5/2/1 кг уут
{ "productId": 48, "packs": { "5": 3, "2": 1, "1": 1 } }  // pack: уутаар
{ "productId": 48, "kg": 8 }                             // pack: бүхэл кг-аас
```
Захиалга: `{ type: "normal"|"ts", addressId, items, paymentMethod: "qpay"|"card"|"cash", asap?: true, timeSlot?: "18:00–19:00", deliveryDate?: "YYYY-MM-DD", note?, promoCode?, usePoints? }`.
Энгийн захиалгад цаг заавал: `asap: true` (зөвхөн дэлгүүр одоо нээлттэй үед) эсвэл `deliveryDate` (өнөөдөр/маргааш) + `timeSlot` (`slotDays`-ийн нэг). Цагаан сарын захиалгад зөвхөн `deliveryDate` (`tsFrom`–`tsTo`, маргаашаас хойш).

### `/api/staff` — дэлгүүр (`D-..`) ба хүргэлт (`K-..`)
| | |
|---|---|
| `POST /login` `{code, pin}` | |
| `GET /me` | |
| `GET /orders` | дэлгүүр: `?status=&type=` (анхдагч: дуусаагүй бүгд); хүргэлт: `?scope=available\|mine\|today` |
| `GET /orders/:id` | |
| `POST /orders/:id/status` `{status, reason}` | төлвийн машинаар, буруу бол **409** |
| `POST /orders/:id/take` | хүргэлт: бэлэн захиалгыг авна |
| `POST /orders/:id/confirm` | дэлгүүр: ЦС-ын захиалгыг баталгаажуулна |
| `POST /orders/:id/items/:itemId/weigh` `{kg}` | дэлгүүр: жинлээд үнийг шинэчилнэ |

### `/api/admin` — админ (`owner` | `staff`)
| | |
|---|---|
| `POST /login` `{email, password}`, `GET /me` | |
| `GET /categories`, `GET /animals` | |
| `GET /products?category=&q=&deleted=true\|all`, `GET/POST/PUT/DELETE /products/:id` | DELETE = soft delete |
| `POST /products/:id/restore` | устгасныг сэргээнэ |
| `PUT /products/:id/options` `{groups:[{title, type, options:[{name, note, priceDelta, isDefault}]}]}` | сонголтыг бүхэлд нь солино |
| `POST /products/:id/image` (multipart `image`) | JPG/PNG/WEBP, ≤5MB |
| `GET /orders?status=&type=&active=true&deliveryDate=&q=`, `GET /orders/:id` | |
| `POST /orders/:id/status`, `/confirm`, `/items/:itemId/weigh` | дэлгүүрийн эрхтэй ижил |
| `GET /reports/summary?from=&to=` | тоо, орлого, өдрөөр, шилдэг бараа |
| `GET /reports/history?status=&from=&to=` | дууссан захиалгууд |
| `GET/PUT /settings` | нээх/хаах: бүх админ; цаг, төлбөр, Цагаан сарын өдрүүд (`tsFrom`, `tsTo`, хоёулаа эсвэл null, ≤90 хоног): owner |
| `GET/POST/PUT /staff` | зөвхөн owner |

### `/api/pay`
`POST /pay/mock/:invoiceId` — зөвхөн `QPAY_MODE=mock` үед: invoice-ийг төлөгдсөн болгоно.

## Бизнесийн дүрэм (кодонд хаана)
- **Үнэ** — `src/services/pricing.js` (цэвэр функц, `test/pricing.test.js`):
  сонголтын нэмэгдэл (хасах ч байж болно), кг × үнэ, бууз/банш 5→2→1 кг уут (900 гр = 26 бууз),
  ЦС-ын кг хөнгөлөлт 5/9/18/35 кг → 3/5/7/10% (захиалгын бүх ЦС-ын бууз, баншны нийт кг-аар), хүргэлт (тохиргооноос, анхдагч 5,000₮),
  урамшууллын код, оноо (1 оноо = 1₮, бүтээгдэхүүний дүнгээс хэтрэхгүй).
- **Төлвийн машин** — `src/services/orderStatus.js`. Захиалагч: `new→cancelled`. Дэлгүүр/админ: `new→preparing→ready`,
  `delivered`-ээс бусад үед шалтгаантай цуцална (`new` үед = татгалзах). Хүргэлт: `ready→on_the_way→delivered`, зөвхөн өөрийн авсныг.
  Шилжилт бүр `order_events`-д бичигдэж, захиалагчид мэдэгдэл очно.
- **Оноо** — хүргэгдэхэд (бүтээгдэхүүний дүн − хөнгөлөлт − ашигласан оноо) / 100. Цуцлахад ашигласан оноо буцна.
- **Жинлэх** — `new`/`preparing` үед, зөвхөн кг-ийн бараа. Дүн буурвал илүү ашигласан оноо буцна.
  Төлсөн захиалгын дүн өсвөл зөрүүг `dueAmount`-д хадгалж, хүргэлтийн үед авна; буурвал `refundAmount`.
  Дэлгүүр, хүргэлт, админы захиалгад `toCollect` = хүргэлтийн үед авах мөнгө (төлөөгүй бол бүх дүн, төлсөн бол зөрүү).
- **QPay** — QPay-ээр төлөх захиалгыг төлөгдөхөөс өмнө `preparing` болгохгүй (409). Бэлэн мөнгө, карт хүргэлтийн үед төлнө.
- **Ажлын цаг** — УБ цагаар. Хаалттай эсвэл цагаас гадуур энгийн захиалга 409; ЦС-ын урьдчилсан захиалга (маргаашаас хойших өдөр) үргэлж авна.
- **Mock** — `services/qpay.js`, `services/sms.js`. Жинхэнэ данс/провайдер ирэхэд зөвхөн адаптерийн live хэсгийг бичнэ.
  `NODE_ENV=production` үед `QPAY_MODE`/`SMS_MODE` mock эсвэл хоосон бол сервер асахгүй (`src/config/checks.js`).
