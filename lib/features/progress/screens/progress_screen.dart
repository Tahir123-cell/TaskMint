import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../domain/models/user_preferences.dart';
import '../../../domain/services/planner_services.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  Future<void> _editDailyGoalDialog(
    BuildContext context,
    WidgetRef ref,
    UserPreferences currentPrefs,
  ) async {
    int selectedMinutes = currentPrefs.dailyGoalMinutes.clamp(10, 600);
    final customCtrl = TextEditingController(text: '$selectedMinutes');

    final savedMinutes = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Daily Focus Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Set your daily study target (weekly goal scales automatically × 7):',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in const [25, 45, 60, 90, 120, 180])
                    ChoiceChip(
                      label: Text('$preset min'),
                      selected: selectedMinutes == preset,
                      onSelected: (_) {
                        setDialogState(() {
                          selectedMinutes = preset;
                          customCtrl.text = '$preset';
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: customCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Custom Daily Target (minutes)',
                  hintText: 'e.g., 60',
                  suffixText: 'min',
                ),
                onChanged: (v) {
                  final parsed = int.tryParse(v.trim());
                  if (parsed != null && parsed > 0) {
                    setDialogState(() => selectedMinutes = parsed);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(customCtrl.text.trim());
                final finalVal = (parsed != null && parsed >= 5)
                    ? parsed.clamp(5, 720)
                    : selectedMinutes;
                Navigator.pop(ctx, finalVal);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    customCtrl.dispose();

    if (savedMinutes != null) {
      await ref
          .read(plannerRepositoryProvider)
          .savePreferences(currentPrefs.copyWith(dailyGoalMinutes: savedMinutes));
      ref.invalidate(userPreferencesProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();

    final profileId = ref.watch(activeProfileIdProvider);
    final prefs = ref.watch(userPreferencesProvider).asData?.value ??
        UserPreferences(profileId: profileId);
    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final sessions = ref.watch(studySessionsProvider).asData?.value ?? const <StudySession>[];
    final subjectMap = {for (final s in subjects) s.id: s};

    final completedSessions = sessions
        .where((s) => s.status == StudySessionStatus.completed && s.actualMinutes > 0)
        .toList();

    final completedTasksCount = tasks.where((t) => t.isCompleted).length;
    final overdueTasksCount = tasks.where((t) => t.isOverdue(now)).length;
    final totalFocusMinutes =
        completedSessions.fold<int>(0, (sum, s) => sum + s.actualMinutes);

    final todayFocusMinutes = completedSessions.where((s) {
      final d = (s.completedAt ?? s.startedAt).toLocal();
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).fold<int>(0, (sum, s) => sum + s.actualMinutes);

    final startOfWeek = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekFocusMinutes = completedSessions.where((s) {
      final d = (s.completedAt ?? s.startedAt).toLocal();
      return !d.isBefore(startOfWeek);
    }).fold<int>(0, (sum, s) => sum + s.actualMinutes);

    final dailyGoal = prefs.dailyGoalMinutes;
    final weeklyGoal = dailyGoal * 7;
    final streakDays = PlannerServices.calculateFocusStreak(completedSessions, now: now);

    // Course breakdown
    final minutesBySubject = <String, int>{};
    for (final s in completedSessions) {
      final key = s.subjectId ?? '_general';
      minutesBySubject[key] = (minutesBySubject[key] ?? 0) + s.actualMinutes;
    }
    final sortedCourses = minutesBySubject.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: Icon(Icons.tune, size: 17, color: colors.primary),
              label: Text(
                'Goal: ${dailyGoal}m',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              onPressed: () => _editDailyGoalDialog(context, ref, prefs),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (completedSessions.isEmpty && completedTasksCount == 0)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Not enough history yet',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'TaskMint never fabricates statistics. Complete a task or log a real focus session toward your $dailyGoal min daily goal to see study insights here.',
                            style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => context.push('/focus'),
                            icon: const Icon(Icons.timer_outlined),
                            label: const Text('Start focus session'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _editDailyGoalDialog(context, ref, prefs),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text('Change daily goal ($dailyGoal min)'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Dynamic Daily & Weekly Focus Goal Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Today’s Focus Goal',
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              TextButton.icon(
                                onPressed: () => _editDailyGoalDialog(context, ref, prefs),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Edit Goal'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$todayFocusMinutes of $dailyGoal recorded minutes',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              value: dailyGoal <= 0
                                  ? 0
                                  : (todayFocusMinutes / dailyGoal).clamp(0.0, 1.0),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'This week: $weekFocusMinutes / $weeklyGoal min',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                weeklyGoal <= 0
                                    ? '0%'
                                    : '${((weekFocusMinutes / weeklyGoal) * 100).clamp(0, 999).round()}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Key Metrics Grid
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          label: 'Completed tasks',
                          value: '$completedTasksCount',
                          icon: Icons.check_circle_outline,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricCard(
                          label: 'Overdue tasks',
                          value: '$overdueTasksCount',
                          icon: Icons.error_outline,
                          isError: overdueTasksCount > 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Transparent Streak Card
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.local_fire_department_outlined, color: colors.primary, size: 30),
                      title: Text(
                        '$streakDays ${streakDays == 1 ? 'day' : 'days'} streak',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Counted only on days with ≥ 25 recorded focus minutes.'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Study Time by Course
                  Text(
                    'Study time by course',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  if (sortedCourses.isEmpty)
                    const Card(
                      child: ListTile(
                        title: Text('No completed focus sessions yet'),
                        subtitle: Text('Start a focus timer to track minutes by subject.'),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            for (final entry in sortedCourses) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.key == '_general'
                                          ? 'General Study'
                                          : (subjectMap[entry.key]?.displayLabel ?? 'Course'),
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text('${entry.value} min'),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  minHeight: 7,
                                  value: totalFocusMinutes == 0
                                      ? 0
                                      : (entry.value / totalFocusMinutes).clamp(0.0, 1.0),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.isError = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: isError ? colors.error : colors.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isError ? colors.error : colors.onSurface,
                  ),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
