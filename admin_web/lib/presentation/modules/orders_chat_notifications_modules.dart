import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/admin_strings.dart';
import '../../data/repositories/admin_supabase_repository.dart';
import '../../domain/models/admin_models.dart';

// =============================================================================
// MODULE 8 & 9: ORDERS & 10-STAGE SAUDI IMPORT TRACKING
// =============================================================================
class OrdersAndTrackingModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final AdminUserProfile currentAdmin;

  const OrdersAndTrackingModule({
    super.key,
    required this.repo,
    required this.s,
    required this.currentAdmin,
  });

  @override
  State<OrdersAndTrackingModule> createState() => _OrdersAndTrackingModuleState();
}

class _OrdersAndTrackingModuleState extends State<OrdersAndTrackingModule> {
  String _statusFilter = '';
  List<OrderRecord> _orders = const [];
  OrderRecord? _selected;
  List<OrderTrackingStep> _timeline = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await widget.repo.fetchOrders(
        statusFilter: _statusFilter.isEmpty ? null : _statusFilter,
      );
      if (!mounted) return;
      setState(() {
        _orders = list;
        if (_selected != null) {
          _selected = list.where((o) => o.id == _selected!.id).firstOrNull;
        }
        _selected ??= list.firstOrNull;
      });
      if (_selected != null) {
        final steps = await widget.repo.fetchOrderTimeline(_selected!.id);
        if (mounted) setState(() => _timeline = steps);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectOrder(OrderRecord o) async {
    setState(() => _selected = o);
    final steps = await widget.repo.fetchOrderTimeline(o.id);
    if (mounted) setState(() => _timeline = steps);
  }

  Future<void> _openStageUpdater(OrderRecord order) async {
    final s = widget.s;
    String stage = order.status;
    final quoteCtrl = TextEditingController(
      text: order.quotedPriceSar != null ? order.quotedPriceSar!.toStringAsFixed(0) : '',
    );
    final noteCtrl = TextEditingController();
    final docTitleCtrl = TextEditingController();
    String? docUrl;
    bool uploadingDoc = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return AlertDialog(
              title: Text(s.t('تحديث مرحلة الاستيراد والشحن (10 مراحل)', 'Advance 10-Stage Import Tracking')),
              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: stage,
                      decoration: InputDecoration(labelText: s.t('المرحلة الحالية', 'Import Stage')),
                      items: AdminStrings.orderStages
                          .map(
                            (st) => DropdownMenuItem(
                              value: st.$1,
                              child: Text(s.isAr ? st.$2 : st.$3),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setModal(() => stage = v ?? order.status),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: quoteCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.t('عرض السعر الرسمي الشامل (ر.س)', 'Official Quoted Landed Price (SAR)'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: s.t('ملاحظات للعميل (تصل في إشعار FCM فوري)', 'Customer Note (sent via FCM push)'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: docTitleCtrl,
                            decoration: InputDecoration(
                              labelText: s.t('عنوان المستند (بوليصة شحن / فحص / جمارك)', 'Document Title (B/L, Inspection)'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: uploadingDoc
                              ? null
                              : () async {
                                  final picked = await FilePicker.platform.pickFiles(withData: true);
                                  if (picked == null || picked.files.single.bytes == null) return;
                                  setModal(() => uploadingDoc = true);
                                  try {
                                    final f = picked.files.single;
                                    final ext = (f.extension ?? 'pdf').toLowerCase();
                                    final mime = ext == 'pdf'
                                        ? 'application/pdf'
                                        : ext == 'png'
                                            ? 'image/png'
                                            : 'image/jpeg';
                                    docUrl = await widget.repo.uploadStorageFile(
                                      bucket: 'order-documents',
                                      fileName: f.name,
                                      bytes: f.bytes!,
                                      contentType: mime,
                                    );
                                    if (docTitleCtrl.text.trim().isEmpty) {
                                      docTitleCtrl.text = f.name;
                                    }
                                  } finally {
                                    setModal(() => uploadingDoc = false);
                                  }
                                },
                          icon: const Icon(Icons.attach_file),
                          label: Text(docUrl == null ? s.t('إرفاق', 'Attach') : s.t('تم الإرفاق ✓', 'Attached ✓')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(s.t('إلغاء', 'Cancel')),
                ),
                FilledButton(
                  onPressed: () async {
                    final stTuple = AdminStrings.orderStages.firstWhere(
                      (e) => e.$1 == stage,
                      orElse: () => (stage, stage, stage),
                    );
                    await widget.repo.advanceOrderStage(
                      order: order,
                      newStage: stage,
                      note: noteCtrl.text.trim().isEmpty ? stTuple.$2 : noteCtrl.text.trim(),
                      quotedPriceSar: double.tryParse(quoteCtrl.text.trim()),
                      documentTitle: docTitleCtrl.text.trim(),
                      documentUrl: docUrl,
                      staffName: widget.currentAdmin.fullName.isEmpty
                          ? 'فريق كوريانا'
                          : widget.currentAdmin.fullName,
                      stageLabelAr: stTuple.$2,
                      stageLabelEn: stTuple.$3,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: Text(s.t('حفظ وإرسال إشعار للعميل', 'Save & Notify Customer')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final fmt = NumberFormat('#,##0');
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                selected: _statusFilter.isEmpty,
                label: Text(s.t('جميع الطلبات', 'All Orders')),
                onSelected: (_) {
                  setState(() => _statusFilter = '');
                  _load();
                },
              ),
              for (final st in AdminStrings.orderStages)
                ChoiceChip(
                  selected: _statusFilter == st.$1,
                  label: Text(s.isAr ? st.$2 : st.$3),
                  onSelected: (_) {
                    setState(() => _statusFilter = st.$1);
                    _load();
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Card(
                          child: _orders.isEmpty
                              ? Center(child: Text(s.t('لا توجد طلبات مطابقة.', 'No matching orders.')))
                              : ListView.separated(
                                  itemCount: _orders.length,
                                  separatorBuilder: (_, _) => const Divider(height: 1),
                                  itemBuilder: (context, i) {
                                    final o = _orders[i];
                                    final selected = _selected?.id == o.id;
                                    return ListTile(
                                      selected: selected,
                                      title: Text(
                                        o.carTitle,
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: Text(
                                        '${s.stageLabel(o.status)} • ${o.deliveryCity} • ${o.customerPhone ?? '-'}',
                                      ),
                                      trailing: Text(
                                        o.quotedPriceSar != null
                                            ? '${fmt.format(o.quotedPriceSar)} ر.س'
                                            : o.estimatedLandedSar != null
                                                ? '~${fmt.format(o.estimatedLandedSar)} ر.س'
                                                : '-',
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      onTap: () => _selectOrder(o),
                                    );
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 6,
                        child: Card(
                          child: _selected == null
                              ? Center(child: Text(s.t('اختر طلباً لعرض مسار التتبع', 'Select an order')))
                              : Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _selected!.carTitle,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleLarge
                                                      ?.copyWith(fontWeight: FontWeight.w800),
                                                ),
                                                Text(
                                                  '#${_selected!.externalCarId} • ${_selected!.deliveryCity} • ${_selected!.customerPhone ?? ''}',
                                                ),
                                              ],
                                            ),
                                          ),
                                          FilledButton.icon(
                                            onPressed: () => _openStageUpdater(_selected!),
                                            icon: const Icon(Icons.edit_road_rounded),
                                            label: Text(s.t('تحديث المرحلة', 'Update Stage')),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 24),
                                      Text(
                                        s.t('سجل مراحل الاستيراد والشحن (حقيقي من قاعدة البيانات):', 'Verified Import Tracking Timeline:'),
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 12),
                                      Expanded(
                                        child: ListView.builder(
                                          itemCount: _timeline.length,
                                          itemBuilder: (context, idx) {
                                            final ev = _timeline[idx];
                                            return ListTile(
                                              leading: const Icon(Icons.check_circle, color: Color(0xFF00B894)),
                                              title: Text(
                                                '${s.stageLabel(ev.stage)} — ${ev.updatedByName}',
                                                style: const TextStyle(fontWeight: FontWeight.w700),
                                              ),
                                              subtitle: Text(ev.note),
                                              trailing: ev.documentUrl != null
                                                  ? IconButton(
                                                      tooltip: ev.documentTitle ?? 'Document',
                                                      icon: const Icon(Icons.picture_as_pdf_outlined),
                                                      onPressed: () => launchUrl(Uri.parse(ev.documentUrl!)),
                                                    )
                                                  : Text(
                                                      DateFormat('yyyy-MM-dd HH:mm').format(ev.createdAt.toLocal()),
                                                      style: Theme.of(context).textTheme.bodySmall,
                                                    ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// MODULE 10: CUSTOMER REALTIME CHAT (Supabase Realtime + Storage Attachments)
// =============================================================================
class CustomerChatModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;
  final AdminUserProfile currentAdmin;

  const CustomerChatModule({
    super.key,
    required this.repo,
    required this.s,
    required this.currentAdmin,
  });

  @override
  State<CustomerChatModule> createState() => _CustomerChatModuleState();
}

class _CustomerChatModuleState extends State<CustomerChatModule> {
  List<Map<String, dynamic>> _threads = const [];
  Map<String, dynamic>? _activeThread;
  final _msgCtrl = TextEditingController();
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadThreads();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadThreads() async {
    setState(() => _loading = true);
    try {
      final list = await widget.repo.fetchConversations();
      if (!mounted) return;
      setState(() {
        _threads = list;
        _activeThread ??= list.firstOrNull;
        _loading = false;
      });
      if (_activeThread != null) {
        widget.repo.markConversationRead(_activeThread!['id'].toString());
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendMessage({String? imageUrl}) async {
    final thread = _activeThread;
    if (thread == null) return;
    if (_msgCtrl.text.trim().isEmpty && imageUrl == null) return;

    setState(() => _sending = true);
    try {
      final text = _msgCtrl.text;
      _msgCtrl.clear();
      await widget.repo.sendStaffChatMessage(
        conversationId: thread['id'].toString(),
        customerId: thread['customer_id'].toString(),
        senderRole: widget.currentAdmin.role,
        content: text,
        imageUrl: imageUrl,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      s.t('محادثات العملاء الفورية', 'Customer Realtime Conversations'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _loadThreads,
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _threads.isEmpty
                        ? Center(child: Text(s.t('لا توجد محادثات بعد.', 'No conversations yet.')))
                        : ListView.separated(
                            itemCount: _threads.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, idx) {
                              final th = _threads[idx];
                              final unread = int.tryParse((th['unread_by_staff_count'] ?? '0').toString()) ?? 0;
                              return ListTile(
                                selected: _activeThread?['id'] == th['id'],
                                title: Text((th['car_title'] ?? s.t('استفسار عام', 'General Inquiry')).toString()),
                                subtitle: Text(
                                  (th['last_message_preview'] ?? '').toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: unread > 0
                                    ? Badge(label: Text('$unread'))
                                    : null,
                                onTap: () {
                                  setState(() => _activeThread = th);
                                  widget.repo.markConversationRead(th['id'].toString());
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 7,
            child: Card(
              child: _activeThread == null
                  ? Center(child: Text(s.t('اختر محادثة للرد على العميل', 'Select a conversation')))
                  : Column(
                      children: [
                        ListTile(
                          title: Text(
                            (_activeThread!['car_title'] ?? s.t('محادثة عميل', 'Customer Thread')).toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          trailing: OutlinedButton.icon(
                            onPressed: () async {
                              await widget.repo.assignConversationToSelf(_activeThread!['id'].toString());
                              _loadThreads();
                            },
                            icon: const Icon(Icons.assignment_ind_outlined, size: 18),
                            label: Text(s.t('إسناد لي', 'Assign to me')),
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: StreamBuilder<List<Map<String, dynamic>>>(
                            stream: widget.repo.watchMessages(_activeThread!['id'].toString()),
                            builder: (context, snap) {
                              final msgs = snap.data ?? const [];
                              return ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: msgs.length,
                                itemBuilder: (context, i) {
                                  final m = msgs[i];
                                  final isStaff = m['sender_role'] != 'customer';
                                  final img = m['image_url']?.toString();
                                  return Align(
                                    alignment: isStaff
                                        ? AlignmentDirectional.centerEnd
                                        : AlignmentDirectional.centerStart,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(vertical: 4),
                                      padding: const EdgeInsets.all(12),
                                      constraints: const BoxConstraints(maxWidth: 420),
                                      decoration: BoxDecoration(
                                        color: isStaff
                                            ? const Color(0xFF00B894).withValues(alpha: 0.2)
                                            : Theme.of(context).colorScheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (img != null && img.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 8),
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: Image.network(img, height: 160, fit: BoxFit.cover),
                                              ),
                                            ),
                                          if ((m['content'] ?? '').toString().isNotEmpty)
                                            Text(m['content'].toString()),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: s.t('إرسال صورة', 'Upload Image'),
                                icon: const Icon(Icons.image_outlined),
                                onPressed: _sending
                                    ? null
                                    : () async {
                                        final picked = await FilePicker.platform.pickFiles(
                                          type: FileType.image,
                                          withData: true,
                                        );
                                        if (picked == null || picked.files.single.bytes == null) return;
                                        final f = picked.files.single;
                                        final url = await widget.repo.uploadStorageFile(
                                          bucket: 'chat-attachments',
                                          fileName: f.name,
                                          bytes: f.bytes!,
                                          contentType: 'image/jpeg',
                                        );
                                        await _sendMessage(imageUrl: url);
                                      },
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _msgCtrl,
                                  onSubmitted: (_) => _sendMessage(),
                                  decoration: InputDecoration(
                                    hintText: s.t('اكتب ردك للعميل...', 'Type a message...'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: _sending ? null : () => _sendMessage(),
                                icon: const Icon(Icons.send_rounded),
                                label: Text(s.t('إرسال', 'Send')),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// MODULE 11: PUSH NOTIFICATIONS (FCM HTTP v1 Broadcast & Logs)
// =============================================================================
class PushNotificationsModule extends StatefulWidget {
  final AdminSupabaseRepository repo;
  final AdminStrings s;

  const PushNotificationsModule({super.key, required this.repo, required this.s});

  @override
  State<PushNotificationsModule> createState() => _PushNotificationsModuleState();
}

class _PushNotificationsModuleState extends State<PushNotificationsModule> {
  final _titleAr = TextEditingController();
  final _titleEn = TextEditingController();
  final _bodyAr = TextEditingController();
  final _bodyEn = TextEditingController();
  int _tokens = 0;
  int _optedIn = 0;
  List<Map<String, dynamic>> _recent = const [];
  bool _loading = true;
  bool _sending = false;
  String? _statusBanner;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleAr.dispose();
    _titleEn.dispose();
    _bodyAr.dispose();
    _bodyEn.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final st = await widget.repo.fetchNotificationStats();
      if (mounted) {
        setState(() {
          _tokens = st['registeredTokens'] as int? ?? 0;
          _optedIn = st['optedInPromotions'] as int? ?? 0;
          _recent = st['recentNotifications'] as List<Map<String, dynamic>>? ?? const [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            Chip(label: Text('${s.t('أجهزة Android/iOS المسجلة لـ FCM:', 'Registered FCM Devices:')} $_tokens')),
            Chip(label: Text('${s.t('المشتركون في العروض الترويجية (Opt-in):', 'Opted-in Promotion Users:')} $_optedIn')),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t(
                    'إرسال عرض ترويجي عبر Firebase Cloud Messaging (للمشتركين فقط)',
                    'Send FCM Promotion Broadcast (Opted-in Users Only)',
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (_statusBanner != null) ...[
                  Text(_statusBanner!, style: const TextStyle(color: Color(0xFF00B894), fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _titleAr,
                        decoration: InputDecoration(labelText: s.t('العنوان بالعربية', 'Arabic Title')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _titleEn,
                        decoration: InputDecoration(labelText: s.t('العنوان بالإنجليزية', 'English Title')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bodyAr,
                        maxLines: 2,
                        decoration: InputDecoration(labelText: s.t('نص الإشعار بالعربية', 'Arabic Body')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _bodyEn,
                        maxLines: 2,
                        decoration: InputDecoration(labelText: s.t('نص الإشعار بالإنجليزية', 'English Body')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _sending
                      ? null
                      : () async {
                          if (_titleAr.text.trim().isEmpty || _bodyAr.text.trim().isEmpty) return;
                          setState(() => _sending = true);
                          try {
                            final res = await widget.repo.broadcastPromotion(
                              titleAr: _titleAr.text.trim(),
                              titleEn: _titleEn.text.trim().isEmpty
                                  ? _titleAr.text.trim()
                                  : _titleEn.text.trim(),
                              bodyAr: _bodyAr.text.trim(),
                              bodyEn: _bodyEn.text.trim().isEmpty
                                  ? _bodyAr.text.trim()
                                  : _bodyEn.text.trim(),
                            );
                            setState(() {
                              _statusBanner =
                                  'Dispatched to ${res['optedInRecipients']} opted-in users (FCM HTTP v1 delivered: ${res['fcmDeliveredCount']}).';
                            });
                            _load();
                          } finally {
                            if (mounted) setState(() => _sending = false);
                          }
                        },
                  icon: const Icon(Icons.campaign_rounded),
                  label: Text(s.t('إرسال الإشعار الفوري', 'Dispatch Push Broadcast')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (!_loading)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('سجل الإشعارات المرسلة وحالة توصيل FCM', 'Notification Delivery Log'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  ..._recent.map(
                    (n) => ListTile(
                      dense: true,
                      leading: Icon(
                        n['fcm_delivered'] == true
                            ? Icons.cloud_done_rounded
                            : Icons.inbox_outlined,
                        color: n['fcm_delivered'] == true ? const Color(0xFF00B894) : null,
                      ),
                      title: Text('[${n['category']}] ${n['title_ar']}'),
                      subtitle: Text(n['body_ar'].toString()),
                      trailing: Text(
                        n['fcm_delivered'] == true ? 'FCM Delivered' : 'In-App Inbox',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
