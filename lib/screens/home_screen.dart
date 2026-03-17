import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/meal_provider.dart';
import 'gallery_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  static const _titles = ['Meal Gallery', 'Dashboard'];
  static const _initialPage = 10000;

  late final PageController _pageController;
  late final DateTime _epoch; // the date that corresponds to page _initialPage
  bool _suppressPageChange = false;
  int _currentPage = _initialPage; // tracks displayed page immediately
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _epoch = DateTime(now.year, now.month, now.day);
    _pageController = PageController(initialPage: _initialPage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MealProvider>().loadMealsForDate(_epoch);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  DateTime _dateForPage(int page) =>
      _epoch.add(Duration(days: page - _initialPage));

  int _pageForDate(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return _initialPage + d.difference(_epoch).inDays;
  }

  void _onPageChanged(int page) {
    if (_suppressPageChange) return;
    // Update displayed date immediately so the label and arrows feel instant.
    setState(() => _currentPage = page);
    // Debounce the actual DB load until the swipe animation settles.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<MealProvider>().setSelectedDate(_dateForPage(page));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MealProvider>();
    // Use locally-tracked page for immediate date display during swipe;
    // provider.selectedDate lags behind (debounced) to avoid mid-swipe reloads.
    final selectedDate = _dateForPage(_currentPage);
    final dateLabel = DateFormat('EEE, MMM d').format(selectedDate);
    final isToday = _isToday(selectedDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        shadowColor: const Color(0x1A000000),
        surfaceTintColor: Colors.transparent,
        title: GestureDetector(
          onTap: () => _pickDate(context, provider),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _titles[_currentIndex],
                style: const TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today,
                        color: Color(0xFF4CAF50), size: 13),
                    const SizedBox(width: 5),
                    Text(
                      isToday ? 'Today' : dateLabel,
                      style: const TextStyle(
                        color: Color(0xFF4CAF50),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined,
                color: Color(0xFF555555)),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const SettingsScreen()),
            ),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Stack(
        children: [
          // PageView handles horizontal swipe with animated slide transition.
          // itemCount caps at _initialPage + 1 so swiping forward past today
          // is physically blocked — no future pages exist.
          PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: _initialPage + 1,
            itemBuilder: (context, index) {
              return IndexedStack(
                index: _currentIndex,
                children: const [
                  GalleryScreen(),
                  DashboardScreen(),
                ],
              );
            },
          ),

          // Day navigation arrows overlaid at bottom centre
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _DayArrow(
                  icon: Icons.chevron_left,
                  onTap: () => _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _pickDate(context, provider),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      isToday ? 'Today' : dateLabel,
                      style: const TextStyle(
                        color: Color(0xFF4CAF50),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _DayArrow(
                  icon: Icons.chevron_right,
                  enabled: !isToday,
                  onTap: () {
                    if (!isToday) {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF4CAF50).withOpacity(0.15),
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined,
                color: Color(0xFF888888)),
            selectedIcon: Icon(Icons.grid_view_rounded,
                color: Color(0xFF4CAF50)),
            label: 'Gallery',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined,
                color: Color(0xFF888888)),
            selectedIcon:
                Icon(Icons.bar_chart, color: Color(0xFF4CAF50)),
            label: 'Dashboard',
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(
      BuildContext context, MealProvider provider) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: provider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && context.mounted) {
      _debounce?.cancel();
      _suppressPageChange = true;
      final targetPage = _pageForDate(picked);
      _pageController.jumpToPage(targetPage);
      setState(() => _currentPage = targetPage);
      _suppressPageChange = false;
      await provider.setSelectedDate(picked);
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

class _DayArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  const _DayArrow({
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : Colors.white.withOpacity(0.5),
          shape: BoxShape.circle,
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled
              ? const Color(0xFF4CAF50)
              : const Color(0xFFCCCCCC),
        ),
      ),
    );
  }
}
