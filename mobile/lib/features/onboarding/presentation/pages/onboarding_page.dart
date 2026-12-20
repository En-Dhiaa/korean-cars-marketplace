import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/koryana_logo.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await sl<SecureStorageService>().setOnboardingDone();
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final slides = [
      (
        Icons.public_rounded,
        l10n.isAr ? 'آلاف السيارات الكورية الحية بالريال السعودي' : 'Live Korean Cars Priced in SAR',
        l10n.isAr
            ? 'تصفّح إعلانات السوق الكوري الحقيقية مباشرة مع السعر بالريال السعودي وتقرير الفحص الفني الكوري.'
            : 'Browse verified Korean market vehicles with live Saudi Riyal conversion and Korean inspection reports.',
      ),
      (
        Icons.calculate_rounded,
        l10n.isAr ? 'حاسبة استيراد سعودية شاملة وشفافة' : 'Transparent Saudi Import Calculator',
        l10n.isAr
            ? 'اعرف التكلفة التقديرية الشاملة للشحن البحري والجمارك وضريبة القيمة المضافة 15% والتخليص ومطابقة SASO.'
            : 'Estimate sea freight, 5% customs duty, 15% Saudi VAT, port clearance, and SASO conformity upfront.',
      ),
      (
        Icons.local_shipping_rounded,
        l10n.isAr ? 'تتبع طلبك في 10 مراحل حتى مدينتك 🇸🇦' : '10-Stage Import Tracking to Your City 🇸🇦',
        l10n.isAr
            ? 'تابع سيارتك من الفحص والشراء في كوريا حتى الشحن والتخليص والتسليم في الرياض وجدة والدمام وكافة مدن المملكة.'
            : 'Track every milestone from Korea purchase and shipping to Saudi customs clearance and doorstep delivery.',
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const KoryanaLogo(size: 40),
                  TextButton(
                    onPressed: _finish,
                    child: Text(l10n.isAr ? 'تخطي' : 'Skip'),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryEmerald.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          slides[i].$1,
                          size: 74,
                          color: AppTheme.primaryEmerald,
                        ),
                      ),
                      const SizedBox(height: 34),
                      Text(
                        slides[i].$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        slides[i].$3,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  slides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: _index == i ? 28 : 8,
                    decoration: BoxDecoration(
                      color: _index == i ? AppTheme.primaryEmerald : Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_index < slides.length - 1) {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    } else {
                      _finish();
                    }
                  },
                  child: Text(
                    _index == slides.length - 1
                        ? (l10n.isAr ? 'ابدأ استكشاف كوريانا' : 'Explore Koryana')
                        : (l10n.isAr ? 'التالي' : 'Next'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
