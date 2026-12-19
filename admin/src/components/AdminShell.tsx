'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import {
  Car, LayoutDashboard, MessageSquare, Settings, ShoppingBag,
  Users, LogOut, Moon, Sun, Globe, Menu, X
} from 'lucide-react';
import { useApp } from './AppContext';
import { clearAuth, getToken } from '@/lib/api';

export function AdminShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { t, lang, setLang, dark, toggleDark, user, setUser } = useApp();
  const [open, setOpen] = useState(false);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    const token = getToken();
    if (!token) {
      router.replace('/login');
      return;
    }
    setReady(true);
  }, [router]);

  const navItems = [
    { href: '/', label: t.dashboard, icon: LayoutDashboard },
    { href: '/cars', label: t.cars, icon: Car },
    { href: '/orders', label: t.orders, icon: ShoppingBag },
    { href: '/chat', label: t.chat, icon: MessageSquare },
    { href: '/users', label: t.users, icon: Users },
    { href: '/settings', label: t.settings, icon: Settings }
  ];

  const handleLogout = () => {
    clearAuth();
    setUser(null);
    router.replace('/login');
  };

  if (!ready) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-slate-50 dark:bg-slate-950 text-slate-600 dark:text-slate-300">
        {t.loading}
      </div>
    );
  }

  return (
    <div className="min-h-screen flex bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100">
      {/* Sidebar */}
      <aside className={`fixed inset-y-0 z-40 w-64 bg-slate-900 text-white transition-transform lg:static lg:translate-x-0 ${
        lang === 'ar' ? 'right-0' : 'left-0'
      } ${open ? 'translate-x-0' : lang === 'ar' ? 'translate-x-full' : '-translate-x-full'}`}>
        <div className="p-5 flex items-center justify-between border-b border-slate-800">
          <div>
            <div className="text-lg font-extrabold tracking-tight flex items-center gap-2">
              <span className="inline-flex h-8 w-8 items-center justify-center rounded-lg bg-amber-500 text-slate-950">
                <Car className="h-5 w-5" />
              </span>
              <span>{t.brand}</span>
            </div>
            <p className="text-xs text-slate-400 mt-1">{t.adminPanel}</p>
          </div>
          <button onClick={() => setOpen(false)} className="lg:hidden text-slate-400 hover:text-white">
            <X className="h-5 w-5" />
          </button>
        </div>

        <nav className="p-3 space-y-1">
          {navItems.map((item) => {
            const Icon = item.icon;
            const active = pathname === item.href;
            return (
              <Link
                key={item.href}
                href={item.href}
                onClick={() => setOpen(false)}
                className={`flex items-center gap-3 px-4 py-2.5 rounded-xl text-sm font-semibold transition ${
                  active ? 'bg-blue-600 text-white shadow' : 'text-slate-300 hover:bg-slate-800 hover:text-white'
                }`}
              >
                <Icon className="h-4 w-4 shrink-0" />
                <span>{item.label}</span>
              </Link>
            );
          })}
        </nav>

        <div className="absolute bottom-0 inset-x-0 p-4 border-t border-slate-800 space-y-3">
          {user && (
            <div className="text-xs">
              <div className="font-bold text-white truncate">{user.fullName}</div>
              <div className="text-slate-400 truncate">{user.email} ({user.role})</div>
            </div>
          )}
          <button
            onClick={handleLogout}
            className="w-full flex items-center justify-center gap-2 px-3 py-2 rounded-lg bg-slate-800 hover:bg-rose-600 text-xs font-semibold transition"
          >
            <LogOut className="h-4 w-4" />
            <span>{t.logout}</span>
          </button>
        </div>
      </aside>

      {/* Main Content */}
      <div className="flex-1 flex flex-col min-w-0">
        <header className="h-16 px-4 lg:px-8 flex items-center justify-between bg-white dark:bg-slate-900 border-b border-slate-200 dark:border-slate-800 sticky top-0 z-30">
          <button onClick={() => setOpen(true)} className="lg:hidden p-2 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800">
            <Menu className="h-5 w-5" />
          </button>
          <div className="hidden lg:block text-sm font-semibold text-slate-500 dark:text-slate-400">
            {t.brand} — {t.adminPanel}
          </div>
          <div className="flex items-center gap-2">
            <button
              onClick={() => setLang(lang === 'ar' ? 'en' : 'ar')}
              className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-xs font-bold hover:bg-slate-100 dark:hover:bg-slate-800"
            >
              <Globe className="h-3.5 w-3.5" />
              <span>{lang === 'ar' ? 'English' : 'العربية'}</span>
            </button>
            <button
              onClick={toggleDark}
              className="p-2 rounded-lg border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800"
              aria-label="Toggle theme"
            >
              {dark ? <Sun className="h-4 w-4 text-amber-400" /> : <Moon className="h-4 w-4 text-slate-700" />}
            </button>
          </div>
        </header>

        <main className="flex-1 p-4 lg:p-8 max-w-7xl w-full mx-auto">{children}</main>
      </div>
    </div>
  );
}
