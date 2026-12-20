import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../chat/presentation/cubit/chat_cubit.dart';
import '../../data/requests_repository.dart';
import '../cubit/requests_cubit.dart';

class MyRequestsPage extends StatefulWidget {
  const MyRequestsPage({super.key});
  @override
  State<MyRequestsPage> createState() => _MyRequestsPageState();
}

class _MyRequestsPageState extends State<MyRequestsPage> {
  @override
  void initState() {
    super.initState();
    if (context.read<AuthCubit>().state.isAuthenticated) {
      context.read<RequestsCubit>().loadMine();
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'new':
        return Colors.blueAccent;
      case 'in_review':
      case 'vehicle_confirmed':
        return Colors.amber.shade700;
      case 'quoted':
        return Colors.purpleAccent;
      case 'customer_approved':
      case 'purchase_confirmed':
        return Colors.teal;
      case 'shipped_from_korea':
      case 'customs_clearance':
      case 'arrived_in_saudi':
        return Colors.indigoAccent;
      case 'delivered':
        return AppTheme.primaryEmerald;
      case 'cancelled':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  int _stageProgressIndex(String status) {
    final lower = status.toLowerCase();
    for (int i = 0; i < AppL10n.saudiOrderStages.length; i++) {
      if (AppL10n.saudiOrderStages[i].$1 == lower) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final auth = context.watch<AuthCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navRequests)),
      body: !auth.isAuthenticated
          ? EmptyStateView(
              icon: Icons.local_shipping_outlined,
              title: l10n.loginRequired,
              actionLabel: l10n.login,
              onAction: () => context.push('/login'),
            )
          : BlocBuilder<RequestsCubit, RequestsState>(
              builder: (context, state) {
                if (state.loading && state.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.items.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.local_shipping_outlined,
                    title: l10n.emptyRequests,
                    actionLabel: l10n.viewAll,
                    onAction: () => context.go('/cars'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => context.read<RequestsCubit>().loadMine(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
                    itemCount: state.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) {
                      final r = state.items[i];
                      final color = _statusColor(r.statusName);
                      final progressIdx = _stageProgressIndex(r.statusName);
                      final progress = r.statusName == 'cancelled'
                          ? 0.0
                          : ((progressIdx + 1) / 10.0).clamp(0.1, 1.0);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      r.carTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      l10n.statusLabel(r.statusName),
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '🇸🇦 ${r.deliveryCity} • #${r.externalCarId} • ${r.createdAt.split('T').first}',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 7,
                                  color: color,
                                  backgroundColor: color.withValues(alpha: 0.12),
                                ),
                              ),
                              if (r.quotedPriceSar != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  '${isAr ? "عرض السعر الرسمي الشامل:" : "Official Landed Quote:"} '
                                  '${PriceFormatter.formatSar(r.quotedPriceSar, isAr: isAr)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: AppTheme.primaryEmerald,
                                  ),
                                ),
                              ] else if (r.estimatedLandedSar != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '${isAr ? "التقدير الأولي:" : "Initial Estimate:"} '
                                  '~${PriceFormatter.formatSar(r.estimatedLandedSar, isAr: isAr)}',
                                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade500),
                                ),
                              ],

                              if (r.statusName == 'quoted') ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: state.submitting
                                        ? null
                                        : () async {
                                            final err = await context
                                                .read<RequestsCubit>()
                                                .approveOrderQuote(r.id);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    err ??
                                                        (isAr
                                                            ? 'تمت الموافقة على عرض السعر!'
                                                            : 'Official quote approved!'),
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                    icon: const Icon(Icons.verified_rounded, size: 18),
                                    label: Text(
                                      isAr
                                          ? 'الموافقة على عرض السعر والمتابعة للشراء'
                                          : 'Approve Official Quote & Proceed',
                                    ),
                                  ),
                                ),
                              ],

                              if (r.trackingEvents.isNotEmpty) ...[
                                const Divider(height: 22),
                                ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  title: Text(
                                    isAr
                                        ? 'سجل تتبع الاستيراد والشحن (${r.trackingEvents.length} تحديثات)'
                                        : 'Import Tracking Timeline (${r.trackingEvents.length} updates)',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  children: r.trackingEvents
                                      .map((ev) => _timelineTile(context, ev, l10n))
                                      .toList(),
                                ),
                              ],

                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.support_agent_rounded, size: 18),
                                    label: Text(l10n.chatSupport),
                                    onPressed: () async {
                                      final conv = await context
                                          .read<ChatCubit>()
                                          .createOrOpenForCar(
                                            carRequestId: r.id,
                                            externalCarId: r.externalCarId,
                                            carTitle: r.carTitle,
                                          );
                                      if (conv != null && context.mounted) {
                                        context.push(
                                          '/chat/${conv.id}?title=${Uri.encodeComponent(r.carTitle)}',
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }

  Widget _timelineTile(
    BuildContext context,
    OrderTimelineEvent ev,
    AppL10n l10n,
  ) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.check_circle_rounded, color: AppTheme.primaryEmerald, size: 18),
      title: Text(
        '${l10n.statusLabel(ev.stage)} — ${ev.updatedByName}',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
      subtitle: Text(ev.note, style: const TextStyle(fontSize: 12)),
      trailing: ev.documentUrl != null && ev.documentUrl!.isNotEmpty
          ? IconButton(
              tooltip: ev.documentTitle ?? 'Document',
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              onPressed: () => launchUrl(
                Uri.parse(ev.documentUrl!),
                mode: LaunchMode.externalApplication,
              ),
            )
          : Text(
              ev.createdAt.split('T').first,
              style: const TextStyle(fontSize: 10.5, color: Colors.grey),
            ),
    );
  }
}
