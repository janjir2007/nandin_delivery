"use client";

import { useState } from "react";
import { PageHeader } from "@/components/page-header";
import { DataView, Empty } from "@/components/states";
import { api, toQuery } from "@/lib/api";
import { awaitingPayment, dayLabel, kg, money, optionText, PAYMENT_LABEL, qty, REJECT_REASONS } from "@/lib/format";
import { errorText, invalidate, POLL_MS, useBusy, useFetch } from "@/lib/hooks";
import { toast } from "@/lib/toast";
import type { Order, Page } from "@/lib/types";
import { setStatus } from "../orders/board";

// Хүргэх өдрөөр ялгасан, бэлтгэж эхлээгүй (status = new) ЦС-ын урьдчилсан захиалга
export function TsagaanSar() {
  const load = useFetch<Page<Order>>(`/orders${toQuery({ type: "ts", status: "new", limit: 100 })}`, { pollMs: POLL_MS });
  return (
    <>
      <PageHeader title="Цагаан сарын захиалга" subtitle="Хүргэх өдрөөр нь ялгасан. Өдөр нь болоход «Бэлтгэж эхлэх» дарна." />
      <div className="pg">
        <DataView load={load}>
          {(data) => {
            const days = [...new Set(data.items.map((o) => o.deliveryDate ?? ""))].sort();
            if (!data.items.length) return <Empty>Одоогоор захиалга алга.</Empty>;
            return days.map((day) => {
              const list = data.items.filter((o) => (o.deliveryDate ?? "") === day).sort((a, b) => a.number - b.number);
              return <DayGroup key={day} day={day} orders={list} />;
            });
          }}
        </DataView>
      </div>
    </>
  );
}

// "Нийт бэлтгэх": бараагаар нийлүүлсэн тоо (кг эсвэл ширхэг)
function totals(orders: Order[]) {
  const sum = new Map<string, { amount: number; unit: string }>();
  for (const o of orders) {
    for (const i of o.items) {
      const name = [i.productName, ...i.options.filter((x) => x.priceDelta || i.options.length === 1).map((x) => x.name.toLowerCase())].join(", ");
      const prev = sum.get(name) ?? { amount: 0, unit: i.unit === "piece" ? "ш" : "кг" };
      prev.amount += i.quantity;
      sum.set(name, prev);
    }
  }
  return [...sum.entries()].map(([name, { amount, unit }]) => `${name} ${unit === "кг" ? kg(amount) : `${amount} ш`}`).join("; ");
}

function DayGroup({ day, orders }: { day: string; orders: Order[] }) {
  return (
    <section className="box" aria-label={day ? dayLabel(day) : "Өдөргүй"}>
      <div className="row sp" style={{ flexWrap: "wrap" }}>
        <h2 style={{ fontSize: 21 }}>{day ? dayLabel(day) : "Өдөргүй"}</h2>
        <span className="pill">{orders.length} захиалга</span>
      </div>
      <p className="s" style={{ margin: "4px 0 12px" }}>
        <b>Нийт бэлтгэх:</b> {totals(orders)}
      </p>
      <div className="tsl">
        {orders.map((o) => (
          <TsCard key={o.id} order={o} />
        ))}
      </div>
    </section>
  );
}

function TsCard({ order: o }: { order: Order }) {
  const { busy, run } = useBusy();
  const [rejecting, setRejecting] = useState(false);
  const confirmed = Boolean(o.confirmedAt);
  const wrap = (work: () => Promise<void>) =>
    run(async () => {
      try {
        await work();
      } catch (e) {
        toast(errorText(e));
      }
    });
  const confirm = () =>
    wrap(async () => {
      await api(`/orders/${o.id}/confirm`, { method: "POST" });
      invalidate();
      toast(`№${o.number} баталгаажлаа`);
    });

  return (
    <div className="oc" data-order={o.number}>
      <span className="row sp">
        <b>№{o.number}</b>
        <span className={`pill${confirmed ? " ok" : ""}`}>{confirmed ? "Баталгаажсан" : "Шинэ"}</span>
      </span>
      <span className="s">
        <b>{o.customerName}</b> · {o.phone}
        <br />
        {o.addressText}
      </span>
      <span className="s">
        {o.items.map((i) => (
          <span key={i.id} style={{ display: "block" }}>
            {i.productName}
            {optionText(i) && `, ${optionText(i).toLowerCase()}`}, {qty(i)}
          </span>
        ))}
      </span>
      {o.note && <span className="note">{o.note}</span>}
      <span className="row sp">
        <b className="n">{money(o.total)}</b>
        <span className="s">{o.paymentStatus === "paid" ? `${PAYMENT_LABEL[o.paymentMethod]}, төлсөн` : awaitingPayment(o) ? "QPay, төлбөр хүлээж байна" : "Хүргэхэд төлнө"}</span>
      </span>
      {rejecting ? (
        <div className="wrap" role="group" aria-label="Татгалзах шалтгаан">
          {REJECT_REASONS.map((r) => (
            <button type="button" className="mini2" key={r} disabled={busy} onClick={() => wrap(() => setStatus(o, "cancelled", r))}>
              {r}
            </button>
          ))}
          <button type="button" className="ghost" onClick={() => setRejecting(false)}>
            Болих
          </button>
        </div>
      ) : (
        <>
          {!confirmed ? (
            <button type="button" className="go" disabled={busy} onClick={confirm}>
              Хүлээж авах
            </button>
          ) : awaitingPayment(o) ? (
            <span className="wait">Төлбөр хүлээж байна</span>
          ) : (
            <button type="button" className="go" disabled={busy} onClick={() => wrap(() => setStatus(o, "preparing"))}>
              Бэлтгэж эхлэх
            </button>
          )}
          {!confirmed && (
            <button type="button" className="ghost" onClick={() => setRejecting(true)}>
              Татгалзах
            </button>
          )}
        </>
      )}
    </div>
  );
}
