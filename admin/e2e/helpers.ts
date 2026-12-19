import { expect, type Page } from "@playwright/test";
import path from "node:path";

export const API = "http://localhost:4301";
export const TOKEN_KEY = "nandin-admin-token";
export const OWNER = { email: "owner@e2e.mn", password: () => process.env.E2E_ADMIN_PASSWORD! };
export const STAFF = { email: "staff@e2e.mn", password: () => process.env.E2E_STAFF_PASSWORD! };

type Opts = { token?: string; body?: unknown };

// Node талаас API шууд дуудаж тестийн өгөгдөл бэлдэнэ
export async function call<T = unknown>(method: string, url: string, { token, body }: Opts = {}): Promise<{ status: number; body: T }> {
  const headers: Record<string, string> = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers["Content-Type"] = "application/json";
  const res = await fetch(API + url, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await res.text();
  let data: unknown = text;
  try {
    data = JSON.parse(text);
  } catch {
    // хоосон
  }
  return { status: res.status, body: data as T };
}

export async function ok<T>(p: Promise<{ status: number; body: T }>, status = 200): Promise<T> {
  const res = await p;
  expect(res.status, JSON.stringify(res.body)).toBe(status);
  return res.body;
}

export async function adminToken(who = OWNER): Promise<string> {
  return (await ok(call<{ token: string }>("POST", "/api/admin/login", { body: { email: who.email, password: who.password() } }))).token;
}

// Маягтгүйгээр нэвтэрнэ (маягт өөрийн тесттэй)
export async function loginAs(page: Page, to = "/orders", who = OWNER) {
  const token = await adminToken(who);
  await page.goto("/login");
  await page.evaluate(([k, t]) => localStorage.setItem(k, t), [TOKEN_KEY, token]);
  await page.goto(to);
  await expect(page.locator("nav.side")).toBeVisible();
  return token;
}

let seq = 0;
export const uid = () => `${Date.now() % 100000}${seq++}`.slice(-6);
const phone = () => `8${String(Date.now()).slice(-4)}${String(seq++ % 1000).padStart(3, "0")}`;

export type Customer = { token: string; addressId: number };
export async function customer(name = "Тест Захиалагч"): Promise<Customer> {
  const p = phone();
  await ok(call("POST", "/api/app/auth/send-code", { body: { phone: p } }));
  const { token } = await ok(call<{ token: string }>("POST", "/api/app/auth/verify", { body: { phone: p, code: "1234" } }));
  await ok(call("PUT", "/api/app/me", { token, body: { name } }));
  const addr = await ok(call<{ id: number }>("POST", "/api/app/addresses", { token, body: { label: "Гэр", text: "Хан-Уул, 15-р хороо, 24-р байр" } }), 201);
  return { token, addressId: addr.id };
}

type Product = { id: number; code: string; name: string; price: number };
let catalog: Product[] | undefined;
export async function product(code: string) {
  catalog ??= await ok(call<Product[]>("GET", "/api/app/products"));
  const p = catalog.find((x) => x.code === code);
  if (!p) throw new Error(`no product ${code}`);
  return p;
}

export type OrderRow = { id: number; number: number; status: string; total: number; toCollect?: number; rejectReason: string; items: { id: number; total: number }[]; qpayInvoiceId?: string };

// Маргааш (УБ цагаар) YYYY-MM-DD
export function ubTomorrow() {
  const p = Object.fromEntries(
    new Intl.DateTimeFormat("en-US", { timeZone: "Asia/Ulaanbaatar", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(new Date()).map((x) => [x.type, x.value]),
  );
  const d = new Date(`${p.year}-${p.month}-${p.day}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + 1);
  return d.toISOString().slice(0, 10);
}

// Хүргэх цаг заавал. "Аль болох хурдан" зөвхөн ажлын цагт тул тест хэзээ ч ажиллахаар маргаашийн цагийг товлоно.
export async function order(c: Customer, body: Record<string, unknown>) {
  return ok(
    call<OrderRow>("POST", "/api/app/orders", {
      token: c.token,
      body: { addressId: c.addressId, paymentMethod: "cash", deliveryDate: ubTomorrow(), timeSlot: "10:00–11:00", ...body },
    }),
    201,
  );
}

export async function staffToken(code: string) {
  return (await ok(call<{ token: string }>("POST", "/api/staff/login", { body: { code, pin: "1234" } }))).token;
}

export const money = (n: number) => `${Math.round(n).toLocaleString("en-US")}₮`;
export const fixture = (name: string) => path.join(__dirname, "fixtures", name);
