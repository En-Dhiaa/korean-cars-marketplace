'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { Save, PlugZap, Trash2, Info } from 'lucide-react';
import { AdminShell } from '@/components/AdminShell';
import { useApp } from '@/components/AppContext';
import { apiFetch } from '@/lib/api';
import { AppSetting, ProviderStatus } from '@/lib/types';

interface AuditLogItem {
  id: string;
  action: string;
  entityType: string;
  entityId?: string;
  details?: string;
  createdAt: string;
}

export default function SettingsPage() {
  const { lang, t } = useApp();
  const [settings, setSettings] = useState<AppSetting[]>([]);
  const [draft, setDraft] = useState<Record<string, string>>({});
  const [status, setStatus] = useState<ProviderStatus | null>(null);
  const [logs, setLogs] = useState<AuditLogItem[]>([]);
  const [feedback, setFeedback] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  const load = useCallback(async () => {
    const [sr, pr, lr] = await Promise.all([
      apiFetch<AppSetting[]>('/api/admin/settings'),
      apiFetch<ProviderStatus>('/api/admin/provider/status'),
      apiFetch<AuditLogItem[]>('/api/admin/audit-logs?take=20')
    ]);
    if (sr.success && sr.data) {
      setSettings(sr.data);
      const map: Record<string, string> = {};
      sr.data.forEach((s) => { map[s.key] = s.value; });
      setDraft(map);
    }
    if (pr.success && pr.data) setStatus(pr.data);
    if (lr.success && lr.data) setLogs(lr.data);
  }, []);

  useEffect(() => { load(); }, [load]);

  const saveAll = async () => {
    setFeedback(null);
    const items = Object.entries(draft).map(([key, value]) => ({ key, value }));
    const res = await apiFetch<boolean>('/api/admin/settings', { method: 'PUT', body: JSON.stringify(items) });
    if (res.success) {
      setFeedback({ type: 'ok', text: t.saved });
      load();
    } else {
      setFeedback({ type: 'err', text: res.message || 'Error saving settings' });
    }
  };

  const testProvider = async () => {
    setFeedback(null);
    const res = await apiFetch<string>('/api/admin/provider/test', { method: 'POST' });
    if (res.success) setFeedback({ type: 'ok', text: res.data || 'OK' });
    else setFeedback({ type: 'err', text: res.message || 'Connection test failed' });
    load();
  };

  const clearCache = async () => {
    const res = await apiFetch<{ removedEntries: number }>('/api/admin/provider/clear-cache', { method: 'POST' });
    if (res.success && res.data) {
      setFeedback({ type: 'ok', text: lang === 'ar' ? `تم حذف ${res.data.removedEntries} سجل من الكاش` : `Removed ${res.data.removedEntries} cached entries` });
      load();
    }
  };

  return (
    <AdminShell>
      <div className="space-y-6">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <h1 className="text-2xl font-extrabold">{t.settings}</h1>
          <div className="flex gap-2">
            <button onClick={testProvider} className="px-4 py-2 rounded-xl bg-amber-500 hover:bg-amber-600 text-slate-950 font-bold text-xs flex items-center gap-1.5">
              <PlugZap className="h-4 w-4" />
              <span>{lang === 'ar' ? 'اختبار اتصال API' : 'Test API Connection'}</span>
            </button>
            <button onClick={clearCache} className="px-4 py-2 rounded-xl border border-slate-300 dark:border-slate-700 font-bold text-xs flex items-center gap-1.5">
              <Trash2 className="h-4 w-4" />
              <span>{lang === 'ar' ? 'مسح الكاش' : 'Clear Cache'}</span>
            </button>
            <button onClick={saveAll} className="px-4 py-2 rounded-xl bg-blue-600 hover:bg-blue-700 text-white font-bold text-xs flex items-center gap-1.5">
              <Save className="h-4 w-4" />
              <span>{t.save}</span>
            </button>
          </div>
        </div>

        {feedback && (
          <div className={`p-3 rounded-xl text-sm font-bold ${
            feedback.type === 'ok' ? 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950/50 dark:text-emerald-300' : 'bg-rose-50 text-rose-700 dark:bg-rose-950/50 dark:text-rose-300'
          }`}>
            {feedback.text}
          </div>
        )}

        {status && (
          <div className="bg-white dark:bg-slate-900 rounded-2xl p-5 border border-slate-200 dark:border-slate-800 grid grid-cols-2 lg:grid-cols-4 gap-4 text-sm">
            <div>
              <div className="text-xs text-slate-500">{lang === 'ar' ? 'المزود النشط' : 'Active Provider'}</div>
              <div className="font-extrabold mt-0.5">{status.activeProvider}</div>
            </div>
            <div>
              <div className="text-xs text-slate-500">{lang === 'ar' ? 'حالة المفتاح' : 'API Key'}</div>
              <div className={`font-extrabold mt-0.5 ${status.isApiKeyConfigured ? 'text-emerald-600' : 'text-amber-600'}`}>
                {status.isApiKeyConfigured ? (lang === 'ar' ? 'مُفعّل' : 'Configured') : (lang === 'ar' ? 'غير مُفعّل' : 'Missing')}
              </div>
            </div>
            <div>
              <div className="text-xs text-slate-500">{lang === 'ar' ? 'طلبات اليوم / المتبقي' : 'Today / Remaining'}</div>
              <div className="font-extrabold mt-0.5">{status.requestsToday} / {status.remainingQuota ?? '—'}</div>
            </div>
            <div>
              <div className="text-xs text-slate-500">{lang === 'ar' ? 'سجلات الكاش' : 'Cache Entries'}</div>
              <div className="font-extrabold mt-0.5">{status.cacheEntries}</div>
            </div>
          </div>
        )}

        <div className="p-4 rounded-xl bg-blue-50 dark:bg-blue-950/40 border border-blue-200 dark:border-blue-800 text-xs text-blue-800 dark:text-blue-200 flex items-start gap-2">
          <Info className="h-4 w-4 shrink-0 mt-0.5" />
          <span>
            {lang === 'ar'
              ? 'ملاحظة: مفاتيح API تُحفظ مشفرةً/مقنّعة على الخادم فقط ولا تُرسل مطلقاً إلى تطبيق Android. إشعارات الدفع الخارجية (FCM) تتطلب ربط مشروع Firebase لاحقاً.'
              : 'Note: API keys are stored strictly server-side and never sent to the Android APK. External push notifications (FCM) require connecting a Firebase project.'}
          </span>
        </div>

        <div className="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 divide-y divide-slate-100 dark:divide-slate-800">
          {settings.map((s) => (
            <div key={s.key} className="p-4 grid grid-cols-1 lg:grid-cols-3 gap-3 items-start">
              <div>
                <div className="font-mono text-xs font-bold text-slate-700 dark:text-slate-200">{s.key}</div>
                <div className="text-xs text-slate-500 mt-0.5">{s.description}</div>
              </div>
              <div className="lg:col-span-2">
                {s.key.includes('policy') || s.key.includes('terms') ? (
                  <textarea
                    rows={3}
                    value={draft[s.key] ?? ''}
                    onChange={(e) => setDraft({ ...draft, [s.key]: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-sm"
                  />
                ) : (
                  <input
                    type={s.isSecret ? 'password' : 'text'}
                    value={draft[s.key] ?? ''}
                    onChange={(e) => setDraft({ ...draft, [s.key]: e.target.value })}
                    placeholder={s.isSecret ? (s.hasValue ? '•••• (configured — enter new value to replace)' : 'Paste API key here') : ''}
                    className="w-full p-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-sm font-mono"
                  />
                )}
              </div>
            </div>
          ))}
        </div>

        <div className="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 overflow-hidden">
          <div className="p-4 border-b border-slate-200 dark:border-slate-800 font-bold text-sm">
            {lang === 'ar' ? 'سجل التدقيق الأخير (Audit Logs)' : 'Recent Audit Logs'}
          </div>
          {logs.length === 0 ? (
            <div className="p-6 text-sm text-slate-400">{t.noData}</div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-xs">
                <thead className="bg-slate-50 dark:bg-slate-800/50 text-slate-500">
                  <tr>
                    <th className="p-3 text-start">{lang === 'ar' ? 'الوقت' : 'Time'}</th>
                    <th className="p-3 text-start">{lang === 'ar' ? 'الإجراء' : 'Action'}</th>
                    <th className="p-3 text-start">{lang === 'ar' ? 'الكيان' : 'Entity'}</th>
                    <th className="p-3 text-start">{lang === 'ar' ? 'التفاصيل' : 'Details'}</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                  {logs.map((l) => (
                    <tr key={l.id}>
                      <td className="p-3 font-mono whitespace-nowrap">{new Date(l.createdAt).toLocaleString()}</td>
                      <td className="p-3 font-bold">{l.action}</td>
                      <td className="p-3">{l.entityType} {l.entityId ? `#${l.entityId.slice(0, 8)}` : ''}</td>
                      <td className="p-3 text-slate-500">{l.details || '—'}</td>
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
