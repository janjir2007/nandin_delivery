import type { Metadata } from "next";
import { SettingsPage } from "./settings";

export const metadata: Metadata = { title: "Тохиргоо" };
export default function Page() {
  return <SettingsPage />;
}
