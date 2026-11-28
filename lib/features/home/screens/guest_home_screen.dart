import 'package:flutter/material.dart';

class GuestHomeScreen extends StatelessWidget {
  const GuestHomeScreen({
    super.key,
    required this.date,
    this.onAddTask,
    this.onAddSubject,
  });

  final DateTime date;
  final VoidCallback? onAddTask;
  final VoidCallback? onAddSubject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(date);

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    Text(
                      dateLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Welcome to TaskMint',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Chip(
                        avatar: Icon(
                          Icons.person_outline,
                          color: colors.onPrimaryContainer,
                        ),
                        label: const Text('Guest planner'),
                        labelStyle: TextStyle(color: colors.onPrimaryContainer),
                        backgroundColor: colors.primaryContainer,
                        shape: const StadiumBorder(),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      margin: EdgeInsets.zero,
                      color: colors.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: CircleAvatar(
                                radius: 24,
                                backgroundColor: colors.primaryContainer,
                                foregroundColor: colors.onPrimaryContainer,
                                child: const Icon(Icons.event_note),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Plan your semester',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add a task or your first subject to see upcoming '
                              'classes, deadlines, and daily focus here.',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: onAddTask,
                              child: const Text('Add your first task'),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: onAddSubject,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(64, 48),
                              ),
                              child: const Text('Add a subject'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (onAddTask != null)
                  PositionedDirectional(
                    end: 16,
                    bottom: 16,
                    child: FloatingActionButton.extended(
                      onPressed: onAddTask,
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      shape: const StadiumBorder(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add task'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
