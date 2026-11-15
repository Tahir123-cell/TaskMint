import 'package:flutter/material.dart';

class NextClassCard extends StatelessWidget {
  const NextClassCard({
    super.key,
    required this.heading,
    required this.courseName,
    required this.startsInLabel,
    required this.scheduleLabel,
    this.onTap,
  });

  final String heading;
  final String courseName;
  final String startsInLabel;
  final String scheduleLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    heading,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    courseName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Chip(
                avatar: Icon(
                  Icons.schedule,
                  size: 16,
                  color: colors.onPrimaryContainer,
                ),
                label: Text(startsInLabel),
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
                backgroundColor: colors.primaryContainer,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          Divider(height: 24, color: colors.outlineVariant),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(scheduleLabel)),
              if (onTap != null) const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainerLow,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}