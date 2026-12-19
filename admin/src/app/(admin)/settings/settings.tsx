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
  const [tsFrom, setTsFrom] = useState(s.tsFrom ?? "");
  const [tsTo, setTsTo] = useState(s.tsTo ?? "");
  const tsChanged = tsFrom !== (s.tsFrom ?? "") || tsTo !== (s.tsTo ?? "");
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
              Унтраавал зөвхөн цаг товлосон захиалга авна («Аль болох хурдан» хаагдана). Цагаан сарын урьдчилсан захиалга авсаар.{" "}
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
        <form
          className="ln"
          style={{ flexWrap: "wrap", gap: 8, padding: "8px 0" }}
          onSubmit={(e) => {
            e.preventDefault();
            if (!tsFrom !== !tsTo) return toast("Эхний ба сүүлийн өдрийг хоёуланг нь сонгоно уу.");
            if (tsFrom && tsFrom > tsTo) return toast("Сүүлийн өдөр эхний өдрөөс хойш байна.");
            save({ tsFrom: tsFrom || null, tsTo: tsTo || null }, tsFrom ? "Цагаан сарын өдрүүд хадгалагдлаа" : "Цагаан сарын урьдчилсан захиалга хаагдлаа");
          }}
        >
          <span className="g" style={{ flexBasis: "100%" }}>
            <b>Цагаан сарын хүргэх өдрүүд</b>
            <br />
            <span className="mute s">
              Захиалагч энэ хугацаанаас өдрөө сонгоно (90 хоног хүртэл). Хоосон бол урьдчилсан захиалга авахгүй.
            </span>
          </span>
          <input className="fi" type="date" aria-label="Цагаан сарын эхний өдөр" value={tsFrom} disabled={!owner} onChange={(e) => setTsFrom(e.target.value)} />
          –
          <input className="fi" type="date" aria-label="Цагаан сарын сүүлийн өдөр" value={tsTo} min={tsFrom || undefined} disabled={!owner} onChange={(e) => setTsTo(e.target.value)} />
          <button type="submit" className="mini2" disabled={!owner || busy || !tsChanged}>
            Хадгалах
          </button>
          {(tsFrom || tsTo) && (
            <button
              type="button"
              className="mini2"
              disabled={!owner || busy}
              onClick={() => {
                setTsFrom("");
                setTsTo("");
              }}
            >
              Цэвэрлэх
            </button>
          )}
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
      {!owner && <p className="note">Ажлын цаг, хүргэлтийн төлбөр, Цагаан сарын өдрүүдийг зөвхөн эзэмшигч өөрчилнө.</p>}
    </>
  );
}
