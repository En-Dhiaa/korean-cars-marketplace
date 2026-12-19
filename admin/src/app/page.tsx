'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import {
  Users, Car, Heart, ShoppingBag, BellRing, MessageSquare,
  Activity, Database, AlertTriangle
} from 'lucide-react';
import { AdminShell } from '@/components/AdminShell';
import { useApp } from '@/components/AppContext';
import { apiFetch, formatNumber } from '@/lib/api';
import { DashboardStats } from '@/lib/types';
import { STATUS_LABELS } from '@/lib/i18n';

export default function DashboardPage() {
  const { lang, t } = useApp();
  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [error, setError] = useState('');

  useEffect(() => {
    apiFetch<DashboardStats>('/api/admin/dashboard').then((res) => {
      if (res.success && res.data) setStats(res.data);
      else setError(res.message || 'Failed loading stats');
    });
  }, []);

  const cards = stats
    ? [
        { label: lang === 'ar' ? 'إجمالي المستخدمين' : 'Total Users', value: formatNumber(stats.totalUsers), icon: Users, color: 'text-blue-600 bg-blue-50 dark:bg-blue-950/50' },
        { label: lang === 'ar' ? 'سيارات مُتتبّعة / مميزة' : 'Tracked / Featured Cars', value: `${formatNumber(stats.totalCarsViewedOrCurated)} / ${formatNumber(stats.featuredCarsCount)}`, icon: Car, color: 'text-indigo-600 bg-indigo-50 dark:bg-indigo-950/50' },
        { label: lang === 'ar' ? 'المفضلات' : 'Favorites', value: formatNumber(stats.totalFavorites), icon: Heart, color: 'text-rose-600 bg-rose-50 dark:bg-rose-950/50' },
        { label: lang === 'ar' ? 'إجمالي الطلبات' : 'Total Requests', value: formatNumber(stats.totalRequests), icon: ShoppingBag, color: 'text-emerald-600 bg-emerald-50 dark:bg-emerald-950/50' },
        { label: lang === 'ar' ? 'طلبات جديدة' : 'New Requests', value: formatNumber(stats.newRequests), icon: BellRing, color: 'text-amber-600 bg-amber-50 dark:bg-amber-950/50' },
        { label: lang === 'ar' ? 'المحادثات النشطة' : 'Active Chats', value: formatNumber(stats.activeConversations), icon: MessageSquare, color: 'text-purple-600 bg-purple-50 dark:bg-purple-950/50' },
        { label: lang === 'ar' ? 'طلبات API اليوم' : 'API Calls Today', value: stats.lastKnownQuotaLimit ? `${stats.apiRequestsToday} / ${stats.lastKnownQuotaLimit}` : formatNumber(stats.apiRequestsToday), icon: Activity, color: 'text-cyan-600 bg-cyan-50 dark:bg-cyan-950/50' },
        { label: lang === 'ar' ? 'الكاش / الضربات' : 'Cache Entries / Hits', value: `${formatNumber(stats.cacheEntriesCount)} / ${formatNumber(stats.cacheTotalHits)}`, icon: Database, color: 'text-slate-600 bg-slate-100 dark:bg-slate-800' }
      ]
    : [];

  const maxUsage = stats ? Math.max(1, ...stats.usageLast7Days.map((d) => Math.max(d.apiCalls, d.carViews, d.requests))) : 1;

  return (
    <AdminShell>
      <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-extrabold">{t.dashboard}</h1>
          <p className="text-sm text-slate-500 dark:text-slate-400">
            {lang === 'ar' ? 'ملخص أداء المنصة وحالة مزود ENCAR والطلبات.' : 'Platform overview, ENCAR provider quota, and import requests.'}
          </p>
        </div>

        {error && (
          <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 text-rose-700 dark:text-rose-300 text-sm">{error}</div>
        )}

        {stats && !stats.isApiKeyConfigured && (
          <div className="p-4 rounded-2xl bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div className="flex items-start gap-3">
              <AlertTriangle className="h-5 w-5 text-amber-600 shrink-0 mt-0.5" />
              <div>
                <div className="font-bold text-amber-900 dark:text-amber-200 text-sm">{t.apiNotConfigured}</div>
                <div className="text-xs text-amber-700 dark:text-amber-300 mt-0.5">{t.apiConfigureHint}</div>
              </div>
            </div>
            <Link href="/settings" className="px-4 py-2 rounded-xl bg-amber-500 hover:bg-amber-600 text-slate-950 font-bold text-xs shrink-0 text-center">
              {t.goSettings}
            </Link>
          </div>
        )}

        {!stats ? (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            {Array.from({ length: 8 }).map((_, i) => (
              <div key={i} className="h-28 rounded-2xl bg-slate-200 dark:bg-slate-800 animate-pulse" />
            ))}
          </div>
        ) : (
          <>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
              {cards.map((c) => {
                const Icon = c.icon;
                return (
                  <div key={c.label} className="bg-white dark:bg-slate-900 rounded-2xl p-5 border border-slate-200 dark:border-slate-800 shadow-sm">
                    <div className="flex items-center justify-between">
                      <span className="text-xs font-bold text-slate-500 dark:text-slate-400">{c.label}</span>
                      <span className={`p-2 rounded-xl ${c.color}`}>
                        <Icon className="h-4 w-4" />
                      </span>
                    </div>
                    <div className="text-2xl font-extrabold mt-3">{c.value}</div>
                  </div>
                );
              })}
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
              <div className="lg:col-span-2 bg-white dark:bg-slate-900 rounded-2xl p-6 border border-slate-200 dark:border-slate-800">
                <h2 className="font-bold text-base mb-4">
                  {lang === 'ar' ? 'النشاط خلال آخر 7 أيام' : 'Activity (Last 7 Days)'}
                </h2>
                <div className="flex items-end gap-3 h-48">
                  {stats.usageLast7Days.map((d) => (
                    <div key={d.date} className="flex-1 flex flex-col items-center gap-2 h-full justify-end">
                      <div className="w-full flex items-end justify-center gap-1 h-36">
                        <div title={`API: ${d.apiCalls}`} style={{ height: `${Math.max(4, (d.apiCalls / maxUsage) * 100)}%` }} className="w-2.5 bg-blue-500 rounded-t" />
                        <div title={`Views: ${d.carViews}`} style={{ height: `${Math.max(4, (d.carViews / maxUsage) * 100)}%` }} className="w-2.5 bg-amber-500 rounded-t" />
                        <div title={`Orders: ${d.requests}`} style={{ height: `${Math.max(4, (d.requests / maxUsage) * 100)}%` }} className="w-2.5 bg-emerald-500 rounded-t" />
                      </div>
                      <span className="text-[10px] text-slate-500">{d.date.slice(5)}</span>
                    </div>
                  ))}
                </div>
                <div className="flex gap-4 mt-4 text-xs text-slate-500">
                  <span className="flex items-center gap-1.5"><span className="h-2.5 w-2.5 rounded-full bg-blue-500" />API</span>
                  <span className="flex items-center gap-1.5"><span className="h-2.5 w-2.5 rounded-full bg-amber-500" />{lang === 'ar' ? 'مشاهدات' : 'Views'}</span>
                  <span className="flex items-center gap-1.5"><span className="h-2.5 w-2.5 rounded-full bg-emerald-500" />{lang === 'ar' ? 'طلبات' : 'Orders'}</span>
                </div>
              </div>

              <div className="bg-white dark:bg-slate-900 rounded-2xl p-6 border border-slate-200 dark:border-slate-800">
                <h2 className="font-bold text-base mb-4">
                  {lang === 'ar' ? 'حالة الطلبات' : 'Orders by Status'}
                </h2>
                {stats.requestsByStatus.length === 0 ? (
                  <p className="text-sm text-slate-400">{t.noData}</p>
                ) : (
                  <div className="space-y-3">
                    {stats.requestsByStatus.map((s) => {
                      const info = STATUS_LABELS[s.status] || { ar: s.status, en: s.status, color: 'bg-slate-100 text-slate-700' };
                      return (
                        <div key={s.status} className="flex items-center justify-between">
                          <span className={`px-2.5 py-1 rounded-full text-xs font-bold ${info.color}`}>
                            {lang === 'ar' ? info.ar : info.en}
                          </span>
                          <span className="font-bold">{s.count}</span>
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>
            </div>
          </>
        )}
      </div>
    </AdminShell>
  );
}
