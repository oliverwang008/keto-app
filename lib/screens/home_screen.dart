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
  DateTime _displayDate = DateTime.now();

  // -1 = new content enters from left (going to past)
  //  1 = new content enters from right (going to future)
  int _slideDir = -1;

  static const _titles = ['Meal Gallery', 'Dashboard'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MealProvider>().loadMealsForDate(_displayDate);
    });
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  void _changeDate(int delta) {
    final candidate = _displayDate.add(Duration(days: delta));
    // Prevent navigating to future dates
    if (delta > 0 && _isToday(_displayDate)) return;
    setState(() {
      _slideDir = delta; // -1 → from left (past), 1 → from right (future)
      _displayDate = DateTime(candidate.year, candidate.month, candidate.day);
    });
    context.read<MealProvider>().setSelectedDate(_displayDate);
  }

  Future<void> _pickDate(BuildContext ctx) async {
    final picked = await showDatePicker(
      context: ctx,
      initialDate: _displayDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      final normalised =
          DateTime(picked.year, picked.month, picked.day);
      final delta = normalised.difference(_displayDate).inDays;
      setState(() {
        _slideDir = delta >= 0 ? 1 : -1;
        _displayDate = normalised;
      });
      context.read<MealProvider>().setSelectedDate(_displayDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isToday = _isToday(_displayDate);
    final dateLabel = DateFormat('EEE, MMM d').format(_displayDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        shadowColor: const Color(0x1A000000),
        surfaceTintColor: Colors.transparent,
        title: GestureDetector(
          onTap: () => _pickDate(context),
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
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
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
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Swipe detector + animated content ─────────────────────────────
          //
          // Using GestureDetector + AnimatedSwitcher instead of PageView so
          // there is never a second copy of the screen during the transition.
          // PageView's itemBuilder creates a new widget per page, meaning both
          // the "old" and "new" pages show identical stale data while sliding,
          // then data snaps once the debounce fires — that's the glitch.
          //
          // Here, one IndexedStack instance exists. When the date changes the
          // AnimatedSwitcher crossfades/slides it cleanly with real data.
          GestureDetector(
            // translucent: taps on child widgets (meal cards, buttons) still
            // reach them; we only intercept horizontal drag events.
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              final vx = details.velocity.pixelsPerSecond.dx;
              final vy = details.velocity.pixelsPerSecond.dy;
              // Require clearly horizontal gesture (speed ≥ 400, horizontal
              // component ≥ 1.5× vertical) to avoid eating vertical scrolls.
              if (vx.abs() < 400 || vx.abs() < vy.abs() * 1.5) return;
              if (vx > 0) {
                _changeDate(-1); // swipe right → go to past
              } else {
                _changeDate(1);  // swipe left  → go to future
              }
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              // Each child gets a direction-aware fade + subtle slide.
              // Entering child slides in from _slideDir side; exiting child
              // slides out to the opposite side. We tell them apart via key.
              transitionBuilder: (child, animation) {
                final entering =
                    child.key == ValueKey(_displayDate);
                final dir = entering ? _slideDir : -_slideDir;
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(dir * 0.08, 0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    )),
                    child: child,
                  ),
                );
              },
              // Single IndexedStack keyed on date — AnimatedSwitcher detects
              // the key change and plays the transition. Tab switches do NOT
              // change the key, so they remain instant with no animation.
              child: IndexedStack(
                key: ValueKey(_displayDate),
                index: _currentIndex,
                children: const [GalleryScreen(), DashboardScreen()],
              ),
            ),
          ),

          // ── Day navigation arrows overlaid at bottom centre ──────────────
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _DayArrow(
                  icon: Icons.chevron_left,
                  onTap: () => _changeDate(-1),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _pickDate(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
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
                  onTap: () => _changeDate(1),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF4CAF50).withValues(alpha: 0.15),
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
          color: enabled
              ? Colors.white
              : Colors.white.withValues(alpha: 0.5),
          shape: BoxShape.circle,
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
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
