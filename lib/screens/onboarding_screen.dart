import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'auth/phone_auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<_OnboardPage> _pages = const [
    _OnboardPage(
      emoji: '🌱',
      title: 'Smart Farming,\nSimplified',
      titleHindi: 'स्मार्ट खेती, आसान बनाई',
      subtitle:
          'AI-powered advice tailored for your soil, weather, and crops — right from your pocket.',
      gradientColors: [Color(0xFF0D3B1F), Color(0xFF1B6B3A)],
      accentColor: Color(0xFF2ECC71),
    ),
    _OnboardPage(
      emoji: '🌦️',
      title: 'Real-time Weather\n& Soil Insights',
      titleHindi: 'मौसम और मिट्टी की जानकारी',
      subtitle:
          'Get live weather updates, soil type analysis, and irrigation recommendations for your exact location.',
      gradientColors: [Color(0xFF1A3A5C), Color(0xFF1565C0)],
      accentColor: Color(0xFF4FC3F7),
    ),
    _OnboardPage(
      emoji: '💰',
      title: 'Market Prices\n& Govt. Schemes',
      titleHindi: 'बाजार भाव और सरकारी योजनाएं',
      subtitle:
          'Track live mandi prices, check your PM Kisan eligibility, and plan for maximum profit.',
      gradientColors: [Color(0xFF4A2800), Color(0xFF8B4513)],
      accentColor: Color(0xFFF5A623),
    ),
  ];

  void _goToNext() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToAuth();
    }
  }

  void _navigateToAuth() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const PhoneAuthScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemCount: _pages.length,
            itemBuilder: (context, index) =>
                _OnboardPageView(page: _pages[index]),
          ),

          // Bottom overlay
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
              child: Column(
                children: [
                  // Page indicator
                  SmoothPageIndicator(
                    controller: _controller,
                    count: _pages.length,
                    effect: ExpandingDotsEffect(
                      activeDotColor: _pages[_currentPage].accentColor,
                      dotColor: Colors.white.withValues(alpha: 0.3),
                      dotHeight: 8,
                      dotWidth: 8,
                      expansionFactor: 4,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Action buttons
                  Row(
                    children: [
                      // Skip button
                      if (_currentPage < _pages.length - 1)
                        TextButton(
                          onPressed: _navigateToAuth,
                          child: Text(
                            'Skip',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      if (_currentPage < _pages.length - 1)
                        const Spacer(),

                      // Next / Get Started
                      _currentPage == _pages.length - 1
                          ? Expanded(
                              child: ElevatedButton(
                                onPressed: _navigateToAuth,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      _pages[_currentPage].accentColor,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(double.infinity, 56),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'शुरू करें — Get Started',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward_rounded),
                                  ],
                                ),
                              ),
                            )
                          : GestureDetector(
                              onTap: _goToNext,
                              child: Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: _pages[_currentPage].accentColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                    ],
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

class _OnboardPage {
  final String emoji;
  final String title;
  final String titleHindi;
  final String subtitle;
  final List<Color> gradientColors;
  final Color accentColor;

  const _OnboardPage({
    required this.emoji,
    required this.title,
    required this.titleHindi,
    required this.subtitle,
    required this.gradientColors,
    required this.accentColor,
  });
}

class _OnboardPageView extends StatelessWidget {
  final _OnboardPage page;
  const _OnboardPageView({required this.page});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: page.gradientColors,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 60, 32, 160),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji illustration
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Center(
                  child: Text(page.emoji, style: const TextStyle(fontSize: 52)),
                ),
              ),
              const SizedBox(height: 48),

              // Hindi subtitle
              Text(
                page.titleHindi,
                style: TextStyle(
                  color: page.accentColor.withValues(alpha: 0.9),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),

              // Main title
              Text(
                page.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 20),

              // Description
              Text(
                page.subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 16,
                  height: 1.7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
