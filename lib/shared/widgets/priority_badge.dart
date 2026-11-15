import 'package:flutter/material.dart';

import '../../domain/models/task_item.dart';

class PriorityBadge extends StatelessWidget {
  const PriorityBadge({super.key, required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final (IconData icon, Color bg, Color fg) = switch (priority) {
      TaskPriority.urgent => (
          Icons.priority_high,
          colors.errorContainer,
          colors.onErrorContainer,
        ),
      TaskPriority.high => (
          Icons.flag_outlined,
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      TaskPriority.medium => (
          Icons.remove_circle_outline,
          colors.surfaceContainer,
          colors.onSurfaceVariant,
        ),
      TaskPriority.low => (
          Icons.arrow_downward,
          colors.surfaceContainer,
          colors.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
