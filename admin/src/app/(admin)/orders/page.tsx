import type { Metadata } from "next";
import { OrdersBoard } from "./board";

export const metadata: Metadata = { title: "Захиалга" };
export default function Page() {
  return <OrdersBoard />;
}
