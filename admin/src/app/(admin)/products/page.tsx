import type { Metadata } from "next";
import { ProductsPage } from "./products";

export const metadata: Metadata = { title: "Бүтээгдэхүүн" };
export default function Page() {
  return <ProductsPage />;
}
