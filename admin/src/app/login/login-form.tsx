"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { use, useEffect, useState } from "react";
import { browser } from "react-dom";
import { FullScreen } from "@/components/shell";
import { api, ApiError } from "@/lib/api";
import { setToken, takeExpired, useToken } from "@/lib/auth";
import { useBusy } from "@/lib/hooks";
import type { Admin } from "@/lib/types";

const safeNext = (next: string | null) => (next && next.startsWith("/") && !next.startsWith("//") && !next.includes("\\") && !next.startsWith("/login") ? next : "/orders");

export function LoginForm() {
  use(browser("Нэвтрэлт браузерт хадгалагдана."));
  const router = useRouter();
  const params = useSearchParams();
  const token = useToken();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<{ text: string; limited: boolean } | null>(() =>
    takeExpired() ? { text: "Нэвтрэлтийн хугацаа дууссан байна. Дахин нэвтэрнэ үү.", limited: false } : null,
  );
  const { busy, run } = useBusy();
  const next = safeNext(params.get("next"));

  useEffect(() => {
    if (token) router.replace(next);
  }, [token, next, router]);

  const submit = () =>
    run(async () => {
      setError(null);
      if (!email.trim() || !password) {
        setError({ text: "Имэйл, нууц үгээ оруулна уу.", limited: false });
        return;
      }
      try {
        const res = await api<{ token: string; admin: Admin }>("/login", { method: "POST", body: { email: email.trim(), password } });
        setToken(res.token);
      } catch (e) {
        setError({ text: e instanceof Error ? e.message : "Алдаа гарлаа.", limited: e instanceof ApiError && e.status === 429 });
        setPassword("");
      }
    });

  return (
    <FullScreen>
      <form
        className="lgn"
        noValidate
        onSubmit={(e) => {
          e.preventDefault();
          submit();
        }}
      >
        <div className="brand">
          <b>NandinMeat</b>
          <span className="mute s">King Tower</span>
        </div>
        <div>
          <h1>Дэлгүүрийн нэвтрэлт</h1>
          <p className="mute">Админы имэйл, нууц үгээр нэвтэрнэ.</p>
        </div>
        <div className="fl">
          <label htmlFor="email">Имэйл</label>
          <div className="in">
            <input id="email" name="email" type="email" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} autoFocus />
          </div>
        </div>
        <div className="fl">
          <label htmlFor="password">Нууц үг</label>
          <div className="in">
            <input id="password" name="password" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
          </div>
        </div>
        {error && (
          <div className={error.limited ? "form-error warn" : "form-error"} role="alert">
            {error.limited && <b>Түр хаагдсан. </b>}
            {error.text}
          </div>
        )}
        <button type="submit" className="btn full" disabled={busy}>
          {busy ? "Нэвтэрч байна…" : "Нэвтрэх"}
        </button>
      </form>
    </FullScreen>
  );
}
