"use client";

import { useState } from "react";
import { PageHeader } from "@/components/page-header";
import { DataView, Empty, Pager } from "@/components/states";
import { toQuery } from "@/lib/api";
import { addDays, dateTime, kg, money, PAYMENT_LABEL, STATUS_LABEL, ubDate, WEEKDAYS } from "@/lib/format";
import { useFetch } from "@/lib/hooks";
import type { Order, Page, Summary } from "@/lib/types";

// Тайлан: сонгосон хугацааны борлуулалт, өдрөөр, шилдэг бараа, дууссан захиалгууд
export function HistoryPage() {
  const today = ubDate();
  const [range, setRange] = useState({ from: addDays(today, -6), to: today });
  const [status, setStatus] = useState<"" | "delivered" | "cancelled">("");
  const [page, setPage] = useState(1);
  const sum = useFetch<Summary>(`/reports/summary${toQuery(range)}`);
  const hist = useFetch<Page<Order>>(`/reports/history${toQuery({ ...range, status, page, limit: 20 })}`);

  const dateInput = (key: "from" | "to", label: string) => (
    <label className="s row" style={{ gap: 6 }}>
      {label}
      <input
        className="fi"
        type="date"
        value={range[key]}
        max={today}
        onChange={(e) => {
          if (!e.target.value) return;
          setRange({ ...range, [key]: e.target.value });
          setPage(1);
        }}
      />
    </label>
  );

  return (
    <>
      <PageHeader
        title="Тайлан"
        subtitle="Хүргэгдсэн захиалгын борлуулалт, Улаанбаатарын цагаар"
        actions={
          <div className="row" style={{ flexWrap: "wrap" }}>
            {dateInput("from", "Эхлэх")}
            {dateInput("to", "Дуусах")}
          </div>
        }
      />
      <div className="pg">
        <DataView load={sum}>
          {(s) => <SummaryView s={s} />}
        </DataView>
        <section className="box">
          <div className="row sp" style={{ flexWrap: "wrap" }}>
            <h2 style={{ fontSize: 18 }}>Дууссан захиалга</h2>
            <div className="chips" role="group" aria-label="Төлөв">
              {([["", "Бүгд"], ["delivered", "Хүргэсэн"], ["cancelled", "Цуцалсан"]] as const).map(([k, l]) => (
                <button
                  type="button"
                  key={k}
                  aria-pressed={status === k}
                  onClick={() => {
                    setStatus(k);
                    setPage(1);
                  }}
                >
                  {l}
                </button>
              ))}
            </div>
          </div>
          <DataView load={hist}>
            {(data) =>
              data.items.length ? (
                <>
                  <div className="table-wrap" aria-busy={hist.stale}>
                    <table className="table">
                      <thead>
                        <tr>
                          <th scope="col">№</th>
                          <th scope="col">Огноо</th>
                          <th scope="col">Захиалагч</th>
                          <th scope="col">Бараа</th>
                          <th scope="col">Төлбөр</th>
                          <th scope="col">Дүн</th>
                          <th scope="col">Төлөв</th>
                        </tr>
                      </thead>
                      <tbody>
                        {data.items.map((o) => (
                          <tr key={o.id}>
                            <td className="n">
                              <b>{o.number}</b>
                            </td>
                            <td className="n">{dateTime(o.createdAt)}</td>
                            <td>
                              {o.customerName}
                              <br />
                              <span className="mute s">{o.phone}</span>
                            </td>
                            <td className="s">{o.items.map((i) => `${i.productName} ${i.unit === "piece" ? `${i.quantity} ш` : kg(i.weighedKg ?? i.quantity)}`).join(", ")}</td>
                            <td className="s">{PAYMENT_LABEL[o.paymentMethod]}</td>
                            <td className="n">{money(o.total)}</td>
                            <td>
                              <span className={`pill${o.status === "delivered" ? " ok" : " mute"}`}>{STATUS_LABEL[o.status]}</span>
                              {(o.rejectReason || o.cancelReason) && <div className="mute s">{o.rejectReason || o.cancelReason}</div>}
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                  <Pager data={data} onPage={setPage} />
                </>
              ) : (
                <Empty>Энэ хугацаанд дууссан захиалга алга.</Empty>
              )
            }
          </DataView>
        </section>
      </div>
    </>
  );
}

// demo-ийн stats(): 4 тоон карт, өдрийн багана, их зарагдсан
function SummaryView({ s }: { s: Summary }) {
  const days: { date: string; revenue: number; count: number }[] = [];
  for (let d = s.from; d <= s.to && days.length < 31; d = addDays(d, 1)) {
    days.push(s.byDay.find((x) => x.date === d) ?? { date: d, revenue: 0, count: 0 });
  }
  const max = Math.max(1, ...days.map((d) => d.revenue));
  const topMax = Math.max(1, ...s.topProducts.map((p) => p.revenue));
  const today = ubDate();
  return (
    <>
      <div className="big3">
        <div>
          <span className="mute s">Хүргэсэн борлуулалт</span>
          <b className="n">{money(s.revenue)}</b>
        </div>
        <div>
          <span className="mute s">Хүргэсэн захиалга</span>
          <b className="n">{s.delivered}</b>
        </div>
        <div>
          <span className="mute s">Дундаж захиалга</span>
          <b className="n">{money(s.average)}</b>
        </div>
        <div>
          <span className="mute s">Цуцалсан</span>
          <b className="n">{s.cancelled}</b>
        </div>
      </div>
      <div className="cols">
        <section className="box">
          <h2 style={{ fontSize: 18 }}>Өдрийн борлуулалт, мянган ₮</h2>
          <div className="bars" role="list" aria-label="Өдрийн борлуулалт">
            {days.map((d) => (
              <div key={d.date} className={d.date === today ? "td" : ""} role="listitem" aria-label={`${d.date}: ${money(d.revenue)}, ${d.count} захиалга`}>
                <span className="n">{Math.round(d.revenue / 1000)}</span>
                <i style={{ height: Math.max(3, (d.revenue / max) * 165) }} />
                <span>{days.length > 10 ? d.date.slice(8) : WEEKDAYS[new Date(`${d.date}T00:00:00Z`).getUTCDay()].slice(0, 2)}</span>
              </div>
            ))}
          </div>
        </section>
        <section className="box">
          <h2 style={{ fontSize: 18 }}>Их зарагдсан</h2>
          {s.topProducts.length ? (
            s.topProducts.map((p) => (
              <div className="hb" key={`${p.productId}-${p.name}`}>
                <div className="row sp">
                  <span>{p.name}</span>
                  <b className="n">{money(p.revenue)}</b>
                </div>
                <i style={{ width: `${(p.revenue / topMax) * 100}%` }} />
                <span className="mute s">
                  {p.unit === "piece" ? `${p.quantity} ш` : kg(p.quantity)}, {p.orders} захиалга
                </span>
              </div>
            ))
          ) : (
            <Empty>Хүргэгдсэн захиалга алга.</Empty>
          )}
        </section>
      </div>
    </>
  );
}
