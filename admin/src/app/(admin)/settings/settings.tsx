"use client";

import { useState } from "react";
import { PageHeader } from "@/components/page-header";
import { DataView } from "@/components/states";
import { Switch } from "@/components/switch";
import { api } from "@/lib/api";
import { useAdmin } from "@/lib/auth";
import { errorText, invalidate, useBusy, useFetch } from "@/lib/hooks";
import { beep } from "@/lib/sound";
import { toast } from "@/lib/toast";
import type { Settings } from "@/lib/types";

export function SettingsPage() {
  const load = useFetch<Settings>("/settings");
  return (
    <>
      <PageHeader title="Тохиргоо" />
      <div className="pg">
        <DataView load={load}>{(s) => <SettingsForm key={JSON.stringify(s)} s={s} />}</DataView>
      </div>
    </>
  );
}

function SettingsForm({ s }: { s: Settings }) {
  const owner = useAdmin().role === "owner";
  const { busy, run } = useBusy();
  const [fee, setFee] = useState(String(s.deliveryFee));
  const save = (body: Partial<Settings>, message = "Хадгаллаа") =>
    run(async () => {
      try {
        await api("/settings", { method: "PUT", body });
        invalidate();
        toast(message);
      } catch (e) {
        toast(errorText(e));
        invalidate();
      }
    });

  const hourSelect = (key: "openHour" | "closeHour", label: string, from: number, to: number) => (
    <select className="fi" aria-label={label} value={s[key]} disabled={!owner || busy} onChange={(e) => save({ [key]: Number(e.target.value) })}>
      {Array.from({ length: to - from + 1 }, (_, i) => from + i).map((h) => (
        <option key={h} value={h}>
          {h}:00
        </option>
      ))}
    </select>
  );

  return (
    <>
      <div className="box" style={{ paddingBlock: 2 }}>
        <div className="ln">
          <span className="g">
            <b>Захиалга авч байна</b>
            <br />
            <span className="mute s">
              Унтраавал энгийн захиалга авахгүй. Цагаан сарын урьдчилсан захиалга авсаар.{" "}
              {s.isOpen && !s.openNow && "Одоо ажлын цагаас гадуур байна."}
            </span>
          </span>
          <Switch checked={s.isOpen} label="Захиалга авч байна" disabled={busy} onChange={(v) => save({ isOpen: v }, v ? "Дэлгүүр нээгдлээ" : "Дэлгүүр хаагдлаа")} />
        </div>
        <div className="ln" style={{ flexWrap: "wrap", padding: "8px 0" }}>
          <b className="g">Ажлын цаг</b>
          <span className="row">
            {hourSelect("openHour", "Нээх цаг", 6, 14)}–{hourSelect("closeHour", "Хаах цаг", 16, 24)}
          </span>
        </div>
        <form
          className="ln"
          onSubmit={(e) => {
            e.preventDefault();
            const n = Number(fee);
            if (!Number.isInteger(n) || n < 0 || n > 50000) return toast("Хүргэлтийн төлбөр 0–50,000₮ байна.");
            if (n !== s.deliveryFee) save({ deliveryFee: n });
          }}
        >
          <label className="g" htmlFor="cfee">
            <b>Хүргэлтийн төлбөр, ₮</b>
          </label>
          <input className="fi n" id="cfee" type="number" inputMode="numeric" min={0} max={50000} step={500} value={fee} disabled={!owner} onChange={(e) => setFee(e.target.value)} />
          <button type="submit" className="mini2" disabled={!owner || busy || fee === String(s.deliveryFee)}>
            Хадгалах
          </button>
        </form>
        <div className="ln">
          <span className="g">
            <b>Шинэ захиалгын дуу</b>
          </span>
          <button type="button" className="mini2" onClick={beep}>
            Сонсох
          </button>
          <Switch checked={s.soundOn} label="Шинэ захиалгын дуу" disabled={busy} onChange={(v) => save({ soundOn: v })} />
        </div>
      </div>
      {!owner && <p className="note">Ажлын цаг, хүргэлтийн төлбөрийг зөвхөн эзэмшигч өөрчилнө.</p>}
    </>
  );
}
