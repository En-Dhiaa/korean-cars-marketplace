'use client';

import React, { useCallback, useEffect, useRef, useState } from 'react';
import * as signalR from '@microsoft/signalr';
import { Send, CheckCheck, UserCheck, ImagePlus } from 'lucide-react';
import { AdminShell } from '@/components/AdminShell';
import { useApp } from '@/components/AppContext';
import { API_BASE, apiFetch, getToken } from '@/lib/api';
import { ChatConversation, ChatMessage } from '@/lib/types';

interface StaffOption {
  id: string;
  fullName: string;
  email: string;
  role: string;
}

export default function ChatAdminPage() {
  const { lang, t, user } = useApp();
  const [convs, setConvs] = useState<ChatConversation[]>([]);
  const [staff, setStaff] = useState<StaffOption[]>([]);
  const [active, setActive] = useState<ChatConversation | null>(null);
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [text, setText] = useState('');
  const [uploading, setUploading] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);
  const hubRef = useRef<signalR.HubConnection | null>(null);
  const bottomRef = useRef<HTMLDivElement>(null);

  const loadConversations = useCallback(async () => {
    const res = await apiFetch<ChatConversation[]>('/api/chat/conversations');
    if (res.success && res.data) setConvs(res.data);
  }, []);

  useEffect(() => {
    loadConversations();
    apiFetch<StaffOption[]>('/api/chat/staff').then((r) => { if (r.success && r.data) setStaff(r.data); });

    const token = getToken();
    if (!token) return;
    const conn = new signalR.HubConnectionBuilder()
      .withUrl(`${API_BASE}/hubs/chat`, { accessTokenFactory: () => token })
      .withAutomaticReconnect()
      .build();

    conn.on('ReceiveMessage', (msg: ChatMessage) => {
      setMessages((prev) => (prev.some((m) => m.id === msg.id) ? prev : [...prev, msg]));
      bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
    });

    conn.on('ConversationUpdated', () => { loadConversations(); });

    conn.on('MessagesRead', (evt: { conversationId: string; readAt: string }) => {
      setMessages((prev) => prev.map((m) => (m.conversationId === evt.conversationId ? { ...m, isRead: true, readAt: evt.readAt } : m)));
    });

    conn.start().catch(() => {});
    hubRef.current = conn;
    return () => { conn.stop().catch(() => {}); };
  }, [loadConversations]);

  const selectConv = async (c: ChatConversation) => {
    setActive(c);
    const res = await apiFetch<ChatMessage[]>(`/api/chat/conversations/${c.id}/messages`);
    if (res.success && res.data) setMessages(res.data);
    await apiFetch(`/api/chat/conversations/${c.id}/read`, { method: 'POST' });
    if (hubRef.current?.state === signalR.HubConnectionState.Connected) {
      await hubRef.current.invoke('JoinConversation', c.id).catch(() => {});
    }
    loadConversations();
  };

  const sendMessage = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!active || !text.trim()) return;
    const content = text.trim();
    setText('');
    const res = await apiFetch<ChatMessage>('/api/chat/messages', {
      method: 'POST',
      body: JSON.stringify({ conversationId: active.id, content, messageType: 0 })
    });
    if (res.success && res.data) {
      setMessages((prev) => (prev.some((m) => m.id === res.data!.id) ? prev : [...prev, res.data!]));
      bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
    }
  };

  const assignStaff = async (staffId: string) => {
    if (!active) return;
    await apiFetch(`/api/chat/conversations/${active.id}/assign`, {
      method: 'PATCH',
      body: JSON.stringify({ staffId: staffId || null })
    });
    loadConversations();
  };

  const uploadAndSendImage = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file || !active) return;
    setUploading(true);
    try {
      const form = new FormData();
      form.append('file', file);
      const up = await apiFetch<{ url: string }>('/api/chat/upload-image', { method: 'POST', body: form });
      if (up.success && up.data?.url) {
        const res = await apiFetch<ChatMessage>('/api/chat/messages', {
          method: 'POST',
          body: JSON.stringify({ conversationId: active.id, content: '', messageType: 1, imageUrl: up.data.url })
        });
        if (res.success && res.data) {
          setMessages((prev) => (prev.some((m) => m.id === res.data!.id) ? prev : [...prev, res.data!]));
          bottomRef.current?.scrollIntoView({ behavior: 'smooth' });
        }
      }
    } finally {
      setUploading(false);
      if (fileRef.current) fileRef.current.value = '';
    }
  };

  return (
    <AdminShell>
      <div className="space-y-4">
        <h1 className="text-2xl font-extrabold">{t.chat}</h1>
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-4 h-[70vh]">
          <div className="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 overflow-y-auto">
            {convs.length === 0 ? (
              <div className="p-6 text-sm text-slate-400">{t.noData}</div>
            ) : (
              convs.map((c) => (
                <button
                  key={c.id}
                  onClick={() => selectConv(c)}
                  className={`w-full text-start p-4 border-b border-slate-100 dark:border-slate-800 hover:bg-slate-50 dark:hover:bg-slate-800/50 transition ${
                    active?.id === c.id ? 'bg-blue-50 dark:bg-blue-950/40' : ''
                  }`}
                >
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-bold text-sm truncate">{c.customerName}</span>
                    {c.unreadByStaffCount > 0 && (
                      <span className="px-2 py-0.5 rounded-full bg-rose-600 text-white text-[10px] font-bold">{c.unreadByStaffCount}</span>
                    )}
                  </div>
                  {c.carTitle && <div className="text-xs text-blue-600 dark:text-blue-400 truncate mt-0.5">{c.carTitle}</div>}
                  <div className="text-xs text-slate-500 truncate mt-1">{c.lastMessagePreview || '—'}</div>
                </button>
              ))
            )}
          </div>

          <div className="lg:col-span-2 bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 flex flex-col overflow-hidden">
            {!active ? (
              <div className="flex-1 flex items-center justify-center text-slate-400 text-sm">
                {lang === 'ar' ? 'اختر محادثة للبدء' : 'Select a conversation'}
              </div>
            ) : (
              <>
                <div className="p-4 border-b border-slate-200 dark:border-slate-800 flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <div className="font-bold text-sm">{active.customerName}</div>
                    <div className="text-xs text-slate-500">{active.carTitle || active.customerEmail}</div>
                  </div>
                  <div className="flex items-center gap-2 text-xs">
                    <UserCheck className="h-4 w-4 text-slate-400" />
                    <select
                      defaultValue={active.assignedStaffId || ''}
                      onChange={(e) => assignStaff(e.target.value)}
                      className="p-1.5 rounded-lg border dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                    >
                      <option value="">{lang === 'ar' ? 'غير معيّن' : 'Unassigned'}</option>
                      {staff.map((s) => <option key={s.id} value={s.id}>{s.fullName}</option>)}
                    </select>
                  </div>
                </div>

                <div className="flex-1 overflow-y-auto p-4 space-y-3">
                  {messages.map((m) => {
                    const isMine = m.senderId === user?.id || m.senderRole !== 'Customer';
                    return (
                      <div key={m.id} className={`flex ${isMine ? 'justify-end' : 'justify-start'}`}>
                        <div className={`max-w-[75%] rounded-2xl px-4 py-2.5 text-sm ${
                          isMine ? 'bg-blue-600 text-white' : 'bg-slate-100 dark:bg-slate-800 text-slate-900 dark:text-slate-100'
                        }`}>
                          {m.imageUrl && <img src={m.imageUrl} alt="attachment" className="max-h-48 rounded-lg mb-2" />}
                          {m.content && <p className="whitespace-pre-wrap">{m.content}</p>}
                          <div className={`flex items-center gap-1 mt-1 text-[10px] ${isMine ? 'text-blue-100 justify-end' : 'text-slate-400'}`}>
                            <span>{new Date(m.createdAt).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}</span>
                            {isMine && m.isRead && <CheckCheck className="h-3 w-3" />}
                          </div>
                        </div>
                      </div>
                    );
                  })}
                  <div ref={bottomRef} />
                </div>

                <form onSubmit={sendMessage} className="p-3 border-t border-slate-200 dark:border-slate-800 flex gap-2 items-center">
                  <input ref={fileRef} type="file" accept="image/jpeg,image/png,image/webp" className="hidden" onChange={uploadAndSendImage} />
                  <button
                    type="button"
                    disabled={uploading}
                    onClick={() => fileRef.current?.click()}
                    title={lang === 'ar' ? 'إرسال صورة' : 'Send image'}
                    className="p-2.5 rounded-xl border border-slate-300 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 disabled:opacity-50"
                  >
                    <ImagePlus className="h-4 w-4" />
                  </button>
                  <input
                    value={text}
                    onChange={(e) => setText(e.target.value)}
                    placeholder={lang === 'ar' ? 'اكتب ردك...' : 'Type your reply...'}
                    className="flex-1 px-4 py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-sm outline-none"
                  />
                  <button type="submit" className="px-4 py-2.5 rounded-xl bg-blue-600 hover:bg-blue-700 text-white font-bold flex items-center gap-1.5">
                    <Send className="h-4 w-4" />
                  </button>
                </form>
              </>
            )}
          </div>
        </div>
      </div>
    </AdminShell>
  );
}
