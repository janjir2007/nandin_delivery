import { expect, test, type Page } from "@playwright/test";
import { call, fixture, loginAs, ok, uid } from "./helpers";

const row = (page: Page, name: string) => page.locator(`.li[data-product="${name}"]`);

async function addProduct(page: Page, name: string) {
  await page.getByRole("button", { name: "Шинэ нэмэх" }).click();
  await expect(page.getByRole("heading", { name: "Шинэ бүтээгдэхүүн" })).toBeVisible();
  await page.getByRole("group", { name: "Ангилал" }).getByRole("button", { name: "Шинэ мах" }).click();
  await page.getByRole("group", { name: "Амьтан" }).getByRole("button", { name: "Хонь" }).click();
  await page.getByLabel("Нэр", { exact: true }).fill(name);
  await page.getByLabel("1 кг-ийн үнэ, ₮").fill("21900");
  await page.getByLabel("Хэсэг").fill("Хавирга");
  await page.getByLabel("Товч тайлбар").fill("Шөл, шарахад");
  await expect(page.getByRole("complementary", { name: "Урьдчилан харах" })).toContainText(name);
  await page.getByRole("button", { name: "Хадгалах" }).click();
  await expect(row(page, name)).toBeVisible();
}

test("add a product; it shows in the list and in the customer catalog", async ({ page }) => {
  await loginAs(page, "/products");
  const name = `Хонины шинэ хавирга ${uid()}`;
  await addProduct(page, name);
  await expect(row(page, name)).toContainText("21,900₮ / кг");
  await expect(row(page, name)).toContainText("Шинэ мах, Шөл, шарахад");
  const catalog = await ok(call<{ name: string; unit: string; animal: { key: string } }[]>("GET", "/api/app/products?category=raw"));
  const p = catalog.find((x) => x.name === name);
  expect(p?.unit).toBe("kg");
  expect(p?.animal.key).toBe("sheep");
});

test("delete a product, then undo; delete again and restore from Устгасан", async ({ page }) => {
  await loginAs(page, "/products");
  const name = `Устгах бараа ${uid()}`;
  await addProduct(page, name);

  await row(page, name).getByRole("button", { name: `${name} засах` }).click();
  await page.getByRole("button", { name: "Бүтээгдэхүүн устгах" }).click();
  await page.getByRole("button", { name: "Тийм, устгах" }).click();
  const undo = page.locator(".al");
  await expect(undo).toContainText(`${name} устгагдлаа`);
  await expect(row(page, name)).toHaveCount(0);
  let catalog = await ok(call<{ name: string }[]>("GET", "/api/app/products"));
  expect(catalog.some((x) => x.name === name)).toBe(false);

  await undo.getByRole("button", { name: "Буцаах" }).click();
  await expect(row(page, name)).toBeVisible();
  await expect(undo).toHaveCount(0);
  catalog = await ok(call<{ name: string }[]>("GET", "/api/app/products"));
  expect(catalog.some((x) => x.name === name)).toBe(true);

  await row(page, name).getByRole("button", { name: `${name} засах` }).click();
  await page.getByRole("button", { name: "Бүтээгдэхүүн устгах" }).click();
  await page.getByRole("button", { name: "Тийм, устгах" }).click();
  await page.getByRole("group", { name: "Ангилал" }).getByRole("button", { name: "Устгасан" }).click();
  await row(page, name).getByRole("button", { name: `${name} сэргээх` }).click();
  await expect(page.getByText(`${name} сэргээгдлээ`)).toBeVisible();
  await page.getByRole("group", { name: "Ангилал" }).getByRole("button", { name: "Бүгд" }).click();
  await expect(row(page, name)).toBeVisible();
});

test("in-stock switch, edit options and upload an image", async ({ page }) => {
  await loginAs(page, "/products");
  await page.getByRole("group", { name: "Ангилал" }).getByRole("button", { name: "Халуун хоол" }).click();
  const pizza = "Ногоотой пицца";
  const sw = page.getByRole("switch", { name: `${pizza} зарагдаж байгаа` });
  await expect(sw).toHaveAttribute("aria-checked", "true");
  await sw.click();
  await expect(sw).toHaveAttribute("aria-checked", "false");
  await expect(row(page, pizza)).toContainText("Дууссан");
  let p = (await ok(call<{ name: string; inStock: boolean }[]>("GET", "/api/app/products?category=hot"))).find((x) => x.name === pizza)!;
  expect(p.inStock).toBe(false);
  await sw.click();
  await expect(sw).toHaveAttribute("aria-checked", "true");

  await row(page, pizza).getByRole("button", { name: `${pizza} засах` }).click();
  // Нэмэлт бүлэгт шинэ сонголт
  const extras = page.locator("fieldset.og").filter({ has: page.locator('input[value="Нэмэлт"]') });
  await extras.getByRole("button", { name: "Сонголт нэмэх" }).click();
  await extras.getByLabel("Сонголтын нэр").last().fill("Эрдэнэ шиш");
  await extras.getByLabel("Үнийн нэмэгдэл, ₮").last().fill("1500");
  await page.getByLabel("Зураг оруулах").setInputFiles(fixture("pixel.png"));
  await page.getByRole("button", { name: "Хадгалах" }).click();
  await expect(page.getByText("Хадгаллаа")).toBeVisible();

  type Full = { name: string; image: string; optionGroups: { title: string; options: { name: string; priceDelta: number }[] }[] };
  p = (await ok(call<Full[]>("GET", "/api/app/products?category=hot"))).find((x) => x.name === pizza)! as Full & { inStock: boolean };
  const full = p as unknown as Full;
  expect(full.image).toMatch(/^\/uploads\/.+\.png$/);
  const extra = full.optionGroups.find((g) => g.title === "Нэмэлт")!.options.find((o) => o.name === "Эрдэнэ шиш");
  expect(extra?.priceDelta).toBe(1500);
  await expect(row(page, pizza).locator("img")).toBeVisible();
});
