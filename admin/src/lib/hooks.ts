"use client";

import { useCallback, useEffect, useRef, useState, useSyncExternalStore } from "react";
import { api } from "./api";

// Өөрчлөлт амжилттай болох бүрд нэмэгдэнэ: ачаалсан бүх жагсаалт дахин ачаална
let version = 0;
const listeners = new Set<() => void>();
export function invalidate() {
  version++;
  listeners.forEach((fn) => fn());
}
function subscribe(fn: () => void) {
  listeners.add(fn);
  return () => listeners.delete(fn);
}
const useVersion = () => useSyncExternalStore(subscribe, () => version, () => 0);

export const errorText = (e: unknown) => (e instanceof Error ? e.message : "Алдаа гарлаа. Дахин оролдоно уу.");

type State<T> = { key: string | null; data?: T; error?: string };

// key === null: юу ч ачаалахгүй. Шинэ key ачаалж байх үед өмнөх өгөгдөл харагдсаар (stale).
// pollMs: тэр хугацаа тутам дахин ачаална (таб нуугдсан үед түр зогсоно). Realtime 5-р алхамд.
export function useLoad<T>(key: string | null, load: () => Promise<T>, { pollMs }: { pollMs?: number } = {}) {
  const v = useVersion();
  const [state, setState] = useState<State<T>>({ key: null });
  const [tick, setTick] = useState(0);

  useEffect(() => {
    if (key === null) return;
    let stale = false;
    load()
      .then((data) => !stale && setState({ key, data }))
      .catch((e: unknown) => !stale && setState((s) => ({ key, data: s.key === key ? s.data : undefined, error: errorText(e) })));
    return () => {
      stale = true;
    };
    // load нь render бүрт шинэ; key, tick, version л хэзээ ачаалахыг заана
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key, tick, v]);

  useEffect(() => {
    if (!pollMs || key === null) return;
    const id = setInterval(() => {
      if (document.visibilityState === "visible") setTick((t) => t + 1);
    }, pollMs);
    return () => clearInterval(id);
  }, [pollMs, key]);

  const fresh = state.key === key;
  return {
    data: state.data,
    error: fresh ? state.error : undefined,
    loading: key !== null && !fresh,
    stale: !fresh && state.data !== undefined,
    reload: useCallback(() => setTick((t) => t + 1), []),
  };
}

export const useFetch = <T>(path: string | null, opts?: { pollMs?: number }) => useLoad<T>(path, () => api<T>(path!), opts);

// Realtime (Socket.IO) 5-р алхамд; одоохондоо 10 секунд тутам
export const POLL_MS = 10_000;

// Нэг удаад нэг хадгалалт: хадгалж байхад дахин дарахад юу ч болохгүй
export function useBusy() {
  const [busy, setBusy] = useState(false);
  const running = useRef(false);
  const run = useCallback(async <T,>(work: () => Promise<T>): Promise<T | undefined> => {
    if (running.current) return undefined;
    running.current = true;
    setBusy(true);
    try {
      return await work();
    } finally {
      running.current = false;
      setBusy(false);
    }
  }, []);
  return { busy, run };
}
