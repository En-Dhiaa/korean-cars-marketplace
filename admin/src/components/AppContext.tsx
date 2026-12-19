'use client';

import React, { createContext, useContext, useEffect, useState } from 'react';
import { Lang, dict } from '@/lib/i18n';
import { UserDto } from '@/lib/types';

interface AppContextValue {
  lang: Lang;
  setLang: (l: Lang) => void;
  dark: boolean;
  toggleDark: () => void;
  user: UserDto | null;
  setUser: (u: UserDto | null) => void;
  t: (typeof dict)['ar'];
}

const AppContext = createContext<AppContextValue | null>(null);

export function AppProvider({ children }: { children: React.ReactNode }) {
  const [lang, setLangState] = useState<Lang>('ar');
  const [dark, setDark] = useState(false);
  const [user, setUser] = useState<UserDto | null>(null);

  useEffect(() => {
    const savedLang = (localStorage.getItem('koreaauto_admin_lang') as Lang) || 'ar';
    const savedDark = localStorage.getItem('koreaauto_admin_dark') === 'true';
    const savedUser = localStorage.getItem('koreaauto_admin_user');
    setLangState(savedLang);
    setDark(savedDark);
    if (savedUser) {
      try { setUser(JSON.parse(savedUser)); } catch {}
    }
    document.documentElement.lang = savedLang;
    document.documentElement.dir = savedLang === 'ar' ? 'rtl' : 'ltr';
    document.documentElement.classList.toggle('dark', savedDark);
  }, []);

  const setLang = (l: Lang) => {
    setLangState(l);
    localStorage.setItem('koreaauto_admin_lang', l);
    document.documentElement.lang = l;
    document.documentElement.dir = l === 'ar' ? 'rtl' : 'ltr';
  };

  const toggleDark = () => {
    setDark((prev) => {
      const next = !prev;
      localStorage.setItem('koreaauto_admin_dark', String(next));
      document.documentElement.classList.toggle('dark', next);
      return next;
    });
  };

  return (
    <AppContext.Provider value={{ lang, setLang, dark, toggleDark, user, setUser, t: dict[lang] }}>
      {children}
    </AppContext.Provider>
  );
}

export function useApp() {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}
