'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { AdminShell } from '@/components/AdminShell';
import { useApp } from '@/components/AppContext';
import { apiFetch, formatUsd } from '@/lib/api';
import { CarRequestDto } from '@/lib/types';
import { STATUS_LABELS } from '@/lib/i18n';

const STATUS_OPTIONS = [
  { value: 0, key: 'New' },
  { value: 1, key: 'InReview' },
  { value: 2, key: 'Contacted' },
  { value: 3, key: 'Quoted' },
  { value: 4, key: 'Completed' },
  { value: 5, key: 'Cancelled' }
];

export default function OrdersPage() {
  const { lang, t } = useApp();
  const [orders, setOrders] = useState<CarRequestDto[]>([]);
  const [statusFilter, setStatusFilter] = useState<string>('ALL');
  const [search, setSearch] = useState('');
  const [selected, setSelected] = useState<CarRequestDto | null>(null);
  const [statusVal, setStatusVal] = useState(0);
  const [adminNote, setAdminNote] = useState('');
  const [quotedUsd, setQuotedUsd] = useState('');
  const [msg, setMsg] = useState('');

  const load = useCallback(async () => {
    const res = await apiFetch<CarRequestDto[]>('/api/requests');
    if (res.success && res.data) setOrders(res.data);
  }, []);

  useEffect(() => { load(); }, [load]);

  const openEditor = (o: CarRequestDto) => {
    setSelected(o);
    setStatusVal(o.status);
    setAdminNote(o.adminNote || '');
    setQuotedUsd(o.quotedPriceUsd ? String(o.quotedPriceUsd) : '');
    setMsg('');
  };

  const saveUpdate = async () => {
    if (!selected) return;
    const res = await apiFetch<CarRequestDto>(`/api/requests/${selected.id}/status`, {
      method: 'PATCH',
      body: JSON.stringify({
        status: statusVal,
        adminNote,
        quotedPriceUsd: quotedUsd ? Number(quotedUsd) : null
      })
    });
    if (res.success) {
      setMsg(t.saved);
      setSelected(null);
      load();
    }
  };

  const filtered = orders.filter((o) => {
    if (statusFilter !== 'ALL' && o.statusName !== statusFilter) return false;
    if (search.trim()) {
      const q = search.trim().toLowerCase();
      return o.customerName.toLowerCase().includes(q) || o.carTitle.toLowerCase().includes(q) || o.externalCarId.includes(q);
    }
    return true;
  });

  return (
    <AdminShell>
      <div className="space-y-6">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <h1 className="text-2xl font-extrabold">{t.orders}</h1>
          <div className="flex gap-2">
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={t.search}
              className="px-3 py-2 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-900 text-sm"
            />
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="px-3 py-2 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-900 text-sm"
            >
              <option value="ALL">{lang === 'ar' ? 'جميع الحالات' : 'All statuses'}</option>
              {STATUS_OPTIONS.map((opt) => (
                <option key={opt.key} value={opt.key}>{lang === 'ar' ? STATUS_LABELS[opt.key].ar : STATUS_LABELS[opt.key].en}</option>
              ))}
            </select>
          </div>
        </div>
        {msg && <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700 text-sm font-bold">{msg}</div>}

        <div className="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 overflow-x-auto">
          {filtered.length === 0 ? (
            <div className="p-8 text-center text-slate-400 text-sm">{t.noData}</div>
          ) : (
            <table className="w-full text-sm">
              <thead className="bg-slate-50 dark:bg-slate-800/50 text-xs text-slate-500">
                <tr>
                  <th className="p-3 text-start">{lang === 'ar' ? 'العميل' : 'Customer'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'السيارة' : 'Car'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'المدينة / الهاتف' : 'City / Phone'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'عرض السعر' : 'Quote'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'الحالة' : 'Status'}</th>
                  <th className="p-3 text-start">{lang === 'ar' ? 'إجراء' : 'Action'}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                {filtered.map((o) => {
                  const st = STATUS_LABELS[o.statusName] || { ar: o.statusName, en: o.statusName, color: 'bg-slate-100' };
                  return (
                    <tr key={o.id}>
                      <td className="p-3">
                        <div className="font-bold">{o.customerName}</div>
                        <div className="text-xs text-slate-500">{o.customerEmail}</div>
                      </td>
                      <td className="p-3">
                        <div className="font-semibold">{o.carTitle}</div>
                        <div className="text-xs font-mono text-slate-500">#{o.externalCarId}</div>
                      </td>
                      <td className="p-3 text-xs">{o.deliveryCity || '—'} · {o.customerPhone || '—'}</td>
                      <td className="p-3 font-bold">{formatUsd(o.quotedPriceUsd)}</td>
                      <td className="p-3">
                        <span className={`px-2.5 py-1 rounded-full text-xs font-bold ${st.color}`}>
                          {lang === 'ar' ? st.ar : st.en}
                        </span>
                      </td>
                      <td className="p-3">
                        <button onClick={() => openEditor(o)} className="px-3 py-1.5 rounded-lg bg-blue-600 text-white text-xs font-bold">
                          {lang === 'ar' ? 'تحديث' : 'Update'}
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          )}
        </div>

        {selected && (
          <div className="fixed inset-0 z-50 bg-slate-950/60 flex items-center justify-center p-4">
            <div className="w-full max-w-lg bg-white dark:bg-slate-900 rounded-2xl p-6 space-y-4 shadow-2xl">
              <h2 className="text-lg font-extrabold">{selected.carTitle}</h2>
              <p className="text-xs text-slate-500">{selected.customerNote || '—'}</p>

              <div>
                <label className="block text-xs font-bold mb-1">{lang === 'ar' ? 'حالة الطلب' : 'Status'}</label>
                <select value={statusVal} onChange={(e) => setStatusVal(Number(e.target.value))} className="w-full p-2.5 rounded-xl border dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-sm">
                  {STATUS_OPTIONS.map((opt) => (
                    <option key={opt.value} value={opt.value}>
                      {lang === 'ar' ? STATUS_LABELS[opt.key].ar : STATUS_LABELS[opt.key].en}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block text-xs font-bold mb-1">{lang === 'ar' ? 'عرض السعر شامل التقدير (USD)' : 'Quoted Price (USD)'}</label>
                <input type="number" value={quotedUsd} onChange={(e) => setQuotedUsd(e.target.value)} className="w-full p-2.5 rounded-xl border dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-sm" />
              </div>

              <div>
                <label className="block text-xs font-bold mb-1">{lang === 'ar' ? 'رد الإدارة / ملاحظات' : 'Admin Note'}</label>
                <textarea rows={3} value={adminNote} onChange={(e) => setAdminNote(e.target.value)} className="w-full p-2.5 rounded-xl border dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-sm" />
              </div>

              <div className="flex gap-2 justify-end">
                <button onClick={() => setSelected(null)} className="px-4 py-2 rounded-xl border dark:border-slate-700 text-sm font-semibold">
                  {lang === 'ar' ? 'إلغاء' : 'Cancel'}
                </button>
                <button onClick={saveUpdate} className="px-4 py-2 rounded-xl bg-blue-600 text-white text-sm font-bold">
                  {t.save}
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
    </AdminShell>
  );
}
