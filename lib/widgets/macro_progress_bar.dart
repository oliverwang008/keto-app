import 'package:flutter/material.dart';

class MacroProgressBar extends StatelessWidget {
  final String label;
  final double value;
  final double target;
  final String unit;
  final Color color;
  final IconData? icon;

  const MacroProgressBar({
    super.key,
    required this.label,
    required this.value,
    required this.target,
    this.unit = 'g',
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final progress =
        (target > 0 ? (value / target).clamp(0.0, 1.0) : 0.0);
    final percentage = (progress * 100).round();
    final isOver = value > target;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF333333),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '${value % 1 == 0 ? value.round() : value.toStringAsFixed(1)}',
                      style: TextStyle(
                        color: isOver ? Colors.redAccent : color,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: ' / ${target.round()}$unit',
                      style: const TextStyle(
                        color: Color(0xFFAAAAAA),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 36,
                child: Text(
                  '$percentage%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: isOver
                        ? Colors.redAccent
                        : const Color(0xFF888888),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFEEEEEE),
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver ? Colors.redAccent : color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
