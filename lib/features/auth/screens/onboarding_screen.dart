import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';

import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/primary_button.dart';
import '../widgets/app_logo.dart';
import '../widgets/page_dots.dart';

class _Page {
  final String title, body;
  final String image, chip;
  const _Page(this.title, this.body, this.image, this.chip);
}

const _pages = [
  _Page(
    S.onb1Title,
    S.onb1Body,
    'assets/images/onboarding_1.png',
    'assets/images/onboarding_chip_1.png',
  ),
  _Page(
    S.onb2Title,
    S.onb2Body,
    'assets/images/onboarding_2.png',
    'assets/images/onboarding_chip_2.png',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  void _onPrimary() {
    if (_isLast) {
      context.go(Routes.login);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            children: [
              Row(
                children: [
                  const AppLogo(size: 28),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.appName,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        S.tagline,
                        style: t.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final p = _pages[i];
                    return Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          child: Image.asset(
                            p.image,
                            height: 260,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Image.asset(
                          p.chip,
                          width: double.infinity,
                          fit: BoxFit.fitWidth,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          style: t.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          p.body,
                          textAlign: TextAlign.center,
                          style: t.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.7,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              PageDots(count: _pages.length, index: _index),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: _isLast ? S.startNow : S.next,
                onPressed: _onPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
