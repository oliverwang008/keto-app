import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/meal_provider.dart';
import '../services/database_service.dart';
import '../services/subscription_service.dart';
import '../widgets/meal_grid_item.dart';
import 'meal_detail_screen.dart';
import 'add_meal_screen.dart';
import 'purchase_screen.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MealProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
          );
        }

        // Always show grid: meal cells + one "+" add cell at the end
        final itemCount = provider.meals.length + 1;

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1,
          ),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            // Last cell is always the "+" add button
            if (index == provider.meals.length) {
              return _AddCell(
                onTap: () => _onAddTapped(context, provider.selectedDate),
              );
            }

            final meal = provider.meals[index];
            return MealGridItem(
              meal: meal,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MealDetailScreen(meal: meal),
                  ),
                );
              },
              onLongPress: () =>
                  _confirmDelete(context, provider, index),
            );
          },
        );
      },
    );
  }

  Future<void> _onAddTapped(BuildContext context, DateTime selectedDate) async {
    final totalMeals = await DatabaseService().getTotalMealCount();
    final pro = await SubscriptionService().isPro();
    if (!context.mounted) return;
    // First meal is always free; from the 2nd onwards require a subscription.
    if (totalMeals >= 1 && !pro) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PurchaseScreen()),
      );
      // After returning from paywall, check again; only open AddMeal if now pro.
      final nowPro = await SubscriptionService().isPro();
      if (!context.mounted || !nowPro) return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => AddMealScreen(selectedDate: selectedDate)),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MealProvider provider,
    int index,
  ) async {
    final meal = provider.meals[index];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Meal',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: const Text(
          'This meal and its data will be permanently removed.',
          style: TextStyle(
            color: Color(0xFF666666),
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actionsPadding:
            const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF555555),
                    side: const BorderSide(
                        color: Color(0xFFDDDDDD)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding:
                        const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5252),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding:
                        const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Delete',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await provider.deleteMeal(meal);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Meal deleted')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting meal: $e')),
          );
        }
      }
    }
  }
}

class _AddCell extends StatelessWidget {
  final VoidCallback onTap;

  const _AddCell({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF4CAF50).withOpacity(0.4),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add,
                color: Color(0xFF4CAF50),
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add Meal',
              style: TextStyle(
                color: Color(0xFF4CAF50),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
