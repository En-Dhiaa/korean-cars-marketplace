import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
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
    context.read<RequestsCubit>().loadMine();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final waNumber = context.watch<SettingsCubit>().state.publicConfig.whatsAppNumber;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navRequests)),
      body: BlocBuilder<RequestsCubit, RequestsState>(
        builder: (context, state) {
          if (state.loading && state.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.items.isEmpty) {
            return EmptyStateView(
              icon: Icons.local_shipping_outlined,
              title: l10n.emptyRequests,
              subtitle: isAr
                  ? 'يمكنك حفظ طلبات الاستيراد محلياً على جهازك وإرسالها مباشرة عبر واتساب.'
                  : 'Save import requests locally on your device and send them via WhatsApp.',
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
                final digits = waNumber.replaceAll(RegExp(r'\D'), '');
                final msg =
                    'السلام عليكم، أتابع طلب استيراد السيارة:\n'
                    '${r.carTitle} (#${r.externalCarId})\n'
                    'المدينة: ${r.deliveryCity}\n'
                    'السعر التقديري: ${PriceFormatter.formatSar(r.estimatedLandedSar ?? r.priceSar, isAr: false)}';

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
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(l10n.statusLabel(r.statusName)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '🇸🇦 ${r.deliveryCity} • #${r.externalCarId} • ${r.createdAt.split('T').first}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                        if (r.estimatedLandedSar != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            '${isAr ? "التكلفة التقديرية واصل السعودية:" : "Est. Landed SA:"} '
                            '${PriceFormatter.formatSar(r.estimatedLandedSar, isAr: isAr)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryEmerald,
                            ),
                          ),
                        ],
                        if (r.customerNote != null && r.customerNote!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(r.customerNote!, style: const TextStyle(fontSize: 12.5)),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              icon: const Icon(Icons.open_in_new_rounded, size: 17),
                              label: Text(isAr ? 'التفاصيل' : 'Details'),
                              onPressed: () => context.push('/car/${r.externalCarId}'),
                            ),
                            if (digits.isNotEmpty)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.chat_rounded, size: 17),
                                label: Text(l10n.whatsapp),
                                onPressed: () => launchUrl(
                                  Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(msg)}'),
                                  mode: LaunchMode.externalApplication,
                                ),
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
}
