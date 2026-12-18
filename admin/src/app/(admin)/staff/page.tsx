import type { Metadata } from "next";
import { StaffPage } from "./staff";

export const metadata: Metadata = { title: "Ажилтан" };
export default function Page() {
  return <StaffPage />;
}
