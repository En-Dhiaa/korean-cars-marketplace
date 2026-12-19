import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../chat/presentation/cubit/chat_cubit.dart';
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
    switch (status) {
      case 'New':
        return Colors.blue;
      case 'InReview':
        return Colors.amber.shade700;
      case 'Contacted':
        return Colors.purple;
      case 'Quoted':
        return Colors.indigo;
      case 'Completed':
        return Colors.green;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final auth = context.watch<AuthCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navRequests)),
      body: !auth.isAuthenticated
          ? EmptyStateView(
              icon: Icons.receipt_long_outlined,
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
                    icon: Icons.receipt_long_outlined,
                    title: l10n.emptyRequests,
                    actionLabel: l10n.viewAll,
                    onAction: () => context.go('/cars'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => context.read<RequestsCubit>().loadMine(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final r = state.items[i];
                      final color = _statusColor(r.statusName);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(r.carTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                                    child: Text(l10n.statusLabel(r.statusName), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('${l10n.listingId}: #${r.externalCarId}  •  ${r.createdAt.split('T').first}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                              if (r.quotedPriceUsd != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '${l10n.isAr ? "عرض السعر:" : "Quote:"} \$${r.quotedPriceUsd!.round()}',
                                  style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.green),
                                ),
                              ],
                              if (r.adminNote != null && r.adminNote!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
                                  child: Text('${l10n.isAr ? "رد الإدارة:" : "Admin reply:"} ${r.adminNote}', style: const TextStyle(fontSize: 13)),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton.icon(
                                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                                  label: Text(l10n.chatSupport),
                                  onPressed: () async {
                                    final conv = await context.read<ChatCubit>().createOrOpenForCar(
                                          carRequestId: r.id,
                                          externalCarId: r.externalCarId,
                                          carTitle: r.carTitle,
                                        );
                                    if (conv != null && context.mounted) {
                                      context.push('/chat/${conv.id}?title=${Uri.encodeComponent(r.carTitle)}');
                                    }
                                  },
                                ),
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
}
