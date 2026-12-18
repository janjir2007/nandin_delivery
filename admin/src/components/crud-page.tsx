"use client";

import { Pencil, Plus } from "lucide-react";
import { useState } from "react";
import { api } from "@/lib/api";
import { errorText, invalidate, useBusy, useFetch } from "@/lib/hooks";
import { toast } from "@/lib/toast";
import { FormError, Modal } from "./modal";
import { PageHeader } from "./page-header";
import { DataView, Empty } from "./states";

type Row = { id: number } & Record<string, unknown>;

export type CrudField = {
  key: string;
  label: string;
  type?: "text" | "number" | "password" | "select";
  options?: { value: string; label: string }[];
  required?: boolean;
  maxLength?: number;
  pattern?: RegExp;
  patternMessage?: string;
  hint?: string;
  inputMode?: "numeric" | "tel" | "text";
  // Зөвхөн шинээр үүсгэхэд (жишээ нь код, PIN)
  createOnly?: boolean;
};

export type CrudConfig<T extends Row> = {
  path: string;
  title: string;
  subtitle: string;
  newLabel: string;
  formTitle: string;
  fields: CrudField[];
  defaults: Record<string, string>;
  // Мөр бүрийн харагдах байдал (demo-ийн .ln) болон нэмэлт үйлдлүүд
  render: (row: T) => React.ReactNode;
  actions?: (row: T) => React.ReactNode;
  empty?: string;
};

// Жагсаалт, шинээр нэмэх, засах (жишээ нь Ажилтан). Backend массив буцаадаг endpoint-д.
export function CrudPage<T extends Row>({ config }: { config: CrudConfig<T> }) {
  const load = useFetch<T[]>(config.path);
  const [editing, setEditing] = useState<T | "new" | null>(null);

  return (
    <>
      <PageHeader
        title={config.title}
        subtitle={config.subtitle}
        actions={
          <button type="button" className="btn sm" onClick={() => setEditing("new")}>
            <Plus size={20} aria-hidden /> {config.newLabel}
          </button>
        }
      />
      <div className="pg">
        <DataView load={load}>
          {(rows) =>
            rows.length ? (
              <div className="box" style={{ paddingBlock: 2 }}>
                {rows.map((row) => (
                  <div className="ln" key={row.id} style={{ flexWrap: "wrap", paddingBlock: 8 }}>
                    {config.render(row)}
                    <button type="button" className="mini2" onClick={() => setEditing(row)} aria-label={`${String(row.name ?? "")} засах`}>
                      <Pencil size={14} aria-hidden /> Засах
                    </button>
                    {config.actions?.(row)}
                  </div>
                ))}
              </div>
            ) : (
              <Empty>{config.empty}</Empty>
            )
          }
        </DataView>
      </div>
      {editing && <CrudForm config={config} row={editing === "new" ? null : editing} onClose={() => setEditing(null)} />}
    </>
  );
}

function CrudForm<T extends Row>({ config, row, onClose }: { config: CrudConfig<T>; row: T | null; onClose: () => void }) {
  const fields = config.fields.filter((f) => !row || !f.createOnly);
  const [form, setForm] = useState<Record<string, string>>(() =>
    Object.fromEntries(fields.map((f) => [f.key, row ? String(row[f.key] ?? "") : (config.defaults[f.key] ?? "")])),
  );
  const [error, setError] = useState<string | null>(null);
  const { busy, run } = useBusy();

  const submit = () =>
    run(async () => {
      setError(null);
      const body: Record<string, unknown> = {};
      for (const f of fields) {
        const text = (form[f.key] ?? "").trim();
        if (f.required && !text) return setError(`«${f.label}» талбарыг бөглөнө үү.`);
        if (text && f.pattern && !f.pattern.test(text)) return setError(f.patternMessage ?? `«${f.label}» буруу байна.`);
        body[f.key] = text;
      }
      try {
        await api(row ? `${config.path}/${row.id}` : config.path, { method: row ? "PUT" : "POST", body });
        invalidate();
        toast("Хадгаллаа.");
        onClose();
      } catch (e) {
        setError(errorText(e));
      }
    });

  return (
    <Modal
      title={`${config.formTitle} ${row ? "засах" : "нэмэх"}`}
      onClose={onClose}
      busy={busy}
      onSubmit={submit}
      footer={
        <>
          <button type="button" className="btn alt" onClick={onClose} disabled={busy}>
            Болих
          </button>
          <button type="submit" className="btn" disabled={busy}>
            {busy ? "Хадгалж байна…" : "Хадгалах"}
          </button>
        </>
      }
    >
      {fields.map((f, i) => {
        const id = `c-${f.key}`;
        return (
          <div className="fl" key={f.key}>
            <label htmlFor={id}>{f.label}</label>
            <div className="in">
              {f.type === "select" ? (
                <select id={id} value={form[f.key]} onChange={(e) => setForm({ ...form, [f.key]: e.target.value })} data-autofocus={i === 0 ? true : undefined}>
                  {f.options?.map((o) => (
                    <option key={o.value} value={o.value}>
                      {o.label}
                    </option>
                  ))}
                </select>
              ) : (
                <input
                  id={id}
                  type={f.type === "password" ? "password" : "text"}
                  inputMode={f.inputMode}
                  autoComplete="off"
                  maxLength={f.maxLength}
                  value={form[f.key]}
                  onChange={(e) => setForm({ ...form, [f.key]: e.target.value })}
                  data-autofocus={i === 0 ? true : undefined}
                />
              )}
            </div>
            {f.hint && <p className="mute s hint">{f.hint}</p>}
          </div>
        );
      })}
      <FormError message={error} />
    </Modal>
  );
}
