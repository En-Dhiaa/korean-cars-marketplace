'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { AdminShell } from '@/components/AdminShell';
import { useApp } from '@/components/AppContext';
import { apiFetch } from '@/lib/api';
import { UserDto } from '@/lib/types';

export default function UsersPage() {
  const { lang, t } = useApp();
  const [users, setUsers] = useState<UserDto[]>([]);

  const load = useCallback(async () => {
    const res = await apiFetch<UserDto[]>('/api/admin/users');
    if (res.success && res.data) setUsers(res.data);
  }, []);

  useEffect(() => { load(); }, [load]);

  const toggleActive = async (u: UserDto) => {
    await apiFetch(`/api/admin/users/${u.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isActive: !u.isActive })
    });
    load();
  };

  const changeRole = async (u: UserDto, roleNum: number) => {
    await apiFetch(`/api/admin/users/${u.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ role: roleNum })
    });
    load();
  };

  return (
    <AdminShell>
      <div className="space-y-6">
        <h1 className="text-2xl font-extrabold">{t.users}</h1>
        <div className="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 overflow-x-auto">
          {users.length === 0 ? (
            <div className="p-8 text-center text-slate-400 text-sm">{t.noData}</div>
          ) : (
            <table className="w-full text-sm">
              <thead className="bg-slate-50 dark:bg-slate-800/50 text-xs text-slate-500">
                <tr>
                  <th className="p-3 text-start">{lang === 'ar' ? 'الاسم' : 'Name'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'التواصل' : 'Contact'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'الصلاحية' : 'Role'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'الطلبات / المفضلة' : 'Orders / Favs'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'الحالة' : 'Status'}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                {users.map((u) => (
                  <tr key={u.id}>
                    <td className="p-3 font-bold">{u.fullName}</td>
                    <td className="p-3 text-xs">
                      <div>{u.email}</div>
                      <div className="text-slate-500">{u.phoneNumber || '—'}</div>
                    </td>
                    <td className="p-3">
                      <select
                        value={u.role === 'Admin' ? 2 : u.role === 'Staff' ? 1 : 0}
                        onChange={(e) => changeRole(u, Number(e.target.value))}
                        className="p-1.5 rounded-lg border dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold"
                      >
                        <option value={0}>Customer</option>
                        <option value={1}>Staff</option>
                        <option value={2}>Admin</option>
                      </select>
                    </td>
                    <td className="p-3 text-xs">{u.requestsCount ?? 0} / {u.favoritesCount ?? 0}</td>
                    <td className="p-3">
                      <button
                        onClick={() => toggleActive(u)}
                        className={`px-3 py-1 rounded-full text-xs font-bold ${
                          u.isActive ? 'bg-emerald-100 text-emerald-700' : 'bg-rose-100 text-rose-700'
                        }`}
                      >
                        {u.isActive ? (lang === 'ar' ? 'نشط' : 'Active') : (lang === 'ar' ? 'موقوف' : 'Disabled')}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </AdminShell>
  );
}
