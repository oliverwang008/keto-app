import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../models/user_profile.dart';
import '../providers/meal_provider.dart';
import '../services/api_service.dart';
import '../services/user_profile_service.dart';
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

  Future<void> _showSuggestionSheet(BuildContext context) async {
    final provider = context.read<MealProvider>();
    final profile = await UserProfileService().loadProfile();
    final unitSystem = profile?.unitSystem ?? 'metric';
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SuggestionSheet(
        consumed: provider.dailyTotals,
        targets: provider.dailyTargets,
        unitSystem: unitSystem,
      ),
    );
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
      floatingActionButton: _currentIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => _showSuggestionSheet(context),
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.auto_awesome),
              label: const Text(
                'Suggest Meal',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            )
          : null,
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

// ─────────────────────────────────────────────────────────────────────────────
// Meal suggestion bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SuggestionSheet extends StatefulWidget {
  final Nutrition consumed;
  final NutritionTargets targets;
  final String unitSystem;

  const _SuggestionSheet({
    required this.consumed,
    required this.targets,
    required this.unitSystem,
  });

  @override
  State<_SuggestionSheet> createState() => _SuggestionSheetState();
}

class _SuggestionSheetState extends State<_SuggestionSheet> {
  String? _suggestion;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final result = await ApiService().getMealSuggestion(
        consumed: widget.consumed,
        targets: widget.targets,
        unitSystem: widget.unitSystem,
      );
      if (mounted) setState(() { _suggestion = result; _loading = false; });
    } on RateLimitException {
      if (mounted) setState(() {
        _error = 'You\'ve reached the daily AI request limit. Please try again later.';
        _loading = false;
      });
    } on TimeoutException {
      if (mounted) setState(() {
        _error = 'Request timed out. Please try again.';
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _error = 'Could not get a suggestion right now. Please try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFDDDDDD),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.auto_awesome,
                            color: Color(0xFF4CAF50), size: 19),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Meal Suggestion',
                          style: TextStyle(
                            color: Color(0xFF1A1A1A),
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _RemainingNutritionBar(
                      consumed: widget.consumed, targets: widget.targets),
                  const SizedBox(height: 20),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: Color(0xFF4CAF50)),
                          SizedBox(height: 14),
                          Text(
                            'Finding the best meal for you…',
                            style: TextStyle(
                                color: Color(0xFF888888), fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.redAccent, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 13,
                                  height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: const Color(0xFF4CAF50).withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        _suggestion!,
                        style: const TextStyle(
                          color: Color(0xFF2E2E2E),
                          fontSize: 14,
                          height: 1.65,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RemainingNutritionBar extends StatelessWidget {
  final Nutrition consumed;
  final NutritionTargets targets;

  const _RemainingNutritionBar({required this.consumed, required this.targets});

  @override
  Widget build(BuildContext context) {
    final remCal =
        (targets.calories - consumed.calories).clamp(0.0, double.infinity);
    final remProt =
        (targets.protein - consumed.protein).clamp(0.0, double.infinity);
    final remCarb =
        (targets.carbs - consumed.carbs).clamp(0.0, double.infinity);
    final remFat =
        (targets.fat - consumed.fat).clamp(0.0, double.infinity);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'REMAINING TODAY',
            style: TextStyle(
              color: Color(0xFFAAAAAA),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _RemStat('${remCal.round()}', 'kcal', const Color(0xFF4CAF50)),
              _RemStat('${remProt.round()}g', 'Protein', const Color(0xFF2196F3)),
              _RemStat('${remCarb.round()}g', 'Carbs', const Color(0xFFFF9800)),
              _RemStat('${remFat.round()}g', 'Fat', const Color(0xFFE91E63)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RemStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _RemStat(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 2),
        Text(label,
            style:
                const TextStyle(color: Color(0xFFAAAAAA), fontSize: 10)),
      ],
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
