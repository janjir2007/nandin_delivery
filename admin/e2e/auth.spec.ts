import { expect, test } from "@playwright/test";
import { loginAs, OWNER, STAFF, TOKEN_KEY } from "./helpers";

test("wrong password shows the API message; right login opens the order board", async ({ page }) => {
  await page.goto("/login");
  await expect(page.getByRole("heading", { name: "Дэлгүүрийн нэвтрэлт" })).toBeVisible();
  await page.getByLabel("Имэйл").fill(OWNER.email);
  await page.getByLabel("Нууц үг").fill("definitely-wrong");
  await page.getByRole("button", { name: "Нэвтрэх" }).click();
  await expect(page.locator("form").getByRole("alert")).toContainText("Имэйл эсвэл нууц үг буруу байна.");

  await page.getByLabel("Нууц үг").fill(OWNER.password());
  await page.getByRole("button", { name: "Нэвтрэх" }).click();
  await expect(page).toHaveURL(/\/orders$/);
  await expect(page.getByRole("heading", { name: "Захиалга", level: 1 })).toBeVisible();
  for (const col of ["Шинэ", "Бэлтгэж байна", "Хүргэлтэд бэлэн", "Замд явна"]) {
    await expect(page.getByRole("region", { name: col, exact: true })).toBeVisible();
  }
});

test("pages need a login and return to the page afterwards", async ({ page }) => {
  await page.goto("/products");
  await expect(page).toHaveURL(/\/login\?next=%2Fproducts/);
  await page.getByLabel("Имэйл").fill(OWNER.email);
  await page.getByLabel("Нууц үг").fill(OWNER.password());
  await page.getByRole("button", { name: "Нэвтрэх" }).click();
  await expect(page).toHaveURL(/\/products$/);
  await expect(page.getByRole("heading", { name: "Бүтээгдэхүүн", level: 1 })).toBeVisible();
});

test("logout clears the token", async ({ page }) => {
  await loginAs(page);
  await page.locator("nav.side").getByRole("button", { name: "Гарах" }).click();
  await expect(page).toHaveURL(/\/login/);
  expect(await page.evaluate((k) => localStorage.getItem(k), TOKEN_KEY)).toBeNull();
});

test("staff admin does not see Ажилтан", async ({ page }) => {
  await loginAs(page, "/orders", STAFF);
  await expect(page.locator("nav.side").getByRole("link", { name: "Бүтээгдэхүүн" })).toBeVisible();
  await expect(page.locator("nav.side").getByRole("link", { name: "Ажилтан" })).toHaveCount(0);
});
