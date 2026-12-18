"use client";

import { createContext, useContext } from "react";
import { readLocal, useLocal, writeLocal } from "./storage";
import type { Admin } from "./types";

export const TOKEN_KEY = "nandin-admin-token";
const EXPIRED = "nandin-admin-expired";

export const getToken = () => readLocal(TOKEN_KEY);
export const setToken = (token: string) => writeLocal(TOKEN_KEY, token);
export const useToken = () => useLocal(TOKEN_KEY);

// expired: API token-г хүлээж аваагүй (401) тул нэвтрэх хуудас шалтгааныг хэлнэ
export function clearToken(expired = false) {
  try {
    if (expired) sessionStorage.setItem(EXPIRED, "1");
  } catch {
    // ignore
  }
  writeLocal(TOKEN_KEY, null);
}

export function takeExpired(): boolean {
  try {
    const value = sessionStorage.getItem(EXPIRED) === "1";
    sessionStorage.removeItem(EXPIRED);
    return value;
  } catch {
    return false;
  }
}

export const AdminContext = createContext<Admin | null>(null);
export function useAdmin(): Admin {
  const admin = useContext(AdminContext);
  if (!admin) throw new Error("AdminContext missing");
  return admin;
}
