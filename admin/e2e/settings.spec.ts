import { expect, test } from "@playwright/test";
import { adminToken, call, loginAs, ok, STAFF } from "./helpers";

type Settings = { tsFrom: string | null; tsTo: string | null };

// Цагаан сарын хүргэх өдрүүд: эзэмшигч өөрчилнө, апп /api/app/settings-ээс уншина
test("owner sets and clears Tsagaan Sar delivery days; the app sees them", async ({ page }) => {
  const token = await loginAs(page, "/settings");
  const before = await ok(call<Settings>("GET", "/api/admin/settings", { token }));
  try {
    const from = page.getByLabel("Цагаан сарын эхний өдөр");
    const to = page.getByLabel("Цагаан сарын сүүлийн өдөр");
    const form = page.locator("form").filter({ has: from });

    await from.fill("2027-02-02");
    await to.fill("2027-02-07");
    await form.getByRole("button", { name: "Хадгалах" }).click();
    await expect(page.getByText("Цагаан сарын өдрүүд хадгалагдлаа")).toBeVisible();
    await expect.poll(async () => (await call<Settings>("GET", "/api/app/settings")).body).toMatchObject({ tsFrom: "2027-02-02", tsTo: "2027-02-07" });

    // 90 хоног хүртэл болно (1/1 – 2/7 = 38 хоног)
    await from.fill("2027-01-01");
    await form.getByRole("button", { name: "Хадгалах" }).click();
    await expect.poll(async () => (await call<Settings>("GET", "/api/app/settings")).body).toMatchObject({ tsFrom: "2027-01-01", tsTo: "2027-02-07" });

    // Серверийн шалгалт: 90 хоногоос урт (11/1 – 2/7)
    await from.fill("2026-11-01");
    await form.getByRole("button", { name: "Хадгалах" }).click();
    await expect(page.getByText("Цагаан сарын хүргэлт 90 хоногоос урт байж болохгүй.")).toBeVisible();

    await form.getByRole("button", { name: "Цэвэрлэх" }).click();
    await form.getByRole("button", { name: "Хадгалах" }).click();
    await expect(page.getByText("Цагаан сарын урьдчилсан захиалга хаагдлаа")).toBeVisible();
    await expect.poll(async () => (await call<Settings>("GET", "/api/app/settings")).body).toMatchObject({ tsFrom: null, tsTo: null });
  } finally {
    await call("PUT", "/api/admin/settings", { token, body: { tsFrom: before.tsFrom, tsTo: before.tsTo } });
  }
});

test("staff admin cannot change Tsagaan Sar days", async ({ page }) => {
  await loginAs(page, "/settings", STAFF);
  await expect(page.getByLabel("Цагаан сарын эхний өдөр")).toBeDisabled();
  const res = await call("PUT", "/api/admin/settings", { token: await adminToken(STAFF), body: { tsFrom: "2027-02-01", tsTo: "2027-02-06" } });
  expect(res.status).toBe(403);
});
