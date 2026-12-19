'use client';

import React, { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { Star, EyeOff, Sparkles, Search, RefreshCw, AlertTriangle } from 'lucide-react';
import { AdminShell } from '@/components/AdminShell';
import { useApp } from '@/components/AppContext';
import { apiFetch, formatKrw, formatNumber } from '@/lib/api';
import { CarCuration, CarSearchResult, CarSummary } from '@/lib/types';

export default function CarsAdminPage() {
  const { lang, t } = useApp();
  const [query, setQuery] = useState('');
  const [liveCars, setLiveCars] = useState<CarSummary[]>([]);
  const [curations, setCurations] = useState<CarCuration[]>([]);
  const [apiNotice, setApiNotice] = useState('');
  const [loading, setLoading] = useState(false);

  const loadCurations = useCallback(async () => {
    const res = await apiFetch<CarCuration[]>('/api/admin/curations');
    if (res.success && res.data) setCurations(res.data);
  }, []);

  const searchLive = useCallback(async (q: string) => {
    setLoading(true);
    setApiNotice('');
    const qs = new URLSearchParams({ includeHidden: 'true', count: '24', lang });
    if (q.trim()) qs.set('q', q.trim());
    const res = await apiFetch<CarSearchResult>(`/api/cars?${qs.toString()}`);
    if (res.success && res.data) {
      setLiveCars(res.data.results);
      if (res.data.notice) setApiNotice(res.data.notice);
    } else {
      setLiveCars([]);
      setApiNotice(res.message || t.apiNotConfigured);
    }
    setLoading(false);
  }, [lang, t.apiNotConfigured]);

  useEffect(() => {
    loadCurations();
    searchLive('');
  }, [loadCurations, searchLive]);

  const toggleFlag = async (car: CarSummary, field: 'isFeatured' | 'isSuggested' | 'isHidden') => {
    const payload = {
      externalCarId: car.id,
      provider: car.provider,
      isFeatured: field === 'isFeatured' ? !car.isFeatured : car.isFeatured,
      isSuggested: field === 'isSuggested' ? !car.isSuggested : car.isSuggested,
      isHidden: field === 'isHidden' ? !car.isHidden : car.isHidden,
      cachedTitle: car.title,
      cachedBrand: car.brand,
      cachedYear: car.year,
      cachedPriceKrw: car.priceKrw,
      cachedThumbnailUrl: car.thumbnailUrl
    };
    const res = await apiFetch<CarCuration>('/api/admin/curations', { method: 'PUT', body: JSON.stringify(payload) });
    if (res.success) {
      setLiveCars((prev) => prev.map((c) => (c.id === car.id ? { ...c, [field]: !c[field] } : c)));
      loadCurations();
    }
  };

  return (
    <AdminShell>
      <div className="space-y-6">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <h1 className="text-2xl font-extrabold">{t.cars}</h1>
            <p className="text-sm text-slate-500 dark:text-slate-400">
              {lang === 'ar' ? 'استعرض السيارات من API وحدد المميزة أو المقترحة أو المخفية.' : 'Browse live API cars and curate featured, suggested, or hidden listings.'}
            </p>
          </div>
          <form onSubmit={(e) => { e.preventDefault(); searchLive(query); }} className="flex gap-2">
            <div className="relative">
              <Search className="h-4 w-4 text-slate-400 absolute top-3 start-3" />
              <input
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={t.search}
                className="ps-9 pe-3 py-2 rounded-xl border border-slate-300 dark:border-slate-700 bg-white dark:bg-slate-900 text-sm"
              />
            </div>
            <button type="submit" className="px-4 py-2 rounded-xl bg-blue-600 text-white text-sm font-bold flex items-center gap-1.5">
              <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
              <span>{lang === 'ar' ? 'بحث' : 'Search'}</span>
            </button>
          </form>
        </div>

        {apiNotice && (
          <div className="p-4 rounded-2xl bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 flex items-center justify-between gap-3">
            <div className="flex items-center gap-2 text-sm text-amber-800 dark:text-amber-200">
              <AlertTriangle className="h-4 w-4 shrink-0" />
              <span>{apiNotice}</span>
            </div>
            <Link href="/settings" className="text-xs font-bold underline shrink-0">{t.goSettings}</Link>
          </div>
        )}

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {liveCars.map((car) => (
            <div key={car.id} className="bg-white dark:bg-slate-900 rounded-2xl overflow-hidden border border-slate-200 dark:border-slate-800 flex flex-col">
              <div className="aspect-[16/10] bg-slate-200 dark:bg-slate-800 relative overflow-hidden">
                {car.thumbnailUrl && <img src={car.thumbnailUrl} alt={car.title} className="w-full h-full object-cover" />}
                <span className="absolute top-2 start-2 px-2 py-0.5 rounded-md bg-slate-900/75 text-white text-[11px] font-mono">#{car.id}</span>
              </div>
              <div className="p-4 flex-1 flex flex-col justify-between gap-3">
                <div>
                  <div className="font-bold text-sm line-clamp-1">{car.title}</div>
                  <div className="text-xs text-slate-500 mt-1">
                    {car.year || '—'} · {formatNumber(car.mileageKm)} km · {car.fuelType || '—'}
                  </div>
                  <div className="text-base font-extrabold text-blue-600 dark:text-blue-400 mt-2">{formatKrw(car.priceKrw)}</div>
                </div>
                <div className="flex gap-2 pt-2 border-t border-slate-100 dark:border-slate-800">
                  <button
                    onClick={() => toggleFlag(car, 'isFeatured')}
                    className={`flex-1 py-1.5 rounded-lg text-xs font-bold flex items-center justify-center gap-1 ${
                      car.isFeatured ? 'bg-amber-500 text-slate-950' : 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300'
                    }`}
                  >
                    <Star className="h-3.5 w-3.5" /> {t.featured}
                  </button>
                  <button
                    onClick={() => toggleFlag(car, 'isSuggested')}
                    className={`flex-1 py-1.5 rounded-lg text-xs font-bold flex items-center justify-center gap-1 ${
                      car.isSuggested ? 'bg-blue-600 text-white' : 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300'
                    }`}
                  >
                    <Sparkles className="h-3.5 w-3.5" /> {t.suggested}
                  </button>
                  <button
                    onClick={() => toggleFlag(car, 'isHidden')}
                    className={`flex-1 py-1.5 rounded-lg text-xs font-bold flex items-center justify-center gap-1 ${
                      car.isHidden ? 'bg-rose-600 text-white' : 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300'
                    }`}
                  >
                    <EyeOff className="h-3.5 w-3.5" /> {t.hidden}
                  </button>
                </div>
              </div>
            </div>
          ))}
        </div>

        <div className="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 overflow-hidden">
          <div className="p-4 border-b border-slate-200 dark:border-slate-800 font-bold text-sm">
            {lang === 'ar' ? `السيارات المنسّقة والمشاهَدة (${curations.length})` : `Curated & Viewed Cars (${curations.length})`}
          </div>
          {curations.length === 0 ? (
            <div className="p-6 text-sm text-slate-400">{t.noData}</div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead className="bg-slate-50 dark:bg-slate-800/50 text-xs text-slate-500">
                  <tr>
                    <th className="p-3 text-start">ID</th>
                    <th className="p-3 text-start">{lang === 'ar' ? 'السيارة' : 'Vehicle'}</th>
                    <th className="p-3 text-start">{lang === 'ar' ? 'مشاهدات' : 'Views'}</th>
                    <th className="p-3 text-start">{lang === 'ar' ? 'الحالة' : 'Flags'}</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                  {curations.map((c) => (
                    <tr key={c.id}>
                      <td className="p-3 font-mono text-xs">{c.externalCarId}</td>
                      <td className="p-3 font-semibold">{c.cachedTitle || '—'}</td>
                      <td className="p-3">{c.viewCount}</td>
                      <td className="p-3 flex gap-1.5 flex-wrap">
                        {c.isFeatured && <span className="px-2 py-0.5 rounded bg-amber-100 text-amber-800 text-xs font-bold">{t.featured}</span>}
                        {c.isSuggested && <span className="px-2 py-0.5 rounded bg-blue-100 text-blue-800 text-xs font-bold">{t.suggested}</span>}
                        {c.isHidden && <span className="px-2 py-0.5 rounded bg-rose-100 text-rose-800 text-xs font-bold">{t.hidden}</span>}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>
    </AdminShell>
  );
}
