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
    image: 'assets/images/onboarding_1.png',
    ),
    (
    title: 'Smart checks,\nthat work offline.',
    description:
    'Check your CV with a practical ATS checklist. No account or subscription needed.',
    image: 'assets/images/onboarding_2.png',
    ),
    (
    title: 'Ready to share,\nyour way.',
    description:
    'Preview your CV and export selectable-text PDF or editable Word documents.',
    image: 'assets/images/onboarding_3.png',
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
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: Image.asset(
                                slide.image,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                              color: AppColors.primaryText,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            slide.description,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.secondaryText),
                          ),
                        ],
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