# admin — NandinMeat дэлгүүрийн удирдлага

Next.js (App Router), TypeScript, lucide-react. Бүтэц нь mra_youth-ийн admin-ийг дагана:
`src/app/(admin)/…`, `src/components` (shell, crud-page, modal, confirm, states), `src/lib` (api.ts, auth, hooks, toast).
Дизайн: `reference/demo.html`-ийн "Дэлгүүр" хэсэг (өнгө, Geologica фонт, `.adm` зохион байгуулалт).

Үнэ, хөнгөлөлт, төлвийн дүрмийг клиент тооцохгүй: бүгд backend-ийн `/api/admin`-аас.

## Ажиллуулах

```bash
cd admin
npm install
cp .env.example .env.local   # NEXT_PUBLIC_API_URL=http://localhost:4300
npm run dev                  # http://localhost:3000
```
Backend (`backend/`) асаалттай, `npm run seed` хийсэн байх ёстой. Нэвтрэх: backend/.env-ийн `ADMIN_EMAIL` / `ADMIN_PASSWORD`.
Backend-ийн `CORS_ORIGIN`-д `http://localhost:3000` байна.

## Нийтийн хуудас

| | |
|---|---|
| `/privacy` | Нууцлалын бодлого (нэвтрэлт шаарддаггүй). App Store / Play Store-д өгөх URL: `https://king.nandinmeat.mn/privacy`. Холбоо барих имэйл: `NEXT_PUBLIC_SUPPORT_EMAIL` (өгөөгүй бол `info@nandinmeat.mn`). |

## Хуудсууд
| | |
|---|---|
| Захиалга | 4 багана (Шинэ / Бэлтгэж байна / Хүргэлтэд бэлэн / Замд явна), 10 секунд тутам шинэчлэгдэнэ. Шинэ захиалга ирэхэд дуу + шар тэмдэглэгээ. Татгалзах/цуцлах шалтгаан, кг-ийн барааг жинлэх, хүргэхэд авах мөнгө (`toCollect`). Төлөгдөөгүй QPay захиалга "Төлбөр хүлээж байна", эхлүүлэхгүй. |
| Цагаан сар | Бэлтгэж эхлээгүй урьдчилсан захиалга хүргэх өдрөөр, "Нийт бэлтгэх" дүнтэй. Хүлээж авах (баталгаажуулах), бэлтгэж эхлэх, татгалзах. |
| Бүтээгдэхүүн | Ангиллаар шүүх, хайх, нэмэх/засах, устгах + "Буцаах", "Устгасан"-аас сэргээх, зураг upload, сонголтын бүлэг засах, үлдэгдэл асаах/унтраах. |
| Тайлан | Хугацаагаар: борлуулалт, өдрөөр, их зарагдсан, дууссан захиалгууд. |
| Ажилтан | Зөвхөн эзэмшигч: нэмэх, засах, идэвхгүй болгох, PIN шинэчлэх. |
| Тохиргоо | Нээх/хаах, ажлын цаг, хүргэлтийн төлбөр (эзэмшигч), шинэ захиалгын дуу. |

Realtime (Socket.IO) 5-р алхамд: одоохондоо `useFetch(..., { pollMs: POLL_MS })`.

## Шалгах

```bash
npm run lint
npm run typecheck
npm run test:e2e
```
E2E (Playwright): жинхэнэ backend-ийг `nandin_delivery_e2e` сан, 4301 порт дээр асааж (`e2e/start-backend.cjs`,
Postgres-ийн нууц үгийг `backend/.env`-ээс уншина), admin-ийг 3301 порт дээр build хийж ажиллуулна.
Анх удаа: `npx playwright install chromium`.
