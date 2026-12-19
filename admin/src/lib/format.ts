import { API_URL } from "./api";
import type { CategoryKey, Order, OrderItem, OrderStatus, Product } from "./types";

// Мөнгө: 32,900₮
export const money = (n: number) => `${Math.round(n).toLocaleString("en-US")}₮`;

// Жин: 0.1 кг нарийвчлал
export const kg = (n: number) => `${Number(n.toFixed(1))} кг`;

// Бүх огноо, цаг Улаанбаатарын цагаар (компьютерийн цагийн бүсээс үл хамаарна)
const TZ = "Asia/Ulaanbaatar";
const fmt = new Intl.DateTimeFormat("en-US", {
  timeZone: TZ,
  year: "numeric",
  month: "2-digit",
  day: "2-digit",
  hour: "2-digit",
  minute: "2-digit",
  hourCycle: "h23",
});
function parts(value: string | Date) {
  const d = typeof value === "string" ? new Date(value) : value;
  return Object.fromEntries(fmt.formatToParts(d).map((p) => [p.type, p.value]));
}
export function dateTime(value: string | Date): string {
  const p = parts(value);
  return `${p.year}-${p.month}-${p.day} ${p.hour}:${p.minute}`;
}
export const time = (value: string | Date) => {
  const p = parts(value);
  return `${p.hour}:${p.minute}`;
};
export function ubDate(value: string | Date = new Date()): string {
  const p = parts(value);
  return `${p.year}-${p.month}-${p.day}`;
}
export function addDays(ymd: string, days: number) {
  const d = new Date(`${ymd}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

export const WEEKDAYS = ["Ням", "Даваа", "Мягмар", "Лхагва", "Пүрэв", "Баасан", "Бямба"];
// "2027-02-01" → "2/1, Даваа" (demo-ийн TSD)
export function dayLabel(ymd: string) {
  const d = new Date(`${ymd}T00:00:00Z`);
  return `${d.getUTCMonth() + 1}/${d.getUTCDate()}, ${WEEKDAYS[d.getUTCDay()]}`;
}

// Хүргэх цаг: "Аль болох хурдан", "Өнөөдөр 18:00–19:00", "Маргааш 10:00–11:00", ЦС: "Урьдчилсан, 2/3, Лхагва"
export function whenText(o: Pick<Order, "type" | "asap" | "deliveryDate" | "timeSlot">, today = ubDate()): string {
  if (o.type === "ts") return o.deliveryDate ? `Урьдчилсан, ${dayLabel(o.deliveryDate)}` : "Урьдчилсан";
  if (o.asap || !o.timeSlot) return "Аль болох хурдан";
  if (!o.deliveryDate) return o.timeSlot;
  const day = o.deliveryDate === today ? "Өнөөдөр" : o.deliveryDate === addDays(today, 1) ? "Маргааш" : dayLabel(o.deliveryDate);
  return `${day} ${o.timeSlot}`;
}

export const STATUS_LABEL: Record<OrderStatus, string> = {
  new: "Шинэ",
  preparing: "Бэлтгэж байна",
  ready: "Хүргэлтэд бэлэн",
  on_the_way: "Замд явна",
  delivered: "Хүргэсэн",
  cancelled: "Цуцалсан",
};

export const CATEGORIES: { key: CategoryKey; label: string; tint: string }[] = [
  { key: "hot", label: "Халуун хоол", tint: "var(--hot)" },
  { key: "frozen", label: "Хөлдөөсөн", tint: "var(--ice)" },
  { key: "raw", label: "Шинэ мах", tint: "var(--pink)" },
  { key: "ts", label: "Цагаан сар", tint: "#cfe0f5" },
];
export const tintOf = (key: CategoryKey) => CATEGORIES.find((c) => c.key === key)?.tint ?? "var(--pink)";

// demo-ийн RJR, CXR
export const REJECT_REASONS = ["Бүтээгдэхүүн дууссан", "Хэт завгүй", "Хүргэх боломжгүй"];
export const CANCEL_REASONS = ["Хаяг буруу", "Захиалагч холбогдохгүй байна", "Бүтээгдэхүүн дууссан"];

export const PAYMENT_LABEL = { qpay: "QPay", card: "Банкны карт", cash: "Бэлнээр" } as const;

// QPay-ээр төлөх ёстой ч төлөгдөөгүй: дэлгүүр бэлтгэж эхлэхгүй
export const awaitingPayment = (o: Order) => o.paymentMethod === "qpay" && o.paymentStatus === "unpaid";

// Тоо хэмжээ: "2 ш", "1.5 кг", "18 кг (5 кг × 3, 2 кг × 1, 1 кг × 1)"
export function qty(i: OrderItem) {
  if (i.unit === "piece") return `${i.quantity} ш`;
  if (i.unit === "kg") return i.weighedKg != null ? `${kg(i.weighedKg)} (захиалсан ${kg(i.quantity)})` : kg(i.quantity);
  const packs = [5, 2, 1]
    .filter((s) => i.packs[s])
    .map((s) => `${s} кг × ${i.packs[s]}`)
    .join(", ");
  return `${kg(i.quantity)}${packs ? ` (${packs})` : ""}${i.discountPct ? `, −${i.discountPct}%` : ""}`;
}

// Сонголтууд: "Том, Бяслагтай зах, + Мөөг". Анхдагч 0₮-ийн сонголтыг (Дунд, Энгийн зах) ч харуулна.
export const optionText = (i: OrderItem) => i.options.map((o) => o.name).join(", ");

export function imageSrc(image: string): string {
  return image.startsWith("/uploads/") ? `${API_URL}${image}` : "";
}

export const unitPrice = (p: Pick<Product, "price" | "unit">) => `${money(p.price)}${p.unit === "piece" ? "" : " / кг"}`;
