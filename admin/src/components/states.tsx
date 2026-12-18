"use client";

import { AlertTriangle, ChevronLeft, ChevronRight, RefreshCw } from "lucide-react";
import type { Page } from "@/lib/types";

export function Loading({ label = "Ачаалж байна…" }: { label?: string }) {
  return (
    <div className="state" role="status" aria-live="polite">
      <span className="spinner" aria-hidden />
      {label}
    </div>
  );
}

export function Empty({ children = "Жагсаалт хоосон байна." }: { children?: React.ReactNode }) {
  return <p className="empty">{children}</p>;
}

export function ErrorState({ message, onRetry }: { message: string; onRetry: () => void }) {
  return (
    <div className="state error" role="alert">
      <AlertTriangle size={22} aria-hidden />
      <div>{message}</div>
      <button type="button" className="mini2" onClick={onRetry}>
        <RefreshCw size={14} aria-hidden /> Дахин оролдох
      </button>
    </div>
  );
}

type Loaded<T> = { data?: T; error?: string; reload: () => void };

// Ачаалж байна / алдаа (дахин оролдох) / агуулга. Шинэ өгөгдөл ачаалах үед хуучин нь харагдсаар.
export function DataView<T>({ load, children }: { load: Loaded<T>; children: (data: T) => React.ReactNode }) {
  if (load.error && load.data === undefined) return <ErrorState message={load.error} onRetry={load.reload} />;
  if (load.data === undefined) return <Loading />;
  return <>{children(load.data)}</>;
}

export function Pager({ data, onPage }: { data: Page<unknown>; onPage: (page: number) => void }) {
  if (data.total === 0) return null;
  const from = (data.page - 1) * data.limit + 1;
  const to = Math.min(data.total, data.page * data.limit);
  return (
    <nav className="pager" aria-label="Хуудаслалт">
      <span className="mute s">
        {from}–{to} / нийт {data.total}
      </span>
      <div className="row">
        <button type="button" className="mini2" disabled={data.page <= 1} onClick={() => onPage(data.page - 1)}>
          <ChevronLeft size={14} aria-hidden /> Өмнөх
        </button>
        <span className="s n" aria-current="page">
          {data.page} / {Math.max(1, data.pages)}
        </span>
        <button type="button" className="mini2" disabled={data.page >= data.pages} onClick={() => onPage(data.page + 1)}>
          Дараах <ChevronRight size={14} aria-hidden />
        </button>
      </div>
    </nav>
  );
}
