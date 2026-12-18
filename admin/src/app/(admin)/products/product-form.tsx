"use client";

import { ArrowLeft, Camera } from "lucide-react";
import { useState } from "react";
import { FormError } from "@/components/modal";
import { ProductPic } from "@/components/product-pic";
import { Switch } from "@/components/switch";
import { api } from "@/lib/api";
import { CATEGORIES, money } from "@/lib/format";
import { errorText, invalidate, useBusy } from "@/lib/hooks";
import { toast } from "@/lib/toast";
import type { AnimalKey, CategoryKey, Product, Unit } from "@/lib/types";
import { OptionsEditor, toDraft, fromDraft, type GroupDraft } from "./options-editor";

const ANIMALS: { key: AnimalKey | ""; label: string }[] = [
  { key: "cow", label: "Үхэр" },
  { key: "sheep", label: "Хонь" },
  { key: "chicken", label: "Тахиа" },
  { key: "pig", label: "Гахай" },
  { key: "", label: "Бусад" },
];

// Ангиллаас нэгж: халуун хоол ширхэг, шинэ мах кг, хөлдөөсөн 1/2/5 кг уут, Цагаан сар аль нь ч байж болно
const unitFor = (category: CategoryKey, current: Unit): Unit =>
  category === "hot" ? "piece" : category === "raw" ? "kg" : category === "frozen" ? "pack" : current === "kg" ? "piece" : current;

type Form = {
  category: CategoryKey;
  animal: AnimalKey | "";
  name: string;
  subtitle: string;
  cut: string;
  unit: Unit;
  price: string;
  piecesPerKg: string;
  description: string;
  ingredients: string;
  featured: boolean;
};

export function ProductForm({
  product,
  defaultCategory,
  onClose,
  onDeleted,
}: {
  product: Product | null;
  defaultCategory: CategoryKey;
  onClose: () => void;
  onDeleted: (p: Product) => void;
}) {
  const [f, setF] = useState<Form>(() =>
    product
      ? {
          category: product.category.key,
          animal: product.animal?.key ?? "",
          name: product.name,
          subtitle: product.subtitle,
          cut: product.cut,
          unit: product.unit,
          price: String(product.price),
          piecesPerKg: product.piecesPerKg ? String(product.piecesPerKg) : "",
          description: product.description,
          ingredients: product.ingredients,
          featured: product.featured,
        }
      : {
          category: defaultCategory,
          animal: defaultCategory === "raw" ? "cow" : "",
          name: "",
          subtitle: "",
          cut: "",
          unit: unitFor(defaultCategory, "piece"),
          price: "",
          piecesPerKg: "",
          description: "",
          ingredients: "",
          featured: false,
        },
  );
  const [groups, setGroups] = useState<GroupDraft[]>(() => toDraft(product?.optionGroups ?? []));
  const [groupsDirty, setGroupsDirty] = useState(false);
  const [file, setFile] = useState<File | null>(null);
  const [preview, setPreview] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [confirmDelete, setConfirmDelete] = useState(false);
  const { busy, run } = useBusy();
  const set = <K extends keyof Form>(key: K, value: Form[K]) => setF((s) => ({ ...s, [key]: value }));
  const perKg = f.unit !== "piece";

  const save = () =>
    run(async () => {
      setError(null);
      const price = Number(f.price);
      if (!f.name.trim()) return setError("«Нэр» талбарыг бөглөнө үү.");
      if (!/^\d+$/.test(f.price.trim()) || price < 0) return setError("Үнийг ₮-өөр, бүхэл тоогоор оруулна уу.");
      if (f.piecesPerKg && !(Number(f.piecesPerKg) > 0)) return setError("1 кг-д хэдэн ширхэг вэ, тоогоор оруулна уу.");
      const draft = fromDraft(groups);
      if (typeof draft === "string") return setError(draft);
      const body = {
        name: f.name.trim(),
        subtitle: f.subtitle.trim(),
        category: f.category,
        animal: f.category === "raw" ? f.animal || null : null,
        cut: f.category === "raw" ? f.cut.trim() : "",
        unit: f.unit,
        price,
        piecesPerKg: f.unit === "pack" && f.piecesPerKg ? Number(f.piecesPerKg) : null,
        description: f.description.trim(),
        ingredients: f.ingredients.trim(),
        featured: f.featured,
      };
      try {
        const saved = await api<Product>(product ? `/products/${product.id}` : "/products", { method: product ? "PUT" : "POST", body });
        if (groupsDirty || (!product && draft.length)) await api(`/products/${saved.id}/options`, { method: "PUT", body: { groups: draft } });
        if (file) {
          const form = new FormData();
          form.append("image", file);
          await api(`/products/${saved.id}/image`, { method: "POST", body: form });
        }
        invalidate();
        toast(product ? "Хадгаллаа" : `${saved.name} нэмэгдлээ`);
        onClose();
      } catch (e) {
        setError(errorText(e));
      }
    });

  const remove = () =>
    run(async () => {
      if (!product) return;
      try {
        await api(`/products/${product.id}`, { method: "DELETE" });
        invalidate();
        onDeleted(product);
      } catch (e) {
        setError(errorText(e));
      }
    });

  const field = (key: "name" | "subtitle" | "cut" | "price" | "piecesPerKg", label: string, opts: { max?: number; numeric?: boolean; hint?: string } = {}) => (
    <div className="fl">
      <label htmlFor={`e_${key}`}>{label}</label>
      <div className="in">
        <input id={`e_${key}`} value={f[key]} maxLength={opts.max} inputMode={opts.numeric ? "numeric" : undefined} autoComplete="off" onChange={(e) => set(key, e.target.value)} />
      </div>
      {opts.hint && <p className="mute s hint">{opts.hint}</p>}
    </div>
  );

  return (
    <>
      <div className="row">
        <button type="button" className="mini2" onClick={onClose} aria-label="Буцах">
          <ArrowLeft size={20} aria-hidden />
        </button>
        <h1>{product ? "Бүтээгдэхүүн засах" : "Шинэ бүтээгдэхүүн"}</h1>
      </div>
      <div className="pg edg">
        <form
          className="box"
          noValidate
          style={{ display: "grid", gap: 16 }}
          onSubmit={(e) => {
            e.preventDefault();
            save();
          }}
        >
          <div className="fl">
            <b>Ангилал</b>
            <div className="wrap" role="group" aria-label="Ангилал">
              {CATEGORIES.map((c) => (
                <button
                  type="button"
                  className="opt"
                  key={c.key}
                  aria-pressed={f.category === c.key}
                  onClick={() => setF((s) => ({ ...s, category: c.key, unit: unitFor(c.key, s.unit), animal: c.key === "raw" ? s.animal || "cow" : s.animal }))}
                >
                  {c.label}
                </button>
              ))}
            </div>
          </div>
          {f.category === "raw" && (
            <div className="fl">
              <b>Ямар мах вэ?</b>
              <div className="wrap" role="group" aria-label="Амьтан">
                {ANIMALS.map((a) => (
                  <button type="button" className="opt" key={a.key || "other"} aria-pressed={f.animal === a.key} onClick={() => set("animal", a.key)}>
                    {a.label}
                  </button>
                ))}
              </div>
            </div>
          )}
          {f.category === "ts" && (
            <div className="fl">
              <b>Хэрхэн зарах вэ?</b>
              <div className="wrap" role="group" aria-label="Нэгж">
                <button type="button" className="opt" aria-pressed={f.unit === "piece"} onClick={() => set("unit", "piece")}>
                  Ширхэгээр (ууц, өвчүү)
                </button>
                <button type="button" className="opt" aria-pressed={f.unit === "pack"} onClick={() => set("unit", "pack")}>
                  1, 2, 5 кг уутаар (бууз, банш)
                </button>
              </div>
            </div>
          )}
          {field("name", "Нэр", { max: 150 })}
          <div className="grid2">
            {field("price", perKg ? "1 кг-ийн үнэ, ₮" : "Үнэ, ₮", { max: 9, numeric: true })}
            {f.category === "raw" && field("cut", "Хэсэг", { max: 100, hint: "Жишээ нь: Стейк, Хавирга" })}
            {f.unit === "pack" && field("piecesPerKg", "1 кг-д хэдэн ширхэг", { max: 8, hint: "Бууз 28.9 (900 гр = 26), банш 80" })}
          </div>
          {field("subtitle", "Товч тайлбар", { max: 150, hint: "Жагсаалтад нэрийн доор харагдана" })}
          <div className="fl">
            <label htmlFor="e_description">Дэлгэрэнгүй тайлбар</label>
            <textarea id="e_description" maxLength={2000} value={f.description} onChange={(e) => set("description", e.target.value)} />
          </div>
          {f.category !== "raw" && (
            <div className="fl">
              <label htmlFor="e_ingredients">Орц</label>
              <textarea id="e_ingredients" maxLength={1000} value={f.ingredients} onChange={(e) => set("ingredients", e.target.value)} />
            </div>
          )}
          <div className="ln" style={{ border: 0 }}>
            <span className="g">
              <b>Онцлох</b>
              <br />
              <span className="mute s">Апп-ын нүүрэнд харагдана</span>
            </span>
            <Switch checked={f.featured} label="Онцлох" onChange={(v) => set("featured", v)} />
          </div>

          <OptionsEditor
            groups={groups}
            onChange={(g) => {
              setGroups(g);
              setGroupsDirty(true);
            }}
          />

          <div className="fl">
            <b>Зураг</b>
            <label className="mini2" style={{ width: "100%", minHeight: 50, position: "relative", cursor: "pointer" }}>
              <Camera size={22} aria-hidden />
              {file ? file.name : "Өөрийн зураг оруулах"}
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp"
                aria-label="Зураг оруулах"
                style={{ position: "absolute", inset: 0, opacity: 0, cursor: "pointer" }}
                onChange={(e) => {
                  const picked = e.target.files?.[0] ?? null;
                  if (picked && picked.size > 5 * 1024 * 1024) {
                    setError("Зургийн хэмжээ 5MB-аас хэтрэхгүй.");
                    return;
                  }
                  setFile(picked);
                  if (preview) URL.revokeObjectURL(preview);
                  setPreview(picked ? URL.createObjectURL(picked) : null);
                }}
              />
            </label>
            <p className="mute s hint">JPG, PNG, WEBP, 5MB хүртэл</p>
          </div>

          <FormError message={error} />
          <div className="row" style={{ flexWrap: "wrap" }}>
            <button className="btn" type="submit" style={{ flex: "1 1 180px" }} disabled={busy}>
              {busy ? "Хадгалж байна…" : "Хадгалах"}
            </button>
            <button className="btn alt" type="button" onClick={onClose} style={{ flex: "1 1 120px" }} disabled={busy}>
              Болих
            </button>
          </div>
          {product && (
            <button type="button" className={confirmDelete ? "btn dark" : "ghost"} disabled={busy} onClick={() => (confirmDelete ? remove() : setConfirmDelete(true))}>
              {confirmDelete ? "Тийм, устгах" : "Бүтээгдэхүүн устгах"}
            </button>
          )}
        </form>

        <aside className="box epv" aria-label="Урьдчилан харах">
          <b style={{ display: "block", marginBottom: 12 }}>Захиалагчид ингэж харагдана</b>
          {preview ? (
            <div className="pic big">
              {/* eslint-disable-next-line @next/next/no-img-element -- сонгосон файлын урьдчилсан зураг */}
              <img src={preview} alt="" />
            </div>
          ) : (
            <ProductPic image={product?.image ?? ""} category={f.category} name={f.name} big />
          )}
          <h3>{f.name || "Нэр"}</h3>
          {f.subtitle && <p className="mute s">{f.subtitle}</p>}
          <span className="pr" style={{ fontSize: 18 }}>
            {money(Number(f.price) || 0)}
          </span>
          {perKg && <span className="mute s"> / кг</span>}
          {f.description && (
            <p className="s" style={{ marginTop: 8 }}>
              {f.description}
            </p>
          )}
        </aside>
      </div>
    </>
  );
}
