import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class CircularScoreIndicator extends StatelessWidget {
  final double score; // 0 to 100
  final double size;
  final double strokeWidth;

  const CircularScoreIndicator({
    Key? key,
    required this.score,
    this.size = 90.0,
    this.strokeWidth = 9.0,
  }) : super(key: key);

  Color _getScoreColor(double score) {
    if (score >= 80) return AppColors.success;
    if (score >= 60) return AppColors.info;
    if (score >= 40) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = score / 100.0;
    final color = _getScoreColor(score);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background track
          CircularProgressIndicator(
            value: 1.0,
            strokeWidth: strokeWidth,
            valueColor: AlwaysStoppedAnimation<Color>(
              theme.brightness == Brightness.dark 
                  ? AppColors.darkBorder 
                  : AppColors.lightBorder,
            ),
          ),
          // Score progress
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: percent),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.fastOutSlowIn,
            builder: (context, value, _) {
              return CircularProgressIndicator(
                value: value,
                strokeWidth: strokeWidth,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                strokeCap: StrokeCap.round,
              );
            },
          ),
          // Center Text
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                score.toStringAsFixed(0),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.28,
                  height: 1.1,
                ),
              ),
              Text(
                'Health',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: size * 0.12,
                  fontWeight: FontWeight.w500,
                  color: theme.brightness == Brightness.dark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
