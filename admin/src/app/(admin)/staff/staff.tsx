"use client";

import { KeyRound } from "lucide-react";
import { useState } from "react";
import { CrudPage, type CrudConfig } from "@/components/crud-page";
import { FormError, Modal } from "@/components/modal";
import { Switch } from "@/components/switch";
import { api } from "@/lib/api";
import { useAdmin } from "@/lib/auth";
import { errorText, invalidate, useBusy } from "@/lib/hooks";
import { toast } from "@/lib/toast";
import type { Staff } from "@/lib/types";

const ROLE = { store: "Дэлгүүр", courier: "Хүргэгч" } as const;

function ActiveSwitch({ row }: { row: Staff }) {
  const { busy, run } = useBusy();
  return (
    <Switch
      checked={row.active}
      disabled={busy}
      label={`${row.name} нэвтрэх эрх`}
      onChange={(active) =>
        run(async () => {
          try {
            await api(`/staff/${row.id}`, { method: "PUT", body: { active } });
            invalidate();
            toast(active ? `${row.name} идэвхтэй боллоо` : `${row.name} идэвхгүй боллоо`);
          } catch (e) {
            toast(errorText(e));
          }
        })
      }
    />
  );
}

function PinButton({ row }: { row: Staff }) {
  const [open, setOpen] = useState(false);
  const [pin, setPin] = useState("");
  const [error, setError] = useState<string | null>(null);
  const { busy, run } = useBusy();
  const submit = () =>
    run(async () => {
      setError(null);
      if (!/^\d{4}$/.test(pin)) return setError("PIN яг 4 цифр байна.");
      try {
        await api(`/staff/${row.id}`, { method: "PUT", body: { pin } });
        invalidate();
        toast(`${row.name}-ийн PIN шинэчлэгдлээ`);
        setOpen(false);
        setPin("");
      } catch (e) {
        setError(errorText(e));
      }
    });
  return (
    <>
      <button type="button" className="mini2" onClick={() => setOpen(true)} aria-label={`${row.name} PIN шинэчлэх`}>
        <KeyRound size={14} aria-hidden /> PIN
      </button>
      {open && (
        <Modal
          title="PIN шинэчлэх"
          onClose={() => setOpen(false)}
          busy={busy}
          onSubmit={submit}
          footer={
            <>
              <button type="button" className="btn alt" onClick={() => setOpen(false)} disabled={busy}>
                Болих
              </button>
              <button type="submit" className="btn" disabled={busy}>
                Хадгалах
              </button>
            </>
          }
        >
          <p className="s">
            <b>{row.name}</b> ({row.code}). Шинэ PIN хадгалмагц тухайн ажилтны бүх төхөөрөмжөөс гарна.
          </p>
          <div className="fl">
            <label htmlFor="new-pin">Шинэ PIN (4 цифр)</label>
            <div className="in">
              <input id="new-pin" type="password" inputMode="numeric" maxLength={4} autoComplete="new-password" value={pin} onChange={(e) => setPin(e.target.value.replace(/\D/g, ""))} />
            </div>
          </div>
          <FormError message={error} />
        </Modal>
      )}
    </>
  );
}

const config: CrudConfig<Staff & Record<string, unknown>> = {
  path: "/staff",
  title: "Ажилтан",
  subtitle: "Зөвхөн энд бүртгэсэн хүн дэлгүүр, хүргэлтийн хэсэгт нэвтэрнэ",
  newLabel: "Ажилтан нэмэх",
  formTitle: "Ажилтан",
  fields: [
    { key: "name", label: "Нэр", required: true, maxLength: 100 },
    {
      key: "role",
      label: "Үүрэг",
      type: "select",
      options: [
        { value: "store", label: "Дэлгүүр" },
        { value: "courier", label: "Хүргэгч" },
      ],
    },
    {
      key: "code",
      label: "Код",
      required: true,
      maxLength: 20,
      createOnly: true,
      pattern: /^[A-Za-zА-Яа-я]-?\d{2,}$/,
      patternMessage: "Код D-01, K-03 гэх мэт байна.",
      hint: "Дэлгүүр D-.., хүргэлт K-.. (жишээ нь K-03)",
    },
    { key: "phone", label: "Утас", maxLength: 20, inputMode: "tel" },
    { key: "pin", label: "PIN (4 цифр)", type: "password", required: true, inputMode: "numeric", maxLength: 4, createOnly: true, pattern: /^\d{4}$/, patternMessage: "PIN яг 4 цифр байна." },
  ],
  defaults: { role: "courier" },
  empty: "Ажилтан бүртгэгдээгүй байна.",
  render: (s) => (
    <>
      <span className="av" aria-hidden>
        {s.name.replace(/^.\. ?/, "")[0] ?? "?"}
      </span>
      <span className="g">
        <b>{s.name}</b>
        <br />
        <span className="mute s">
          {ROLE[s.role]}, код {s.code}
          {s.phone && `, ${s.phone}`}
          {!s.active && " · идэвхгүй"}
        </span>
      </span>
    </>
  ),
  actions: (s) => (
    <>
      <PinButton row={s} />
      <ActiveSwitch row={s} />
    </>
  ),
};

export function StaffPage() {
  const admin = useAdmin();
  if (admin.role !== "owner") {
    return (
      <div className="pg">
        <p className="note">Ажилтныг зөвхөн эзэмшигч удирдана.</p>
      </div>
    );
  }
  return <CrudPage config={config} />;
}
