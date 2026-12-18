"use client";

import { Plus, Trash2 } from "lucide-react";
import type { OptionGroup } from "@/lib/types";

// Пицца, тахианы сонголт: хэмжээ, зах, нэмэлт… Үнийн нэмэгдэл хасах ч байж болно (жижиг −8,000₮).
// Хадгалахад бүлгүүдийг бүхэлд нь солино (PUT /products/:id/options).
export type OptionDraft = { name: string; note: string; priceDelta: string; isDefault: boolean };
export type GroupDraft = { title: string; type: "single" | "multi"; options: OptionDraft[] };

export const toDraft = (groups: OptionGroup[]): GroupDraft[] =>
  groups.map((g) => ({
    title: g.title,
    type: g.type,
    options: g.options.map((o) => ({ name: o.name, note: o.note, priceDelta: String(o.priceDelta), isDefault: o.isDefault })),
  }));

// Алдаа бол мессеж (string), зөв бол API-д илгээх хэлбэр
export function fromDraft(groups: GroupDraft[]) {
  const out = [];
  for (const g of groups) {
    if (!g.title.trim()) return "Сонголтын бүлгийн нэрийг бөглөнө үү.";
    if (!g.options.length) return `«${g.title}»-д дор хаяж нэг сонголт нэмнэ үү.`;
    const options = [];
    for (const o of g.options) {
      if (!o.name.trim()) return `«${g.title}»-ийн сонголтын нэрийг бөглөнө үү.`;
      const delta = o.priceDelta.trim() === "" ? 0 : Number(o.priceDelta);
      if (!Number.isInteger(delta)) return `«${o.name}»-ийн үнийн нэмэгдэл бүхэл тоо байна.`;
      options.push({ name: o.name.trim(), note: o.note.trim(), priceDelta: delta, isDefault: g.type === "single" && o.isDefault });
    }
    out.push({ title: g.title.trim(), type: g.type, options });
  }
  return out;
}

export function OptionsEditor({ groups, onChange }: { groups: GroupDraft[]; onChange: (g: GroupDraft[]) => void }) {
  const update = (gi: number, patch: Partial<GroupDraft>) => onChange(groups.map((g, i) => (i === gi ? { ...g, ...patch } : g)));
  const updateOpt = (gi: number, oi: number, patch: Partial<OptionDraft>) =>
    update(gi, {
      options: groups[gi].options.map((o, i) => {
        if (i === oi) return { ...o, ...patch };
        // single: нэг л анхдагч
        return patch.isDefault ? { ...o, isDefault: false } : o;
      }),
    });

  return (
    <div className="fl" style={{ display: "grid", gap: 10 }}>
      <b style={{ marginBottom: 0 }}>Сонголтууд</b>
      <p className="mute s">Жишээ нь пиццаны хэмжээ, зах, нэмэлт. Үнийн нэмэгдлийг ₮-өөр (хасах байж болно).</p>
      {groups.map((g, gi) => (
        <fieldset className="og" key={gi} style={{ margin: 0 }}>
          <legend className="sr-only">{g.title || `Бүлэг ${gi + 1}`}</legend>
          <div className="row" style={{ flexWrap: "wrap" }}>
            <input className="g" aria-label="Бүлгийн нэр" placeholder="Бүлгийн нэр, жишээ нь Хэмжээ" value={g.title} maxLength={100} onChange={(e) => update(gi, { title: e.target.value })} />
            <div className="wrap" role="group" aria-label="Сонгох төрөл">
              <button type="button" className="opt" aria-pressed={g.type === "single"} onClick={() => update(gi, { type: "single" })}>
                Нэгийг сонгоно
              </button>
              <button type="button" className="opt" aria-pressed={g.type === "multi"} onClick={() => update(gi, { type: "multi" })}>
                Олныг сонгоно
              </button>
            </div>
            <button type="button" className="mini2" aria-label={`${g.title || "Бүлэг"} устгах`} onClick={() => onChange(groups.filter((_, i) => i !== gi))}>
              <Trash2 size={16} aria-hidden />
            </button>
          </div>
          {g.options.map((o, oi) => (
            <div className="orow" key={oi}>
              <input type="text" aria-label="Сонголтын нэр" placeholder="Нэр" value={o.name} maxLength={100} onChange={(e) => updateOpt(gi, oi, { name: e.target.value })} />
              <input type="text" aria-label="Тайлбар" placeholder="Тайлбар (25 см)" value={o.note} maxLength={100} onChange={(e) => updateOpt(gi, oi, { note: e.target.value })} />
              <input type="number" aria-label="Үнийн нэмэгдэл, ₮" placeholder="+₮" step={500} value={o.priceDelta} onChange={(e) => updateOpt(gi, oi, { priceDelta: e.target.value })} />
              {g.type === "single" ? (
                <label className="s row" style={{ gap: 6 }}>
                  <input type="radio" name={`def-${gi}`} checked={o.isDefault} onChange={() => updateOpt(gi, oi, { isDefault: true })} />
                  Анхдагч
                </label>
              ) : (
                <span />
              )}
              <button type="button" className="mini2" aria-label={`${o.name || "Сонголт"} хасах`} onClick={() => update(gi, { options: g.options.filter((_, i) => i !== oi) })}>
                <Trash2 size={16} aria-hidden />
              </button>
            </div>
          ))}
          <button
            type="button"
            className="mini2"
            onClick={() => update(gi, { options: [...g.options, { name: "", note: "", priceDelta: "0", isDefault: g.type === "single" && !g.options.length }] })}
          >
            <Plus size={16} aria-hidden /> Сонголт нэмэх
          </button>
        </fieldset>
      ))}
      <button type="button" className="mini2" onClick={() => onChange([...groups, { title: "", type: "single", options: [{ name: "", note: "", priceDelta: "0", isDefault: true }] }])}>
        <Plus size={16} aria-hidden /> Бүлэг нэмэх
      </button>
    </div>
  );
}
