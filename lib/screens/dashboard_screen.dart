import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../models/user_profile.dart';
import '../providers/meal_provider.dart';
import '../widgets/macro_progress_bar.dart';
import 'meal_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MealProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
          );
        }

        final totals = provider.dailyTotals;
        final targets = provider.dailyTargets;
        final meals = provider.meals;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 72),
          children: [
            // ── Calorie ring ─────────────────────────────────────────────────
            _CalorieRingCard(totals: totals, targets: targets),

            const SizedBox(height: 16),

            // ── Macro progress bars ──────────────────────────────────────────
            _MacroCard(totals: totals, targets: targets),

            const SizedBox(height: 16),

            // ── Meal list ────────────────────────────────────────────────────
            if (meals.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Meals Today',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF555555),
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              ...meals.map((meal) => _MealSummaryTile(meal: meal)),
            ] else
              _EmptyDashboard(),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Calorie ring
// ─────────────────────────────────────────────────────────────────────────────

class _CalorieRingCard extends StatelessWidget {
  final Nutrition totals;
  final NutritionTargets targets;
  const _CalorieRingCard({required this.totals, required this.targets});

  @override
  Widget build(BuildContext context) {
    final progress =
        (totals.calories / targets.calories).clamp(0.0, 1.0);
    final remaining = (targets.calories - totals.calories).clamp(0.0, double.infinity);
    final isOver = totals.calories > targets.calories;

    // For the pie chart we always show two sections: consumed vs remaining.
    final consumed = math.max(totals.calories, 0.0);
    final ring = math.max(targets.calories - consumed, 0.0);

    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Daily Calories',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF555555),
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      startDegreeOffset: -90,
                      sectionsSpace: 2,
                      centerSpaceRadius: 60,
                      sections: [
                        PieChartSectionData(
                          value: math.max(consumed, 1).toDouble(),
                          color: isOver
                              ? Colors.redAccent
                              : const Color(0xFF4CAF50),
                          radius: 28,
                          showTitle: false,
                        ),
                        PieChartSectionData(
                          value: math.max(ring, 0.01).toDouble(),
                          color: const Color(0xFFEEEEEE),
                          radius: 28,
                          showTitle: false,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${totals.calories.round()}',
                        style: TextStyle(
                          color: isOver
                              ? Colors.redAccent
                              : const Color(0xFF4CAF50),
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'kcal',
                        style: TextStyle(
                          color: const Color(0xFFAAAAAA),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CalorieStat(
                    label: 'Goal',
                    value: '${targets.calories.round()} kcal',
                    color: const Color(0xFF888888)),
                _CalorieStat(
                    label: isOver ? 'Over' : 'Remaining',
                    value: '${remaining.round()} kcal',
                    color: isOver ? Colors.redAccent : const Color(0xFF555555)),
                _CalorieStat(
                    label: 'Progress',
                    value: '${(progress * 100).round()}%',
                    color: isOver
                        ? Colors.redAccent
                        : const Color(0xFF4CAF50)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CalorieStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _CalorieStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: const Color(0xFFAAAAAA), fontSize: 11)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Macro progress bars
// ─────────────────────────────────────────────────────────────────────────────

class _MacroCard extends StatelessWidget {
  final Nutrition totals;
  final NutritionTargets targets;
  const _MacroCard({required this.totals, required this.targets});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Macros',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF555555),
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            MacroProgressBar(
              label: 'Protein',
              value: totals.protein,
              target: targets.protein,
              color: const Color(0xFF2196F3),
              icon: Icons.fitness_center,
            ),
            MacroProgressBar(
              label: 'Net Carbs',
              value: totals.carbs,
              target: targets.carbs,
              color: const Color(0xFFFF9800),
              icon: Icons.grain,
            ),
            MacroProgressBar(
              label: 'Fat',
              value: totals.fat,
              target: targets.fat,
              color: const Color(0xFFE91E63),
              icon: Icons.opacity,
            ),
            MacroProgressBar(
              label: 'Fiber',
              value: totals.fiber,
              target: targets.fiber,
              color: const Color(0xFF9C27B0),
              icon: Icons.eco,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Meal summary tile
// ─────────────────────────────────────────────────────────────────────────────

class _MealSummaryTile extends StatelessWidget {
  final Meal meal;
  const _MealSummaryTile({required this.meal});

  @override
  Widget build(BuildContext context) {
    final nutrition = meal.nutrition;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => MealDetailScreen(meal: meal)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Time pill
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  DateFormat('h:mm a').format(meal.mealTime),
                  style: const TextStyle(
                    color: Color(0xFF4CAF50),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Description
              Expanded(
                child: Text(
                  meal.description,
                  style: const TextStyle(
                    color: const Color(0xFF555555),
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(width: 12),

              // Nutrition chips or placeholder
              if (nutrition != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _MiniChip(
                      '${nutrition.calories.round()} kcal',
                      const Color(0xFF4CAF50),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _MiniChip(
                            'P ${nutrition.protein.round()}g',
                            const Color(0xFF2196F3)),
                        const SizedBox(width: 4),
                        _MiniChip(
                            'C ${nutrition.carbs.round()}g',
                            const Color(0xFFFF9800)),
                      ],
                    ),
                  ],
                )
              else
                const Icon(Icons.hourglass_empty,
                    color: Colors.white24, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniChip(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _EmptyDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          children: [
            Icon(Icons.restaurant_menu_outlined,
                color: Colors.grey[300], size: 48),
            const SizedBox(height: 12),
            Text(
              'No meals logged for this day',
              style: TextStyle(color: const Color(0xFFAAAAAA), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
