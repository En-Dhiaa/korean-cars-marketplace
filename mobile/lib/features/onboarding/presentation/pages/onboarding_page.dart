import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/theme/app_theme.dart';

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
      (Icons.public_rounded, l10n.isAr ? 'آلاف السيارات الكورية الحقيقية' : 'Live Korean Car Listings',
          l10n.isAr ? 'تصفّح إعلانات سوق كوريا الجنوبية المحدّثة مباشرة عبر مزود API معتمد.' : 'Browse used Korean cars synced through a verified REST API provider.'),
      (Icons.tune_rounded, l10n.isAr ? 'بحث ذكي وفلاتر متقدمة' : 'Powerful Search & Filters',
          l10n.isAr ? 'ابحث حسب الماركة، الموديل، سنة الصنع، الوقود، ناقل الحركة والسعر وقارن بين السيارات.' : 'Filter by brand, model, year, fuel, transmission, mileage, and price.'),
      (Icons.support_agent_rounded, l10n.isAr ? 'اطلب سيارتك وتواصل معنا فوراً' : 'Request & Chat Instantly',
          l10n.isAr ? 'أرسل طلب الاستيراد إلى اليمن أو تواصل مباشرة عبر واتساب أو المحادثة الداخلية.' : 'Submit import requests to Yemen or message our team via WhatsApp and live chat.'),
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: _finish, child: Text(l10n.isAr ? 'تخطي' : 'Skip')),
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
                          color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(slides[i].$1, size: 78, color: AppTheme.primaryBlue),
                      ),
                      const SizedBox(height: 36),
                      Text(slides[i].$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 12),
                      Text(slides[i].$3, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.6)),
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
                      color: _index == i ? AppTheme.primaryBlue : Colors.grey.shade300,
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
                      _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                    } else {
                      _finish();
                    }
                  },
                  child: Text(_index == slides.length - 1
                      ? (l10n.isAr ? 'ابدأ الآن' : 'Get Started')
                      : (l10n.isAr ? 'التالي' : 'Next')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
