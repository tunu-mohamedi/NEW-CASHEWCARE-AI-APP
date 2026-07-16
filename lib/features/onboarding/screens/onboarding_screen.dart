import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _PageData(
      icon: Icons.camera_alt_rounded,
      color: Color(0xFFC8780A),
      titleKey: 'onboarding_page1_title',
      descKey: 'onboarding_page1_desc',
      useLogo: true,
    ),
    _PageData(
      icon: Icons.biotech_rounded,
      color: Color(0xFF1565C0),
      titleKey: 'onboarding_page2_title',
      descKey: 'onboarding_page2_desc',
    ),
    _PageData(
      icon: Icons.agriculture_rounded,
      color: Color(0xFF6A1B9A),
      titleKey: 'onboarding_page3_title',
      descKey: 'onboarding_page3_desc',
    ),
  ];

  Future<void> _finish() async {
    await Hive.box<String>('prefs').put('onboarding_done', 'true');
    if (mounted) context.go('/');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => _OnboardingPage(data: _pages[i]),
          ),

          // Brand header (top-left logo)
          const Positioned(
            top: 44,
            left: 20,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Image(image: AssetImage('assets/icon/cashew_app_logo.png'), fit: BoxFit.contain),
            ),
          ),

          // Skip button
          Positioned(
            top: 48,
            right: 20,
            child: TextButton(
              onPressed: _finish,
              child: Text(
                'onboarding_skip'.tr(),
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Progress dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? _pages[_page].color
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  // Primary action button
                  GestureDetector(
                    onTap: isLast
                        ? _finish
                        : () => _controller.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            ),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _pages[_page].color,
                            _pages[_page].color.withValues(alpha: 0.75),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _pages[_page].color.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLast
                                ? 'onboarding_get_started'.tr()
                                : 'onboarding_next'.tr(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
                      ),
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

class _OnboardingPage extends StatelessWidget {
  final _PageData data;
  const _OnboardingPage({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 80, 32, 200),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Page 1 shows the full app logo; pages 2/3 use icon circles
          if (data.useLogo)
            Image.asset('assets/icon/cashew_app_logo.png', width: 160, height: 160, fit: BoxFit.contain)
          else
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: data.color.withValues(alpha: 0.25),
                  width: 2,
                ),
              ),
              child: Icon(data.icon, size: 72, color: data.color),
            ),
          const SizedBox(height: 48),
          Text(
            data.titleKey.tr(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            data.descKey.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade600,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _PageData {
  final IconData icon;
  final Color color;
  final String titleKey;
  final String descKey;
  final bool useLogo;

  const _PageData({
    required this.icon,
    required this.color,
    required this.titleKey,
    required this.descKey,
    this.useLogo = false,
  });
}
