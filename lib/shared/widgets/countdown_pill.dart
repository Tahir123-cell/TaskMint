import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Color-coded live countdown badge for exams, quizzes, and assignments.
class CountdownPill extends StatefulWidget {
  const CountdownPill({super.key, required this.target});

  final DateTime target;

  @override
  State<CountdownPill> createState() => _CountdownPillState();
}

class _CountdownPillState extends State<CountdownPill> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final now = DateTime.now();
    final targetLocal = widget.target.toLocal();
    final diff = targetLocal.difference(now);
    final todayDate = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(targetLocal.year, targetLocal.month, targetLocal.day);
    final dayDiff = targetDate.difference(todayDate).inDays;

    final Color warnBg = isDark ? const Color(0xFF452B0A) : AppColors.warningSurface;
    final Color warnFg = isDark ? const Color(0xFFFCD34D) : AppColors.warning;

    final String label;
    final Color bg;
    final Color fg;

    if (diff.isNegative) {
      if (diff.inMinutes > -120) {
        label = 'In progress';
        bg = colors.primaryContainer;
        fg = colors.onPrimaryContainer;
      } else {
        label = 'Past';
        bg = colors.surfaceContainerHighest;
        fg = colors.onSurfaceVariant;
      }
    } else if (dayDiff == 0) {
      if (diff.inHours >= 1) {
        label = 'Today · ${diff.inHours}h left';
      } else if (diff.inMinutes >= 1) {
        label = 'In ${diff.inMinutes}m';
      } else {
        label = 'Starting now';
      }
      bg = colors.errorContainer;
      fg = colors.onErrorContainer;
    } else if (dayDiff == 1) {
      label = 'Tomorrow';
      bg = warnBg;
      fg = warnFg;
    } else if (dayDiff <= 3) {
      label = '${dayDiff}d left';
      bg = warnBg;
      fg = warnFg;
    } else {
      label = '$dayDiff days left';
      bg = colors.primaryContainer;
      fg = colors.onPrimaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
