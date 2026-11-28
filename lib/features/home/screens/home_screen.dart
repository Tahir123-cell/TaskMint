import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/academic_event.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../domain/models/timetable_entry.dart';
import '../../../domain/models/user_preferences.dart';
import '../../../shared/widgets/next_class_card.dart';
import '../../../shared/widgets/countdown_pill.dart';
import '../../../shared/widgets/priority_badge.dart';
import '../../profile/screens/profile_screen.dart';
import '../../tasks/screens/tasks_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _editDailyGoalDialog(
    BuildContext context,
    WidgetRef ref,
    UserPreferences currentPrefs,
  ) async {
    int selectedMinutes = currentPrefs.dailyGoalMinutes.clamp(10, 720);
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
                'Choose a quick target or enter custom minutes:',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in const [25, 45, 60, 90, 120, 180, 240])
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
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(now);

    final prefs = ref.watch(userPreferencesProvider).asData?.value;
    final avatarBytes = ref.watch(profileAvatarProvider).asData?.value;
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final events = ref.watch(academicEventsProvider).asData?.value ?? const <AcademicEvent>[];
    final timetable = ref.watch(timetableProvider).asData?.value ?? const <TimetableEntry>[];
    final sessions = ref.watch(studySessionsProvider).asData?.value ?? const <StudySession>[];

    final subjectMap = {for (final s in subjects) s.id: s};
    final activeSubjects = subjects.where((s) => !s.isArchived).toList();
    final isBrandNew = subjects.isEmpty && tasks.isEmpty && events.isEmpty;

    final overdueTasks = tasks.where((t) => t.isOverdue(now)).toList();
    final todayTasks = tasks.where((t) => t.isDueToday(now)).toList();
    final openTodayTasks = todayTasks.where((t) => !t.isCompleted).toList();
    final completedTodayCount = todayTasks.where((t) => t.isCompleted).length;

    final upcomingEvents = events
        .where((e) => e.status != AcademicEventStatus.completed && e.startsAt.isAfter(now.subtract(const Duration(hours: 2))))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

    final todayFocusMinutes = sessions.where((s) {
      if (s.status != StudySessionStatus.completed) return false;
      final d = (s.completedAt ?? s.startedAt).toLocal();
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).fold<int>(0, (sum, s) => sum + s.actualMinutes);

    final dailyGoal = prefs?.dailyGoalMinutes ?? 50;
    final displayName = prefs?.displayName ?? '';
    final greeting = _greetingFor(now, displayName);
    final initials = profileInitials(displayName);

    // Find next class today
    final nowMinutes = now.hour * 60 + now.minute;
    final todayClasses = timetable.where((e) => e.weekday == now.weekday).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    TimetableEntry? nextClass;
    for (final c in todayClasses) {
      if (c.endMinutes >= nowMinutes) {
        nextClass = c;
        break;
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                // Top Header with Date, Greeting & Tappable Persistent Profile Avatar
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateLabel,
                            style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isBrandNew && displayName.trim().isEmpty
                                ? 'Welcome to TaskMint'
                                : greeting,
                            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: 'Profile & Settings',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => context.go('/profile'),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: colors.primaryContainer,
                          foregroundColor: colors.onPrimaryContainer,
                          backgroundImage:
                              avatarBytes != null ? MemoryImage(avatarBytes) : null,
                          child: avatarBytes == null
                              ? (initials.isNotEmpty
                                  ? Text(
                                      initials,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    )
                                  : const Icon(Icons.person_outline))
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Chip(
                      avatar: Icon(
                        prefs?.accountEmail == null ? Icons.person_outline : Icons.cloud_done_outlined,
                        size: 18,
                        color: colors.onPrimaryContainer,
                      ),
                      label: Text(
                        prefs?.accountEmail == null ? 'Guest planner · Local' : prefs!.accountEmail!,
                      ),
                      backgroundColor: colors.primaryContainer,
                      shape: const StadiumBorder(),
                      side: BorderSide.none,
                    ),
                    if (activeSubjects.isNotEmpty)
                      Text(
                        '${activeSubjects.length} subjects active',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // First-Time Guest Welcome Card
                if (isBrandNew)
                  Card(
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
                          const SizedBox(height: 14),
                          Text(
                            'Plan your semester',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Add a task or your first subject to see upcoming classes, deadlines, and daily focus here.',
                            style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => showTaskEditorSheet(context, ref),
                            child: const Text('Add your first task'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () => context.push('/subjects'),
                            child: const Text('Add a subject'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () async {
                              final profileId = ref.read(activeProfileIdProvider);
                              await ref.read(plannerRepositoryProvider).seedSampleSemester(profileId);
                            },
                            child: const Text('Or load sample semester data'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // 1. Overdue Alert Banner
                  if (overdueTasks.isNotEmpty) ...[
                    Card(
                      child: ListTile(
                        onTap: () => context.go('/tasks'),
                        leading: Icon(Icons.error_outline, color: colors.error),
                        title: Text(
                          '${overdueTasks.length} overdue ${overdueTasks.length == 1 ? 'task' : 'tasks'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.errorContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Overdue',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onErrorContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 2. Next Class Card
                  if (nextClass != null) ...[
                    NextClassCard(
                      heading:
                          'Next class · ${subjectMap[nextClass.subjectId]?.courseCode ?? 'Class'}',
                      courseName: subjectMap[nextClass.subjectId]?.name ?? 'Scheduled Class',
                      startsInLabel: nextClass.startMinutes <= nowMinutes
                          ? 'In progress'
                          : 'In ${nextClass.startMinutes - nowMinutes} min',
                      scheduleLabel: nextClass.location.isEmpty
                          ? nextClass.formattedRange
                          : '${nextClass.formattedRange} · ${nextClass.location}',
                      onTap: () => context.push('/timetable'),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // 3. Today's Tasks
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Today’s tasks',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$completedTodayCount of ${todayTasks.length} done',
                            style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => context.go('/tasks'),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (openTodayTasks.isEmpty)
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.check_circle_outline, color: colors.primary),
                        title: const Text('All caught up for today'),
                        subtitle: const Text('Tap + Add task to capture something new.'),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < openTodayTasks.take(3).length; i++) ...[
                            if (i > 0) Divider(height: 1, color: colors.outlineVariant),
                            _HomeTaskTile(
                              task: openTodayTasks[i],
                              subject: subjectMap[openTodayTasks[i].subjectId],
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),

                  // 4. Upcoming Academic Deadlines
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Upcoming deadlines',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      TextButton(
                        onPressed: () => context.push('/events'),
                        child: const Text('Manage'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (upcomingEvents.isEmpty)
                    Card(
                      child: ListTile(
                        onTap: () => context.push('/events'),
                        leading: Icon(Icons.event_available_outlined, color: colors.primary),
                        title: const Text('No upcoming exams or assignments'),
                        subtitle: const Text('Tap to schedule an assignment, quiz, or exam.'),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < upcomingEvents.take(3).length; i++) ...[
                            if (i > 0) Divider(height: 1, color: colors.outlineVariant),
                            ListTile(
                              onTap: () => context.push('/events'),
                              leading: Icon(
                                upcomingEvents[i].type == AcademicEventType.exam
                                    ? Icons.school_outlined
                                    : upcomingEvents[i].type == AcademicEventType.quiz
                                        ? Icons.quiz_outlined
                                        : Icons.assignment_outlined,
                                color: colors.primary,
                              ),
                              title: Text(
                                upcomingEvents[i].title,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${subjectMap[upcomingEvents[i].subjectId]?.courseCode ?? upcomingEvents[i].type.label} · '
                                '${MaterialLocalizations.of(context).formatShortMonthDay(upcomingEvents[i].startsAt.toLocal())}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CountdownPill(target: upcomingEvents[i].startsAt),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),

                  // 5. Dynamic Daily Focus Bar + Editable Goal + Start Focus
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                final profileId = ref.read(activeProfileIdProvider);
                                final currentPrefs = prefs ?? UserPreferences(profileId: profileId);
                                _editDailyGoalDialog(context, ref, currentPrefs);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.timer_outlined, size: 18, color: colors.onSurfaceVariant),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            '$todayFocusMinutes of $dailyGoal focus min',
                                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(Icons.edit_outlined, size: 15, color: colors.primary),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        minHeight: 6,
                                        value: dailyGoal <= 0 ? 0 : (todayFocusMinutes / dailyGoal).clamp(0.0, 1.0),
                                        backgroundColor: colors.surfaceContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () => context.push('/focus'),
                            child: const Text('Start focus'),
                          ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTaskEditorSheet(context, ref),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
    );
  }

  String _greetingFor(DateTime now, String name) {
    final base = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return name.trim().isEmpty ? base : '$base, ${name.trim()}';
  }
}

class _HomeTaskTile extends ConsumerWidget {
  const _HomeTaskTile({required this.task, this.subject});

  final TaskItem task;
  final Subject? subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final subParts = <String>[
      if (subject != null) subject!.courseCode.isNotEmpty ? subject!.courseCode : subject!.name,
      if (task.dueAt != null)
        'Due ${TimeOfDay.fromDateTime(task.dueAt!.toLocal()).format(context)}',
      if (task.subtasks.isNotEmpty)
        '${task.completedSubtasksCount} of ${task.subtasks.length} items done',
    ];

    return ListTile(
      leading: IconButton(
        tooltip: 'Complete task',
        onPressed: () async {
          final repo = ref.read(plannerRepositoryProvider);
          final updated = task.copyWith(
            status: TaskStatus.completed,
            completedAt: DateTime.now().toUtc(),
            updatedAt: DateTime.now().toUtc(),
          );
          await repo.upsertTask(updated);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Completed "${task.title}"'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => repo.upsertTask(task),
              ),
            ),
          );
        },
        icon: Icon(Icons.radio_button_unchecked, color: colors.primary),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 6),
          PriorityBadge(priority: task.priority),
        ],
      ),
      subtitle: subParts.isEmpty ? null : Text(subParts.join(' · ')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/tasks/${task.id}'),
    );
  }
}