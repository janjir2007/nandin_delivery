import { clearToken, getToken } from "./auth";

export const API_URL = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:4300").replace(/\/$/, "");

export class ApiError extends Error {
  constructor(
    public status: number,
    message: string,
  ) {
    super(message);
  }
}

type Method = "GET" | "POST" | "PUT" | "DELETE";
type Options = { method?: Method; body?: unknown };

// Бүх хүсэлт /api/admin руу. Үнэ, төлвийн дүрмийг зөвхөн backend шийднэ.
async function request(path: string, { method = "GET", body }: Options = {}): Promise<Response> {
  const token = getToken();
  const headers: Record<string, string> = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  const isForm = body instanceof FormData;
  if (body !== undefined && !isForm) headers["Content-Type"] = "application/json";

  let res: Response;
  try {
    res = await fetch(`${API_URL}/api/admin${path}`, {
      method,
      headers,
      body: body === undefined ? undefined : isForm ? body : JSON.stringify(body),
    });
  } catch {
    throw new ApiError(0, "Сервертэй холбогдож чадсангүй. Интернэт холболтоо шалгаад дахин оролдоно уу.");
  }

  if (!res.ok) {
    const data = await res.json().catch(() => null);
    // Хугацаа дууссан эсвэл хаагдсан token: гаргана. Зөвхөн энэ хүсэлтийн token хэвээр байвал.
    if (res.status === 401 && path !== "/login" && token && getToken() === token) clearToken(true);
    throw new ApiError(res.status, data?.message || "Алдаа гарлаа. Дахин оролдоно уу.");
  }
  return res;
}

export async function api<T = unknown>(path: string, options?: Options): Promise<T> {
  return (await request(path, options)).json();
}

export function toQuery(params: Record<string, string | number | boolean | undefined | null>) {
  const q = new URLSearchParams();
  for (const [k, v] of Object.entries(params)) if (v !== undefined && v !== null && v !== "") q.set(k, String(v));
  const s = q.toString();
  return s ? `?${s}` : "";
}
