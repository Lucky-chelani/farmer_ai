import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  bool onLastPage = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView(
            controller: _controller,
            onPageChanged: (index) {
              setState(() {
                onLastPage = (index == 2);
              });
            },
            children: [
              _buildPage(
                color: AppTheme.backgroundColor,
                title: 'Smart Farming,\nSimplified',
                subtitle:
                    'Empowering Indian farmers with data-driven AI insights for better yields.',
                imagePath:
                    'assets/images/onboarding1.png', // Placeholder for now
              ),
              _buildPage(
                color: AppTheme.backgroundColor,
                title: 'Real-time Field\nInsights',
                subtitle:
                    'Monitor soil health, weather, and crop growth from your pocket.',
                imagePath: 'assets/images/onboarding2.png',
              ),
              _buildPage(
                color: AppTheme.backgroundColor,
                title: 'Your AI Farming\nCopilot',
                subtitle:
                    'Actionable reasoning and personalized advice for every stage of farming.',
                imagePath: 'assets/images/onboarding3.png',
              ),
            ],
          ),
          Container(
            alignment: const Alignment(0, 0.85),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Skip Button
                GestureDetector(
                  onTap: () {
                    _controller.jumpToPage(2);
                  },
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      color: AppTheme.subtitleColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                // Dot indicator
                SmoothPageIndicator(
                  controller: _controller,
                  count: 3,
                  effect: ExpandingDotsEffect(
                    activeDotColor: AppTheme.primaryGreen,
                    dotColor: AppTheme.secondaryGreen.withValues(alpha: 0.4),
                    dotHeight: 8,
                    dotWidth: 8,
                    expansionFactor: 4,
                  ),
                ),

                // Next or Get Started
                onLastPage
                    ? GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const DashboardScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Done',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : GestureDetector(
                        onTap: () {
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeIn,
                          );
                        },
                        child: Text(
                          'Next',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage({
    required Color color,
    required String title,
    required String subtitle,
    required String imagePath,
  }) {
    return Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Placeholder for images - Using a themed container for now
          Container(
            height: 300,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.secondaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(32),
            ),
            child: const Center(
              child: Icon(
                Icons.agriculture_rounded,
                size: 100,
                color: AppTheme.primaryGreen,
              ),
            ),
          ),
          const SizedBox(height: 64),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.lightTheme.textTheme.displayLarge?.copyWith(
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTheme.lightTheme.textTheme.bodyLarge?.copyWith(
              color: AppTheme.subtitleColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
