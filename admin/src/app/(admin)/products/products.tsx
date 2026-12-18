"use client";

import { Plus, Search } from "lucide-react";
import { useState } from "react";
import { PageHeader } from "@/components/page-header";
import { ProductPic } from "@/components/product-pic";
import { DataView, Empty } from "@/components/states";
import { Switch } from "@/components/switch";
import { api, toQuery } from "@/lib/api";
import { CATEGORIES, unitPrice } from "@/lib/format";
import { errorText, invalidate, useBusy, useFetch } from "@/lib/hooks";
import { toast } from "@/lib/toast";
import type { CategoryKey, Product } from "@/lib/types";
import { ProductForm } from "./product-form";

type Filter = "all" | CategoryKey | "deleted";

export function ProductsPage() {
  const [filter, setFilter] = useState<Filter>("all");
  const [q, setQ] = useState("");
  const [editing, setEditing] = useState<Product | "new" | null>(null);
  const [undo, setUndo] = useState<Product | null>(null);
  const load = useFetch<Product[]>(
    `/products${toQuery({ category: filter === "all" || filter === "deleted" ? undefined : filter, deleted: filter === "deleted" ? "true" : undefined })}`,
  );
  const { busy, run } = useBusy();

  const restore = (p: Product) =>
    run(async () => {
      try {
        await api(`/products/${p.id}/restore`, { method: "POST" });
        invalidate();
        setUndo(null);
        toast(`${p.name} сэргээгдлээ`);
      } catch (e) {
        toast(errorText(e));
      }
    });

  if (editing) {
    return (
      <ProductForm
        product={editing === "new" ? null : editing}
        defaultCategory={filter === "all" || filter === "deleted" ? "hot" : filter}
        onClose={() => setEditing(null)}
        onDeleted={(p) => {
          setEditing(null);
          setUndo(p);
        }}
      />
    );
  }

  const term = q.trim().toLowerCase();
  return (
    <>
      <PageHeader
        title="Бүтээгдэхүүн"
        actions={
          <button type="button" className="btn sm" onClick={() => setEditing("new")}>
            <Plus size={21} aria-hidden /> Шинэ нэмэх
          </button>
        }
      />
      {undo && (
        <div className="al" role="status" style={{ margin: "14px 0 0" }}>
          <b className="g">{undo.name} устгагдлаа</b>
          <button type="button" disabled={busy} onClick={() => restore(undo)}>
            Буцаах
          </button>
        </div>
      )}
      <label className="find" style={{ margin: "14px 0 10px" }}>
        <Search size={21} aria-hidden />
        <input type="search" placeholder="Нэрээр хайх" aria-label="Бүтээгдэхүүн хайх" value={q} onChange={(e) => setQ(e.target.value)} />
      </label>
      <div className="chips" role="group" aria-label="Ангилал">
        {[{ key: "all", label: "Бүгд" }, ...CATEGORIES, { key: "deleted", label: "Устгасан" }].map((c) => (
          <button type="button" key={c.key} aria-pressed={filter === c.key} onClick={() => setFilter(c.key as Filter)}>
            {c.label}
          </button>
        ))}
      </div>
      <div className="pg" style={{ marginTop: 0, gap: 0 }}>
        <DataView load={load}>
          {(rows) => {
            const list = rows.filter((p) => p.name.toLowerCase().includes(term));
            if (!list.length) return <Empty>{filter === "deleted" ? "Устгасан бараа алга." : "Ийм бүтээгдэхүүн алга."}</Empty>;
            return list.map((p, i) => <ProductRow key={p.id} product={p} index={i} onEdit={() => setEditing(p)} onRestore={() => restore(p)} />);
          }}
        </DataView>
      </div>
    </>
  );
}

function ProductRow({ product: p, index, onEdit, onRestore }: { product: Product; index: number; onEdit: () => void; onRestore: () => void }) {
  const [stock, setStock] = useState(p.inStock);
  const { busy, run } = useBusy();
  const toggle = (v: boolean) =>
    run(async () => {
      setStock(v);
      try {
        await api(`/products/${p.id}`, { method: "PUT", body: { inStock: v } });
        invalidate();
        toast(v ? `${p.name} зарагдаж байна` : `${p.name} дууссан`);
      } catch (e) {
        setStock(!v);
        toast(errorText(e));
      }
    });
  const deleted = Boolean(p.deletedAt);
  return (
    <div className={`li${stock ? "" : " out"}`} style={{ animationDelay: `${Math.min(index, 10) * 40}ms` }} data-product={p.name}>
      <ProductPic image={p.image} category={p.category.key} name={p.name} />
      <div className="g">
        <h3>{p.name}</h3>
        <span className="mute s">
          {CATEGORIES.find((c) => c.key === p.category.key)?.label}
          {p.subtitle && `, ${p.subtitle}`}
        </span>
        <br />
        <span className="pr n">{unitPrice(p)}</span>
      </div>
      {deleted ? (
        <button type="button" className="mini2" onClick={onRestore} aria-label={`${p.name} сэргээх`}>
          Сэргээх
        </button>
      ) : (
        <>
          <button type="button" className="mini2" onClick={onEdit} aria-label={`${p.name} засах`}>
            Засах
          </button>
          <span className="swl">
            <span className="mute s">{stock ? "Зарагдаж байна" : "Дууссан"}</span>
            <Switch checked={stock} label={`${p.name} зарагдаж байгаа`} onChange={toggle} disabled={busy} />
          </span>
        </>
      )}
    </div>
  );
}
