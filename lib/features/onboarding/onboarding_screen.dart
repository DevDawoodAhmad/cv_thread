import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({this.onFinished, super.key});

  final VoidCallback? onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _slides = [
    (
    title: 'Your educational story,\nbeautifully written.',
    description:
    'Build a professional CV in minutes with clear, guided steps.',
    icon: Icons.description_outlined,
    ),
    (
    title: 'Smart checks,\nthat work offline.',
    description:
    'Check your CV with a practical ATS checklist. No account or subscription needed.',
    icon: Icons.auto_awesome_outlined,
    ),
    (
    title: 'Ready to share,\nyour way.',
    description:
    'Preview your CV and export selectable-text PDF or editable Word documents.',
    icon: Icons.ios_share_rounded,
    ),
  ];

  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openHome() {
    widget.onFinished?.call();
    Navigator.of(context).pushReplacementNamed('/home');
  }

  void _next() {
    if (_currentPage == _slides.length - 1) {
      _openHome();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.horizontalScreenInset,
          ),
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const ValueKey('onboarding_skip'),
                    onPressed: _openHome,
                    child: Text(
                      _currentPage == _slides.length - 1 ? '' : 'Skip',
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  key: const ValueKey('onboarding_page_view'),
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return AnimatedBuilder(
                      animation: _pageController,
                      builder: (context, child) {
                        final ready = _pageController.hasClients &&
                            _pageController.position.hasContentDimensions;
                        final page = ready
                            ? _pageController.page ?? index.toDouble()
                            : _currentPage.toDouble();
                        final away = (page - index).abs().clamp(0.0, 1.0);
                        return Opacity(
                          opacity: 1 - away,
                          child: Transform.scale(
                              scale: 1 - away * 0.08, child: child),
                        );
                      },
                      child: LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _SlideArtwork(index: index, icon: slide.icon),
                                const SizedBox(height: 36),
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.headlineSmall
                                      ?.copyWith(
                                    color: AppColors.primaryText,
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  slide.description,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                    color: AppColors.secondaryText,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < _slides.length; index++)
                    AnimatedContainer(
                      key: ValueKey('onboarding_dot_$index'),
                      duration: const Duration(milliseconds: 200),
                      width: _currentPage == index ? 20 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _currentPage == index
                            ? AppColors.primary
                            : AppColors.raisedSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const ValueKey('onboarding_next'),
                onPressed: _next,
                child: Text(
                  _currentPage == _slides.length - 1 ? 'Get started' : 'Next',
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideArtwork extends StatelessWidget {
  const _SlideArtwork({required this.index, required this.icon});

  final int index;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 176,
      height: 188,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.raisedSurface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: index == 0
          ? const _ResumePreviewArtwork()
          : DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: index == 1
                  ? const Color(0x33FF7A66)
                  : const Color(0x332DD4BF),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: index == 1 ? AppColors.aiAccent : AppColors.primary,
              size: 38,
            ),
          ),
        ),
      ),
    );
  }
}

class _ResumePreviewArtwork extends StatelessWidget {
  const _ResumePreviewArtwork();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.resumePage,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 54,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: 34,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < 5; index++) ...[
              Container(
                width: index.isEven ? 80 : 68,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF89918F),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 7),
            ],
            const Spacer(),
            Container(
              width: 76,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
