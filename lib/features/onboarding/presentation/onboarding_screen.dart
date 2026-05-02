import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/services/storage_service.dart';
import '../../../shared/widgets/primary_button.dart';
import 'onboarding_data.dart';
import 'widgets/onboarding_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int currentPage = 0;

  void nextPage() {
    if (currentPage == onboardingPages.length - 1) return;

    _controller.nextPage(
      duration: 400.ms,
      curve: Curves.easeInOut,
    );
  }

  void prevPage() {
    if (currentPage == 0) return;

    _controller.previousPage(
      duration: 400.ms,
      curve: Curves.easeInOut,
    );
  }

  Future<void> finishOnboarding() async {
    await LocalStorage.setOnboardingSeen();
    if (!mounted) return;
    if (!LocalStorage.isUserAgreementAccepted()) {
      context.go('/agreement');
      return;
    }
    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final isLast = currentPage == onboardingPages.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        color: Colors.white,
       
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [

                  /// PAGE VIEW
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: onboardingPages.length,
                      onPageChanged: (index) {
                        setState(() => currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        final page = onboardingPages[index];

                        return OnboardingPage(
                          title: page.title,
                          description: page.description,
                          image: page.image,
                        )
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: 0.2);
                      },
                    ),
                  ),

                  /// INDICATOR
                  SmoothPageIndicator(
                    controller: _controller,
                    count: onboardingPages.length,
                    effect: const ExpandingDotsEffect(
                      dotHeight: 8,
                      dotWidth: 8,
                      activeDotColor: Colors.black,
                      dotColor: Colors.black26,
                    ),
                  ),

                  const SizedBox(height: 25),

                  /// BUTTONS (YOUR EXACT LAYOUT)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: isLast
                        ? PrimaryButton(
                            text: "Get Started ",
                            isFull: true,
                            onPressed: finishOnboarding,
                          ).animate().scale()
                        : Row(
                            children: [

                              /// LEFT → SKIP
                              GestureDetector(
                                onTap: finishOnboarding,
                                child: const Text(
                                  "Skip",
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),

                              const Spacer(),

                              /// CENTER → PREVIOUS
                              if (currentPage > 0)
                                PrimaryButton(
                                  text: "Previous",
                                  onPressed: prevPage,
                                ),

                              const SizedBox(width: 10),

                              /// RIGHT → NEXT
                              PrimaryButton(
                                text: "Next →",
                                onPressed: nextPage,
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
