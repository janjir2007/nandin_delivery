import { expect, test, type Page } from "@playwright/test";
import { adminToken, call, customer, loginAs, money, ok, order, type OrderRow, product, staffToken } from "./helpers";

const column = (page: Page, name: string) => page.getByRole("region", { name, exact: true });
const card = (page: Page, number: number) => page.locator(`.oc[data-order="${number}"]`);

test("store moves an order new → preparing (weighs) → ready; courier's step shows up", async ({ page }) => {
  const c = await customer("Б. Номин");
  const z2 = await product("z2");
  const p8 = await product("p8");
  const o = await order(c, { items: [{ productId: z2.id }, { productId: p8.id, kg: 1.5 }] });
  await loginAs(page);

  const newCol = column(page, "Шинэ");
  await expect(newCol.locator(`[data-order="${o.number}"]`)).toBeVisible();
  await expect(card(page, o.number)).toContainText(money(o.total));
  await expect(card(page, o.number)).toContainText(`Хүргэхэд авах: ${money(o.total)}`);
  // Захиалагчийн сонгосон хүргэх цаг
  await expect(card(page, o.number)).toContainText("Маргааш 10:00–11:00");

  await card(page, o.number).getByRole("button", { name: "Хүлээж авах" }).click();
  await expect(column(page, "Бэлтгэж байна").locator(`[data-order="${o.number}"]`)).toBeVisible();

  // Кг-ийн бараатай тул эхлээд жинлэнэ
  await card(page, o.number).getByRole("button", { name: "Жинлэх" }).click();
  const detail = page.getByRole("complementary", { name: `Захиалга №${o.number}` });
  await expect(detail).toBeVisible();
  await detail.getByLabel("Үхрийн гол махан стейк, жинлэсэн кг").fill("1.6");
  await detail.getByRole("button", { name: "Жинлэх" }).click();
  await expect(page.getByText("жинлэгдлээ")).toBeVisible();
  const total = 29900 + Math.round(39900 * 1.6) + 5000;
  await expect(detail).toContainText(money(Math.round(39900 * 1.6)));
  await expect(card(page, o.number)).toContainText(money(total));

  await card(page, o.number).getByRole("button", { name: "Бэлэн боллоо" }).click();
  await expect(column(page, "Хүргэлтэд бэлэн").locator(`[data-order="${o.number}"]`)).toBeVisible();
  await expect(card(page, o.number).getByRole("button", { name: /Хүлээж авах|Бэлэн боллоо/ })).toHaveCount(0);

  // Хүргэлтийн ажилтан (апп) авч явна → самбар 10 секундэд шинэчлэгдэнэ
  const k1 = await staffToken("K-01");
  await ok(call("POST", `/api/staff/orders/${o.id}/status`, { token: k1, body: { status: "on_the_way" } }));
  await expect(column(page, "Замд явна").locator(`[data-order="${o.number}"]`)).toBeVisible({ timeout: 15_000 });
  await expect(detail).toContainText("Э. Бат-Эрдэнэ");
  await expect(detail).toContainText(`Хүргэхэд авах${money(total)}`);

  const final = await ok(call<OrderRow>("GET", `/api/admin/orders/${o.id}`, { token: await adminToken() }));
  expect(final.status).toBe("on_the_way");
});

test("unpaid QPay order waits for payment and cannot be started", async ({ page }) => {
  const c = await customer();
  const z1 = await product("z1");
  const o = await order(c, { items: [{ productId: z1.id }], paymentMethod: "qpay" });
  await loginAs(page);
  const cardEl = card(page, o.number);
  await expect(cardEl).toContainText("Төлбөр хүлээж байна");
  await expect(cardEl.getByRole("button", { name: "Хүлээж авах" })).toHaveCount(0);
  await cardEl.getByRole("button", { name: `Захиалга №${o.number}` }).click();
  const detail = page.getByRole("complementary", { name: `Захиалга №${o.number}` });
  await expect(detail).toContainText("QPay, төлбөр хүлээж байна");
  await expect(detail.getByRole("button", { name: "Хүлээж авах" })).toHaveCount(0);

  // Төлөгдсөний дараа (mock) эхлүүлж болно
  const inv = await ok(call<{ mockPayPath: string }>("POST", `/api/app/orders/${o.id}/pay`, { token: c.token }));
  await ok(call("POST", inv.mockPayPath));
  await expect(cardEl.getByRole("button", { name: "Хүлээж авах" })).toBeVisible({ timeout: 15_000 });
  await expect(cardEl).toContainText("Төлсөн");
  await cardEl.getByRole("button", { name: "Хүлээж авах" }).click();
  await expect(column(page, "Бэлтгэж байна").locator(`[data-order="${o.number}"]`)).toBeVisible();
});

test("reject a new order with a reason", async ({ page }) => {
  const c = await customer();
  const c5 = await product("c5");
  const o = await order(c, { items: [{ productId: c5.id }] });
  await loginAs(page);
  await card(page, o.number).getByRole("button", { name: `Захиалга №${o.number}` }).click();
  const detail = page.getByRole("complementary", { name: `Захиалга №${o.number}` });
  await detail.getByRole("button", { name: "Татгалзах" }).click();
  await detail.getByRole("group", { name: "Татгалзах шалтгаан" }).getByRole("button", { name: "Хэт завгүй" }).click();
  await expect(card(page, o.number)).toHaveCount(0);
  const row = await ok(call<OrderRow>("GET", `/api/admin/orders/${o.id}`, { token: await adminToken() }));
  expect(row.status).toBe("cancelled");
  expect(row.rejectReason).toBe("Хэт завгүй");
});

test("a new order arriving while the board is open is announced and highlighted", async ({ page }) => {
  await loginAs(page);
  await expect(column(page, "Шинэ")).toBeVisible();
  const c = await customer();
  const z2 = await product("z2");
  const o = await order(c, { items: [{ productId: z2.id }] });
  const alert = page.locator(".al");
  await expect(alert).toContainText(`Шинэ захиалга №${o.number}`, { timeout: 15_000 });
  await expect(card(page, o.number)).toHaveClass(/fresh/);
  await alert.getByRole("button", { name: "Харах" }).click();
  await expect(page.getByRole("complementary", { name: `Захиалга №${o.number}` })).toBeVisible();
});
