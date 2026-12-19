import { ApiResponse } from './types';

export const API_BASE = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5080';

export function getToken(): string | null {
  if (typeof window === 'undefined') return null;
  return localStorage.getItem('koreaauto_admin_token');
}

export function setAuth(token: string, userJson: string) {
  localStorage.setItem('koreaauto_admin_token', token);
  localStorage.setItem('koreaauto_admin_user', userJson);
}

export function clearAuth() {
  localStorage.removeItem('koreaauto_admin_token');
  localStorage.removeItem('koreaauto_admin_user');
}

export async function apiFetch<T>(path: string, init: RequestInit = {}): Promise<ApiResponse<T>> {
  const token = getToken();
  const headers: Record<string, string> = {
    ...(init.headers as Record<string, string> | undefined)
  };
  if (!(init.body instanceof FormData) && !headers['Content-Type']) {
    headers['Content-Type'] = 'application/json';
  }
  if (token) headers['Authorization'] = `Bearer ${token}`;

  const res = await fetch(`${API_BASE}${path}`, { ...init, headers, cache: 'no-store' });
  const json = await res.json().catch(() => ({ success: false, message: `HTTP ${res.status}` }));
  if (res.status === 401 && typeof window !== 'undefined' && !path.includes('/auth/login')) {
    clearAuth();
    window.location.href = '/login';
  }
  return json as ApiResponse<T>;
}

export function formatNumber(n?: number | null): string {
  if (n === null || n === undefined) return '—';
  return new Intl.NumberFormat('en-US').format(n);
}

export function formatKrw(krw?: number | null): string {
  if (krw === null || krw === undefined) return '—';
  return `₩${new Intl.NumberFormat('en-US').format(krw)}`;
}

export function formatUsd(usd?: number | null): string {
  if (usd === null || usd === undefined) return '—';
  return `$${new Intl.NumberFormat('en-US').format(Math.round(usd))}`;
}
