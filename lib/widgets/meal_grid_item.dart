import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/meal.dart';

/// Greyscale matrix — desaturates any full-colour image to grey/white tones.
const _kGreyscaleMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0,      0,      0,      1, 0,
];

class MealGridItem extends StatelessWidget {
  final Meal meal;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const MealGridItem({
    super.key,
    required this.meal,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final timeLabel = DateFormat('h:mm a').format(meal.mealTime);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Meal photo or greyscale placeholder ───────────────────
            if (meal.imagePath != null)
              Image.file(
                File(meal.imagePath!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _NoPhotoPlaceholder(),
              )
            else
              _NoPhotoPlaceholder(),

            // ── Gradient overlay at the bottom ─────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 40,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
              ),
            ),

            // ── Time label ─────────────────────────────────────────────
            Positioned(
              bottom: 4,
              left: 6,
              right: 6,
              child: Text(
                timeLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(color: Colors.black54, blurRadius: 4),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // ── Calorie badge (top-right) ───────────────────────────────
            if (meal.nutrition != null)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.85),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${meal.nutrition!.calories.round()} kcal',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoPhotoPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(_kGreyscaleMatrix),
      child: Image.asset(
        'assets/keto-logo.png',
        fit: BoxFit.cover,
      ),
    );
  }
}
