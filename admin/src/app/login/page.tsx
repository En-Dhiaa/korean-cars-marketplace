'use client';

import React, { useState } from 'react';
import { useRouter } from 'next/navigation';
import { Car, Lock, Mail } from 'lucide-react';
import { apiFetch, setAuth } from '@/lib/api';
import { AuthResponse } from '@/lib/types';
import { useApp } from '@/components/AppContext';

export default function LoginPage() {
  const router = useRouter();
  const { t, lang, setUser } = useApp();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  const onSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setBusy(true);
    try {
      const res = await apiFetch<AuthResponse>('/api/auth/login', {
        method: 'POST',
        body: JSON.stringify({ email, password })
      });
      if (!res.success || !res.data) {
        setError(res.message || (lang === 'ar' ? 'بيانات الدخول غير صحيحة' : 'Invalid credentials'));
        return;
      }
      if (res.data.user.role !== 'Admin' && res.data.user.role !== 'Staff') {
        setError(lang === 'ar' ? 'هذا الحساب لا يملك صلاحية الإدارة' : 'This account does not have admin or staff access');
        return;
      }
      setAuth(res.data.accessToken, JSON.stringify(res.data.user));
      setUser(res.data.user);
      router.replace('/');
    } catch {
      setError(lang === 'ar' ? 'تعذر الاتصال بالخادم' : 'Unable to reach API server');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-blue-950 p-4">
      <div className="w-full max-w-md bg-white dark:bg-slate-900 rounded-2xl shadow-2xl border border-slate-200 dark:border-slate-800 p-8">
        <div className="flex flex-col items-center text-center mb-8">
          <div className="h-14 w-14 rounded-2xl bg-amber-500 text-slate-950 flex items-center justify-center shadow-lg mb-4">
            <Car className="h-8 w-8" />
          </div>
          <h1 className="text-2xl font-extrabold text-slate-900 dark:text-white">{t.brand}</h1>
          <p className="text-sm text-slate-500 dark:text-slate-400 mt-1">{t.adminPanel}</p>
        </div>

        <form onSubmit={onSubmit} className="space-y-4">
          {error && (
            <div className="p-3 rounded-xl bg-rose-50 dark:bg-rose-950/50 border border-rose-200 dark:border-rose-800 text-sm text-rose-700 dark:text-rose-300">
              {error}
            </div>
          )}

          <div>
            <label className="block text-xs font-bold text-slate-600 dark:text-slate-300 mb-1.5">{t.email}</label>
            <div className="relative">
              <Mail className="h-4 w-4 text-slate-400 absolute top-3.5 start-3.5" />
              <input
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="w-full ps-10 pe-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 focus:ring-2 focus:ring-blue-500 outline-none text-sm"
                placeholder="admin@koreaauto.local"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-600 dark:text-slate-300 mb-1.5">{t.password}</label>
            <div className="relative">
              <Lock className="h-4 w-4 text-slate-400 absolute top-3.5 start-3.5" />
              <input
                type="password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full ps-10 pe-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 focus:ring-2 focus:ring-blue-500 outline-none text-sm"
                placeholder="••••••••"
              />
            </div>
          </div>

          <button
            type="submit"
            disabled={busy}
            className="w-full py-3 rounded-xl bg-blue-600 hover:bg-blue-700 disabled:opacity-60 text-white font-bold text-sm transition shadow-lg"
          >
            {busy ? t.loading : t.login}
          </button>
        </form>
      </div>
    </div>
  );
}
