"use client";

import { BarChart3, ClipboardList, LogOut, Settings, ShoppingBag, Star, Users } from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { use, useEffect } from "react";
import { browser } from "react-dom";
import { api, toQuery } from "@/lib/api";
import { AdminContext, clearToken, useToken } from "@/lib/auth";
import { POLL_MS, useFetch, useLoad } from "@/lib/hooks";
import { toast } from "@/lib/toast";
import type { Admin, Order, Page } from "@/lib/types";
import { ErrorState, Loading } from "./states";

// demo-ийн store(): NandinMeat / King Tower, зүүн талын цэс
const NAV = [
  { href: "/orders", label: "Захиалга", Icon: ClipboardList, count: "board" as const },
  { href: "/tsagaan-sar", label: "Цагаан сар", Icon: Star, count: "ts" as const },
  { href: "/products", label: "Бүтээгдэхүүн", Icon: ShoppingBag },
  { href: "/history", label: "Тайлан", Icon: BarChart3 },
  { href: "/staff", label: "Ажилтан", Icon: Users, owner: true },
  { href: "/settings", label: "Тохиргоо", Icon: Settings },
];

export function Shell({ children }: { children: React.ReactNode }) {
  use(browser("Админы нэвтрэлт браузерт хадгалагдана."));
  const token = useToken();
  const router = useRouter();
  const me = useLoad(token ? `me:${token}` : null, () => api<Admin>("/me"));

  useEffect(() => {
    if (token) return;
    const here = window.location.pathname + window.location.search;
    router.replace(here === "/" || here.startsWith("/login") ? "/login" : `/login?next=${encodeURIComponent(here)}`);
  }, [token, router]);

  if (!token) return <FullScreen><Loading label="Нэвтрэх хуудас руу шилжиж байна…" /></FullScreen>;
  if (me.error && !me.data) return <FullScreen><div className="lgn"><ErrorState message={me.error} onRetry={me.reload} /></div></FullScreen>;
  if (!me.data) return <FullScreen><Loading /></FullScreen>;

  return (
    <AdminContext value={me.data}>
      <div className="adm">
        <Side admin={me.data} />
        <main className="main" id="main">
          {children}
        </main>
      </div>
    </AdminContext>
  );
}

export function FullScreen({ children }: { children: React.ReactNode }) {
  return <div className="fullscreen">{children}</div>;
}

function Side({ admin }: { admin: Admin }) {
  const pathname = usePathname();
  // Цэсний тоо: шинэ захиалга, баталгаажаагүй ЦС-ын захиалга
  const fresh = useFetch<Page<Order>>(`/orders${toQuery({ status: "new", limit: 100 })}`, { pollMs: POLL_MS }).data;
  const counts = {
    board: fresh?.items.filter((o) => o.type === "normal").length ?? 0,
    ts: fresh?.items.filter((o) => o.type === "ts" && !o.confirmedAt).length ?? 0,
  };
  const logout = () => {
    clearToken();
    toast("Системээс гарлаа.");
  };
  return (
    <nav className="side" aria-label="Үндсэн цэс">
      <b>NandinMeat</b>
      <p className="mute s">King Tower</p>
      {NAV.filter((n) => !n.owner || admin.role === "owner").map(({ href, label, Icon, count }) => {
        const active = pathname === href || pathname.startsWith(`${href}/`);
        const n = count ? counts[count] : 0;
        return (
          <Link key={href} href={href} aria-current={active ? "page" : undefined}>
            <Icon size={22} aria-hidden />
            {label}
            {n > 0 && (
              <span className="bdg" aria-label={`${n} шинэ`}>
                {n}
              </span>
            )}
          </Link>
        );
      })}
      <div className="who">
        <b>{admin.name}</b>
        <span className="mute">{admin.role === "owner" ? "Эзэмшигч" : "Ажилтан"}</span>
      </div>
      <button type="button" onClick={logout}>
        <LogOut size={22} aria-hidden />
        Гарах
      </button>
    </nav>
  );
}
