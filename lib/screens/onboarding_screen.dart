import 'package:flutter/material.dart';
import 'profile_setup_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _pages = [
    _PageData(
      gradientColors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF43A047)],
      emoji: '🥑',
      floatingEmojis: ['🥦', '🫐', '🥜'],
      title: 'Your Keto\nJourney Starts Here',
      subtitle:
          'Track meals, decode nutrition, and reach your health goals — powered by AI.',
    ),
    _PageData(
      gradientColors: [Color(0xFF3E2723), Color(0xFF5D4037), Color(0xFF8D6E63)],
      emoji: '📸',
      floatingEmojis: ['🍳', '🥩', '🧀'],
      title: 'Snap & Log\nin Seconds',
      subtitle:
          'Photograph your meal and let our AI instantly identify every ingredient and macro.',
    ),
    _PageData(
      gradientColors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1E88E5)],
      emoji: '✨',
      floatingEmojis: ['📊', '💡', '🔬'],
      title: 'AI-Powered\nNutrition Insights',
      subtitle:
          'Get precise calorie and macro breakdowns without any manual searching or guessing.',
    ),
    _PageData(
      gradientColors: [Color(0xFF4A148C), Color(0xFF6A1B9A), Color(0xFF8E24AA)],
      emoji: '🎯',
      floatingEmojis: ['💪', '⚖️', '🏃'],
      title: 'Personalized\nJust for You',
      subtitle:
          'Tell us about yourself and your goals. We\'ll calculate the perfect daily targets for your body.',
      isLast: true,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _goToSetup();
    }
  }

  void _goToSetup() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const ProfileSetupScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Pages ──────────────────────────────────────────────────────────
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) => _OnboardingPage(data: _pages[i]),
          ),

          // ── Skip button (top right, not on last page) ──────────────────────
          if (_currentPage < _pages.length - 1)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 20,
              child: TextButton(
                onPressed: _goToSetup,
                child: Text(
                  'Skip',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          // ── Bottom controls ────────────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomBar(
              currentPage: _currentPage,
              totalPages: _pages.length,
              isLast: _pages[_currentPage].isLast,
              onNext: _next,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page data
// ─────────────────────────────────────────────────────────────────────────────

class _PageData {
  final List<Color> gradientColors;
  final String emoji;
  final List<String> floatingEmojis;
  final String title;
  final String subtitle;
  final bool isLast;

  const _PageData({
    required this.gradientColors,
    required this.emoji,
    required this.floatingEmojis,
    required this.title,
    required this.subtitle,
    this.isLast = false,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Single onboarding page
// ─────────────────────────────────────────────────────────────────────────────

class _OnboardingPage extends StatefulWidget {
  final _PageData data;
  const _OnboardingPage({required this.data});

  @override
  State<_OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<_OnboardingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _float;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);

    _float = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final data = widget.data;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: data.gradientColors,
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Illustration area (top 58%) ──────────────────────────────
            SizedBox(
              height: size.height * 0.55,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background glow circle
                  Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.07),
                    ),
                  ),

                  // Floating small emojis
                  ...List.generate(data.floatingEmojis.length, (i) {
                    final angles = [
                      const Offset(-110, -80),
                      const Offset(100, -90),
                      const Offset(0, 115),
                    ];
                    return AnimatedBuilder(
                      animation: _float,
                      builder: (_, __) {
                        final offset = angles[i % angles.length];
                        final floatY = _float.value * (i.isEven ? 1 : -1);
                        return Transform.translate(
                          offset: Offset(offset.dx, offset.dy + floatY * 0.6),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                data.floatingEmojis[i],
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }),

                  // Main emoji in frosted glass circle
                  AnimatedBuilder(
                    animation: _float,
                    builder: (_, __) => Transform.translate(
                      offset: Offset(0, _float.value * 0.4),
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.18),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.4),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 30,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            data.emoji,
                            style: const TextStyle(fontSize: 64),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Text content (bottom section — white card) ───────────────
            Expanded(
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.fromLTRB(32, 36, 32, 100),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAF8),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      data.subtitle,
                      style: const TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 15,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom navigation bar
// ─────────────────────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final bool isLast;
  final VoidCallback onNext;

  const _BottomBar({
    required this.currentPage,
    required this.totalPages,
    required this.isLast,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8FAF8),
      padding: EdgeInsets.fromLTRB(
          32, 0, 32, MediaQuery.of(context).padding.bottom + 24),
      child: Row(
        children: [
          // Dot indicators
          Row(
            children: List.generate(totalPages, (i) {
              final active = i == currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(right: 6),
                width: active ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: active
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFFDDDDDD),
                ),
              );
            }),
          ),

          const Spacer(),

          // Next / Get Started button
          GestureDetector(
            onTap: onNext,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: EdgeInsets.symmetric(
                horizontal: isLast ? 28 : 20,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLast)
                    const Text(
                      'Get Started',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  if (isLast) const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded,
                      color: Colors.white, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
