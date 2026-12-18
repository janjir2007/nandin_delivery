"use client";

import { Bell, Scale } from "lucide-react";
import { useEffect, useState } from "react";
import { PageHeader } from "@/components/page-header";
import { DataView } from "@/components/states";
import { api, toQuery } from "@/lib/api";
import {
  awaitingPayment, CANCEL_REASONS, dayLabel, kg, money, optionText, PAYMENT_LABEL, qty, REJECT_REASONS, STATUS_LABEL, time, ubDate,
} from "@/lib/format";
import { errorText, invalidate, POLL_MS, useBusy, useFetch } from "@/lib/hooks";
import { beep } from "@/lib/sound";
import { toast } from "@/lib/toast";
import type { Order, OrderItem, OrderStatus, Page, Settings, Summary } from "@/lib/types";

const COLUMNS: OrderStatus[] = ["new", "preparing", "ready", "on_the_way"];

// Самбарт: энгийн захиалга бүгд, ЦС-ын захиалга бэлтгэж эхэлснээс хойш (шинэ нь Цагаан сар хуудсанд)
const onBoard = (o: Order) => o.type === "normal" || o.status !== "new";
const needsWeighing = (o: Order) => o.items.some((i) => i.unit === "kg" && i.weighedKg == null);

export async function setStatus(o: Order, status: OrderStatus, reason?: string) {
  await api(`/orders/${o.id}/status`, { method: "POST", body: { status, reason } });
  invalidate();
  toast(status === "cancelled" ? `№${o.number} цуцлагдлаа` : `№${o.number}: ${STATUS_LABEL[status]}`);
}

type Track = { data?: Page<Order>; seen: Set<number> | null; fresh: Set<number>; alert: Order | null };

export function OrdersBoard() {
  const load = useFetch<Page<Order>>(`/orders${toQuery({ active: "true", limit: 100 })}`, { pollMs: POLL_MS });
  const today = ubDate();
  const kpi = useFetch<Summary>(`/reports/summary${toQuery({ from: today, to: today })}`, { pollMs: POLL_MS }).data;
  const settings = useFetch<Settings>("/settings").data;
  const [selId, setSelId] = useState<number | null>(null);

  // Шинэ захиалга ирэхийг илрүүлнэ: эхний ачаалалтын дараа гарч ирсэн "Шинэ" захиалга
  const [track, setTrack] = useState<Track>({ seen: null, fresh: new Set(), alert: null });
  if (load.data && load.data !== track.data) {
    const ids = load.data.items.filter((o) => o.status === "new" && onBoard(o)).map((o) => o.id);
    if (!track.seen) {
      setTrack({ data: load.data, seen: new Set(ids), fresh: new Set(), alert: null });
    } else {
      const added = load.data.items.filter((o) => ids.includes(o.id) && !track.seen!.has(o.id));
      setTrack({
        data: load.data,
        seen: new Set([...track.seen, ...ids]),
        fresh: new Set([...track.fresh, ...added.map((o) => o.id)]),
        alert: added.length ? added[added.length - 1] : track.alert,
      });
    }
  }
  const alertId = track.alert?.id;
  const soundOn = settings?.soundOn ?? true;
  useEffect(() => {
    if (alertId && soundOn) beep();
  }, [alertId, soundOn]);

  const alertOpen = track.alert && load.data?.items.some((o) => o.id === track.alert!.id && o.status === "new");

  return (
    <>
      {alertOpen && (
        <div className="al" role="status">
          <Bell size={22} aria-hidden />
          <b className="g">
            Шинэ захиалга №{track.alert!.number}, {money(track.alert!.total)}
          </b>
          <button
            type="button"
            onClick={() => {
              setSelId(track.alert!.id);
              setTrack((t) => ({ ...t, alert: null }));
            }}
          >
            Харах
          </button>
        </div>
      )}
      <PageHeader
        title="Захиалга"
        actions={
          kpi && (
            <div className="kp s">
              <span>
                <b className="n">{kpi.orders}</b>өнөөдөр
              </span>
              <span>
                <b className="n">{money(kpi.revenue)}</b>хүргэсэн борлуулалт
              </span>
              <span>
                <b className="n">{kpi.delivered}</b>хүргэсэн
              </span>
            </div>
          )
        }
      />
      <DataView load={load}>
        {(data) => {
          const board = data.items.filter(onBoard).sort((a, b) => a.id - b.id);
          const sel = board.find((o) => o.id === selId) ?? null;
          return (
            <div className="wk">
              <div className="bd" aria-busy={load.stale}>
                {COLUMNS.map((status) => {
                  const list = board.filter((o) => o.status === status);
                  return (
                    <section className="col" key={status} aria-label={STATUS_LABEL[status]}>
                      <h3>
                        {STATUS_LABEL[status]}
                        <span className="n">{list.length}</span>
                      </h3>
                      {list.map((o, i) => (
                        <OrderCard key={o.id} order={o} index={i} selected={o.id === selId} fresh={track.fresh.has(o.id)} onSelect={() => setSelId(o.id)} />
                      ))}
                    </section>
                  );
                })}
              </div>
              {sel ? <Detail key={sel.id} order={sel} /> : <aside className="det mute s">Захиалга сонгоход дэлгэрэнгүй энд харагдана.</aside>}
            </div>
          );
        }}
      </DataView>
    </>
  );
}

const whenText = (o: Order) => (o.type === "ts" && o.deliveryDate ? `Урьдчилсан, ${dayLabel(o.deliveryDate)}` : o.asap ? "Аль болох хурдан" : o.timeSlot);
const itemsText = (o: Order) => o.items.map((i) => `${i.productName} ${i.unit === "piece" ? `${i.quantity} ш` : kg(i.weighedKg ?? i.quantity)}`).join(", ");

function Collect({ order }: { order: Order }) {
  if (order.toCollect > 0) {
    return (
      <span className="s collect">
        Хүргэхэд авах: <span className="n">{money(order.toCollect)}</span>
      </span>
    );
  }
  return order.paymentStatus === "paid" ? <span className="s paid">Төлсөн</span> : null;
}

function OrderCard({ order: o, index, selected, fresh, onSelect }: { order: Order; index: number; selected: boolean; fresh: boolean; onSelect: () => void }) {
  const { busy, run } = useBusy();
  const go = (status: OrderStatus) =>
    run(async () => {
      try {
        await setStatus(o, status);
      } catch (e) {
        toast(errorText(e));
      }
    });

  let action: React.ReactNode = null;
  if (o.status === "new") {
    action = awaitingPayment(o) ? (
      <span className="wait">Төлбөр хүлээж байна</span>
    ) : (
      <button type="button" className="go" disabled={busy} onClick={() => go("preparing")}>
        Хүлээж авах
      </button>
    );
  } else if (o.status === "preparing") {
    action = needsWeighing(o) ? (
      <button type="button" className="go" onClick={onSelect}>
        <Scale size={16} aria-hidden style={{ display: "inline", verticalAlign: "-3px", marginRight: 6 }} />
        Жинлэх
      </button>
    ) : (
      <button type="button" className="go" disabled={busy} onClick={() => go("ready")}>
        Бэлэн боллоо
      </button>
    );
  }

  return (
    <div className={`oc${selected ? " on" : ""}${fresh && o.status === "new" ? " fresh" : ""}`} style={{ animationDelay: `${index * 40}ms` }} data-order={o.number}>
      <button type="button" onClick={onSelect} aria-pressed={selected} aria-label={`Захиалга №${o.number}`}>
        <span className="row sp">
          <b>№{o.number}</b>
          <span className="s n">{money(o.total)}</span>
        </span>
        <span className="s">{itemsText(o)}</span>
        <span className="mute s">{whenText(o)}</span>
        <Collect order={o} />
      </button>
      {action}
    </div>
  );
}

function Detail({ order: o }: { order: Order }) {
  const { busy, run } = useBusy();
  const [reasons, setReasons] = useState(false);
  const act = (status: OrderStatus, reason?: string) =>
    run(async () => {
      try {
        await setStatus(o, status, reason);
        setReasons(false);
      } catch (e) {
        toast(errorText(e));
      }
    });
  const canCancel = o.next.includes("cancelled");
  const reasonList = o.status === "new" ? REJECT_REASONS : CANCEL_REASONS;

  return (
    <aside className="det" aria-label={`Захиалга №${o.number}`}>
      <div className="row sp">
        <h2 style={{ fontSize: 22 }}>№{o.number}</h2>
        <span className="pill">{STATUS_LABEL[o.status]}</span>
      </div>
      <div className="s">
        <b>{o.customerName}</b> · <a href={`tel:${o.phone}`}>{o.phone}</a>
        <br />
        {o.addressText}
        {o.addressNote && (
          <>
            <br />
            <span className="mute">{o.addressNote}</span>
          </>
        )}
        <br />
        <span className="mute">
          {whenText(o)} · {time(o.createdAt)}-д захиалсан
        </span>
        <br />
        <b style={{ color: o.paymentStatus === "paid" ? "var(--ok)" : "var(--ink)" }}>
          {PAYMENT_LABEL[o.paymentMethod]}, {o.paymentStatus === "paid" ? "төлсөн" : awaitingPayment(o) ? "төлбөр хүлээж байна" : "хүргэхэд төлнө"}
        </b>
      </div>
      {o.note && <p className="note">{o.note}</p>}
      {o.courier && <p className="s">Хүргэлт: {o.courier.name} ({o.courier.code})</p>}

      {o.items.map((i) => (
        <ItemRow key={i.id} order={o} item={i} />
      ))}

      <div className="sum s">
        <div>
          <span>Бүтээгдэхүүн</span>
          <span className="n">{money(o.subtotal)}</span>
        </div>
        {o.discount > 0 && (
          <div>
            <span>Хөнгөлөлт</span>
            <span className="n">−{money(o.discount)}</span>
          </div>
        )}
        {o.pointsUsed > 0 && (
          <div>
            <span>Оноо</span>
            <span className="n">−{money(o.pointsUsed)}</span>
          </div>
        )}
        <div>
          <span>Хүргэлт</span>
          <span className="n">{money(o.deliveryFee)}</span>
        </div>
        <div className="t">
          <span>Нийт</span>
          <span className="n">{money(o.total)}</span>
        </div>
        {o.paymentStatus === "paid" && (
          <div>
            <span>Төлсөн</span>
            <span className="n">{money(o.paidAmount)}</span>
          </div>
        )}
        {o.refundAmount > 0 && (
          <div>
            <span>Буцаах</span>
            <span className="n">{money(o.refundAmount)}</span>
          </div>
        )}
        <div className="collect">
          <span>Хүргэхэд авах</span>
          <span className="n">{money(o.toCollect)}</span>
        </div>
      </div>
      {o.dueAmount > 0 && <p className="note">Жинлэсний дараа дүн өссөн: хүргэлтийн ажилтан {money(o.dueAmount)} нэмж авна.</p>}

      {o.status === "new" &&
        (awaitingPayment(o) ? (
          <span className="wait">Төлбөр хүлээж байна</span>
        ) : (
          <button type="button" className="btn" disabled={busy} onClick={() => act("preparing")}>
            Хүлээж авах
          </button>
        ))}
      {o.status === "preparing" && (
        <button type="button" className="btn" disabled={busy} onClick={() => act("ready")}>
          Бэлэн боллоо
        </button>
      )}
      {o.status === "ready" && <p className="note">Хүргэлтэд гарахыг хүлээж байна.</p>}
      {o.status === "on_the_way" && <p className="note">Хүргэлтэд гарсан.</p>}

      {canCancel &&
        (reasons ? (
          <div className="wrap" role="group" aria-label={o.status === "new" ? "Татгалзах шалтгаан" : "Цуцлах шалтгаан"}>
            <b className="s" style={{ width: "100%" }}>
              {o.status === "new" ? "Яагаад татгалзах вэ?" : "Яагаад цуцлах вэ?"}
            </b>
            {reasonList.map((r) => (
              <button type="button" className="mini2" key={r} disabled={busy} onClick={() => act("cancelled", r)}>
                {r}
              </button>
            ))}
            <button type="button" className="ghost" onClick={() => setReasons(false)}>
              Болих
            </button>
          </div>
        ) : (
          <button type="button" className="ghost" onClick={() => setReasons(true)}>
            {o.status === "new" ? "Татгалзах" : "Цуцлах"}
          </button>
        ))}
    </aside>
  );
}

// Кг-ийн барааг бэлтгэж байх үед жинлэнэ. Шинэ үнийг backend тооцоод буцаана.
function ItemRow({ order, item }: { order: Order; item: OrderItem }) {
  const canWeigh = item.unit === "kg" && (order.status === "new" || order.status === "preparing");
  const [value, setValue] = useState(String(item.weighedKg ?? item.quantity));
  const { busy, run } = useBusy();
  const id = `w-${item.id}`;
  const weigh = () =>
    run(async () => {
      const n = Number(value.replace(",", "."));
      if (!Number.isFinite(n) || n <= 0) return toast("Жинг кг-аар оруулна уу.");
      try {
        await api(`/orders/${order.id}/items/${item.id}/weigh`, { method: "POST", body: { kg: Math.round(n * 10) / 10 } });
        invalidate();
        toast(`${item.productName}: ${kg(n)} жинлэгдлээ`);
      } catch (e) {
        toast(errorText(e));
      }
    });

  return (
    <div className="it s">
      <div className="row sp">
        <b style={{ fontWeight: 600 }}>{item.productName}</b>
        <span className="n">{money(item.total)}</span>
      </div>
      {optionText(item) && <span className="mute">{optionText(item)}</span>}
      {canWeigh ? (
        <form
          className="wt"
          onSubmit={(e) => {
            e.preventDefault();
            weigh();
          }}
        >
          <label className="g mute" htmlFor={id}>
            {kg(item.quantity)} захиалсан{item.weighedKg != null && `, ${kg(item.weighedKg)} жинлэсэн`}
          </label>
          <input id={id} type="number" inputMode="decimal" step="0.1" min="0.1" max="10" value={value} onChange={(e) => setValue(e.target.value)} aria-label={`${item.productName}, жинлэсэн кг`} />
          кг
          <button type="submit" className="mini2" disabled={busy}>
            Жинлэх
          </button>
        </form>
      ) : (
        <span className="mute">{qty(item)}</span>
      )}
    </div>
  );
}
