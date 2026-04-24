import 'dart:async';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../providers/meal_provider.dart';
import '../services/api_service.dart';
import '../services/image_service.dart';
import '../services/user_profile_service.dart';
import '../widgets/nutrition_card.dart';

class _MealImagePlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/meal-placeholder.png', fit: BoxFit.cover);
  }
}

class MealDetailScreen extends StatefulWidget {
  final Meal meal;

  const MealDetailScreen({super.key, required this.meal});

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  bool _refreshing = false;
  String _nutritionError = '';

  Meal _latestMeal(MealProvider provider) {
    try {
      return provider.meals.firstWhere((m) => m.id == widget.meal.id);
    } catch (_) {
      return widget.meal;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MealProvider>(
      builder: (context, provider, _) {
        final meal = _latestMeal(provider);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _showEditSheet(context, meal, provider),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text('Edit',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4CAF50),
                        side: const BorderSide(
                            color: Color(0xFF4CAF50), width: 1.5),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _confirmDelete(context, meal, provider),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      label: const Text('Delete',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF5252),
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 320,
                pinned: true,
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1A1A1A),
                surfaceTintColor: Colors.transparent,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Hero(
                    tag: 'meal-image-${meal.id}',
                    child: meal.imagePath != null
                        ? Image.file(
                            File(meal.imagePath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _MealImagePlaceholder(),
                          )
                        : _MealImagePlaceholder(),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Time
                      Row(
                        children: [
                          const Icon(Icons.schedule,
                              color: Color(0xFF4CAF50), size: 18),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('EEEE, MMM d · h:mm a')
                                .format(meal.mealTime),
                            style: const TextStyle(
                              color: Color(0xFF4CAF50),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Text(
                        meal.description,
                        style: const TextStyle(
                          color: Color(0xFF1A1A1A),
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 28),

                      if (meal.nutrition != null) ...[
                        NutritionCard(nutrition: meal.nutrition!),
                        const SizedBox(height: 16),
                        _RefreshButton(
                          loading: _refreshing,
                          onPressed: () =>
                              _refreshNutrition(meal, provider),
                        ),
                      ] else ...[
                        _NoNutritionCard(
                          loading: _refreshing,
                          error: _nutritionError,
                          onFetch: () =>
                              _refreshNutrition(meal, provider),
                        ),
                      ],

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Edit bottom sheet ────────────────────────────────────────────────────

  Future<void> _showEditSheet(
      BuildContext context, Meal meal, MealProvider provider) async {
    final descController =
        TextEditingController(text: meal.description);
    DateTime editTime = meal.mealTime;
    bool isSaving = false;
    bool isDescribing = false;
    bool wasSaved = false;

    Future<void> describeForEdit(StateSetter setSheetState, BuildContext ctx) async {
      if (meal.imagePath == null) return;
      setSheetState(() => isDescribing = true);
      try {
        final absPath = await ImageService().absolutePath(meal.imagePath!);
        final profile = await UserProfileService().loadProfile();
        final unitSystem = profile?.unitSystem ?? 'metric';
        final description = await ApiService().describeImage(absPath, unitSystem: unitSystem);
        if (ctx.mounted) {
          descController.text = description;
        }
      } on RateLimitException {
        if (ctx.mounted) {
          showDialog<void>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Too Many Requests',
                  style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold, fontSize: 17)),
              content: const Text(
                'You\'ve reached the limit of 200 AI requests in 24 hours. Please try again later.',
                style: TextStyle(color: Color(0xFF666666), fontSize: 14, height: 1.4),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dCtx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('OK'),
                  ),
                ),
              ],
            ),
          );
        }
      } on TimeoutException catch (_) {
        if (ctx.mounted) {
          showDialog<void>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Service Temporarily Unavailable',
                  style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold, fontSize: 17)),
              content: const Text(
                'AI description is temporarily unavailable. Please try again later or write the description manually.',
                style: TextStyle(color: Color(0xFF666666), fontSize: 14, height: 1.4),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dCtx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('OK'),
                  ),
                ),
              ],
            ),
          );
        }
      } catch (_) {
        if (ctx.mounted) {
          showDialog<void>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Service Temporarily Unavailable',
                  style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold, fontSize: 17)),
              content: const Text(
                'AI description is temporarily unavailable. Please try again later or write the description manually.',
                style: TextStyle(color: Color(0xFF666666), fontSize: 14, height: 1.4),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dCtx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('OK'),
                  ),
                ),
              ],
            ),
          );
        }
      } finally {
        if (ctx.mounted) setSheetState(() => isDescribing = false);
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDDDDD),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Edit Meal',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Time row
                  const Text(
                    'Meal Time',
                    style: TextStyle(
                      color: Color(0xFF555555),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () async {
                      DateTime picked = editTime;
                      bool confirmed = false;

                      await showModalBottomSheet(
                        context: ctx,
                        backgroundColor: Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                              top: Radius.circular(16)),
                        ),
                        builder: (sheetCtx) => SizedBox(
                          height: 300,
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(sheetCtx),
                                      child: const Text('Cancel',
                                          style: TextStyle(
                                              color: Color(0xFF888888))),
                                    ),
                                    const Text('Meal Time',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Color(0xFF1A1A1A))),
                                    TextButton(
                                      onPressed: () {
                                        confirmed = true;
                                        Navigator.pop(sheetCtx);
                                      },
                                      child: const Text('Done',
                                          style: TextStyle(
                                              color: Color(0xFF4CAF50),
                                              fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: CupertinoDatePicker(
                                  mode: CupertinoDatePickerMode.time,
                                  initialDateTime: editTime,
                                  use24hFormat: false,
                                  onDateTimeChanged: (dt) =>
                                      picked = dt,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );

                      if (confirmed) {
                        setSheetState(() {
                          editTime = DateTime(
                              editTime.year,
                              editTime.month,
                              editTime.day,
                              picked.hour,
                              picked.minute);
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFE0E0E0)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.schedule,
                              color: Color(0xFF4CAF50), size: 18),
                          const SizedBox(width: 10),
                          Text(
                            DateFormat('h:mm a').format(editTime),
                            style: const TextStyle(
                                color: Color(0xFF1A1A1A),
                                fontSize: 14),
                          ),
                          const Spacer(),
                          const Icon(Icons.edit_outlined,
                              color: Color(0xFF4CAF50), size: 16),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Description
                  Row(
                    children: [
                      const Text(
                        'Description',
                        style: TextStyle(
                          color: Color(0xFF555555),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (meal.imagePath != null)
                        GestureDetector(
                          onTap: () { if (!isDescribing && !isSaving) describeForEdit(setSheetState, ctx); },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                isDescribing
                                    ? const SizedBox(
                                        width: 12,
                                        height: 12,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.5,
                                          color: Color(0xFF4CAF50),
                                        ),
                                      )
                                    : const Icon(Icons.auto_awesome,
                                        color: Color(0xFF4CAF50), size: 13),
                                const SizedBox(width: 5),
                                Text(
                                  isDescribing ? 'Analysing…' : 'AI Describe',
                                  style: const TextStyle(
                                    color: Color(0xFF4CAF50),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descController,
                    minLines: 6,
                    maxLines: 6,
                    style: const TextStyle(color: Color(0xFF1A1A1A)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF5F5F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFFE0E0E0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFFE0E0E0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFF4CAF50), width: 1.5),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final newDesc = descController.text.trim();
                            if (newDesc.isEmpty) return;
                            setSheetState(() => isSaving = true);
                            try {
                              await provider.updateMeal(
                                  meal, editTime, newDesc);
                              wasSaved = true;
                            } finally {
                              if (ctx.mounted) {
                                setSheetState(() => isSaving = false);
                              }
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    descController.dispose();

    if (wasSaved && mounted) {
      _recalcNutritionAfterEdit(_latestMeal(provider), provider);
    }
  }

  void _recalcNutritionAfterEdit(Meal meal, MealProvider provider) {
    bool done = false;

    provider.fetchNutrition(meal).then((_) {
      done = true;
    }).catchError((dynamic e) {
      done = true;
      debugPrint('Nutrition recalc error: $e');
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (!done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Nutrition recalculation is taking a while — it will be updated in the background.'),
            duration: Duration(seconds: 4),
          ),
        );
      }
    });
  }

  // ── Delete confirm ────────────────────────────────────────────────────────

  Future<void> _confirmDelete(
      BuildContext context, Meal meal, MealProvider provider) async {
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

    if (confirm == true && mounted) {
      try {
        await provider.deleteMeal(meal);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting meal: $e')),
          );
        }
      }
    }
  }

  Future<void> _refreshNutrition(
      Meal meal, MealProvider provider) async {
    setState(() {
      _refreshing = true;
      _nutritionError = '';
    });
    try {
      await provider.fetchNutrition(meal);
      if (mounted) {
        setState(() => _nutritionError = '');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _nutritionError =
            'Nutrition data unavailable right now. Please try again later.');
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _RefreshButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;

  const _RefreshButton({required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: loading ? null : onPressed,
      icon: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Color(0xFF4CAF50)),
            )
          : const Icon(Icons.refresh, size: 18),
      label: Text(loading ? 'Refreshing…' : 'Refresh Nutrition'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF4CAF50),
        side: const BorderSide(color: Color(0xFF4CAF50)),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _NoNutritionCard extends StatelessWidget {
  final bool loading;
  final String error;
  final VoidCallback onFetch;

  const _NoNutritionCard({
    required this.loading,
    required this.onFetch,
    this.error = '',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.science_outlined,
              color: Color(0xFFBBBBBB), size: 40),
          const SizedBox(height: 12),
          Text(
            error.isNotEmpty
                ? 'Nutrition unavailable right now'
                : 'Nutrition not yet available',
            style: const TextStyle(
                color: Color(0xFF555555), fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            error.isNotEmpty
                ? error
                : 'Tap the button below to fetch nutrition data.',
            style: const TextStyle(
                color: Color(0xFF888888), fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: loading ? null : onFetch,
            icon: loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.refresh, size: 18),
            label: Text(loading
                ? 'Fetching…'
                : error.isNotEmpty
                    ? 'Try Again'
                    : 'Fetch Nutrition with AI'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
