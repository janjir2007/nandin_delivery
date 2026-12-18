import type { Metadata, Viewport } from "next";
import { Geologica } from "next/font/google";
import { Toaster } from "@/lib/toast";
import "./globals.css";

// Geologica: Ө, Ү, ₮ бүгд байдаг (CLAUDE.md)
const geologica = Geologica({ subsets: ["latin", "cyrillic"], variable: "--font-geologica", display: "swap" });

export const metadata: Metadata = {
  title: { default: "NandinMeat — Дэлгүүр", template: "%s · NandinMeat" },
  description: "Нандин Мийт King Tower дэлгүүрийн удирдлага",
  robots: { index: false, follow: false },
};

export const viewport: Viewport = { themeColor: "#650b1a", colorScheme: "light" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="mn" className={geologica.variable}>
      <body>
        {children}
        <Toaster />
      </body>
    </html>
  );
}
