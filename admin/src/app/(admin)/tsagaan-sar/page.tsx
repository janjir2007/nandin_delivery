import type { Metadata } from "next";
import { TsagaanSar } from "./tsar";

export const metadata: Metadata = { title: "Цагаан сар" };
export default function Page() {
  return <TsagaanSar />;
}
