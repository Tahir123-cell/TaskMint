import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/academic_event.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../domain/models/timetable_entry.dart';
import '../../../domain/services/planner_services.dart';
import '../../tasks/screens/tasks_screen.dart';

enum _CalendarMode { day, week, month, agenda }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  _CalendarMode _mode = _CalendarMode.day;
  DateTime _selectedDate = DateTime.now();

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final events = ref.watch(academicEventsProvider).asData?.value ?? const <AcademicEvent>[];
    final timetable = ref.watch(timetableProvider).asData?.value ?? const <TimetableEntry>[];
    final sessions = ref.watch(studySessionsProvider).asData?.value ?? const <StudySession>[];
    final subjectMap = {for (final s in subjects) s.id: s};
    final taskMap = {for (final t in tasks) t.id: t};

    final plannedSessions = sessions
        .where((s) => s.status == StudySessionStatus.planned)
        .toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final dayPlannedSessions = plannedSessions
        .where((s) => _sameDay(s.startedAt.toLocal(), _selectedDate))
        .toList();

    final dayClasses = timetable.where((t) => t.weekday == _selectedDate.weekday).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final dayTasks = tasks
        .where((t) => t.dueAt != null && _sameDay(t.dueAt!.toLocal(), _selectedDate))
        .toList();
    final dayEvents = events
        .where((e) => _sameDay(e.startsAt.toLocal(), _selectedDate))
        .toList();
    final gaps = PlannerServices.detectFreeGaps(timetable, weekday: _selectedDate.weekday);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          IconButton(
            tooltip: 'Pick date',
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2024),
                lastDate: DateTime(2035),
              );
              if (picked != null) setState(() => _selectedDate = picked);
            },
            icon: const Icon(Icons.date_range_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                SegmentedButton<_CalendarMode>(
                  segments: const [
                    ButtonSegment(value: _CalendarMode.day, label: Text('Day')),
                    ButtonSegment(value: _CalendarMode.week, label: Text('Week')),
                    ButtonSegment(value: _CalendarMode.month, label: Text('Month')),
                    ButtonSegment(value: _CalendarMode.agenda, label: Text('Agenda')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (v) => setState(() => _mode = v.first),
                ),
                const SizedBox(height: 14),

                if (_mode == _CalendarMode.day || _mode == _CalendarMode.week) ...[
                  _WeekStrip(
                    selectedDate: _selectedDate,
                    onSelect: (d) => setState(() => _selectedDate = d),
                  ),
                  const SizedBox(height: 16),
                ] else if (_mode == _CalendarMode.month) ...[
                  _MonthGrid(
                    selectedDate: _selectedDate,
                    tasks: tasks,
                    events: events,
                    plannedSessions: plannedSessions,
                    onSelect: (d) => setState(() => _selectedDate = d),
                  ),
                  const SizedBox(height: 16),
                ],

                if (_mode == _CalendarMode.agenda) ...[
                  Text(
                    'Upcoming Schedule',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  if (events.isEmpty &&
                      plannedSessions.isEmpty &&
                      tasks.where((t) => t.dueAt != null && !t.isCompleted).isEmpty)
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.event_available),
                        title: Text('No dated items scheduled'),
                        subtitle: Text('Add a task with a due date, event, or study plan.'),
                      ),
                    )
                  else ...[
                    for (final s in plannedSessions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
                            title: Text(
                              taskMap[s.taskId]?.title ??
                                  subjectMap[s.subjectId]?.displayLabel ??
                                  'Planned Study Session',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Study Plan · ${MaterialLocalizations.of(context).formatShortMonthDay(s.startedAt.toLocal())} · '
                              '${TimeOfDay.fromDateTime(s.startedAt.toLocal()).format(context)} (${s.plannedMinutes} min)',
                            ),
                            trailing: FilledButton.tonal(
                              onPressed: () => _openPlannedFocus(context, s),
                              child: const Text('Start'),
                            ),
                          ),
                        ),
                      ),
                    for (final e in events)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.school_outlined, color: colors.primary),
                            title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${e.type.label} · ${MaterialLocalizations.of(context).formatShortMonthDay(e.startsAt.toLocal())}',
                            ),
                            onTap: () => context.push('/events'),
                          ),
                        ),
                      ),
                    for (final t in tasks.where((t) => t.dueAt != null && !t.isCompleted))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.check_box_outlined, color: colors.primary),
                            title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              'Task · Due ${MaterialLocalizations.of(context).formatShortMonthDay(t.dueAt!.toLocal())}',
                            ),
                            onTap: () => context.push('/tasks/${t.id}'),
                          ),
                        ),
                      ),
                  ],
                ] else ...[
                  Text(
                    MaterialLocalizations.of(context).formatFullDate(_selectedDate),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),

                  // Classes
                  if (dayClasses.isNotEmpty) ...[
                    Text('Classes', style: theme.textTheme.labelLarge?.copyWith(color: colors.primary)),
                    const SizedBox(height: 6),
                    for (final c in dayClasses)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.schedule, color: colors.primary),
                            title: Text(
                              subjectMap[c.subjectId]?.displayLabel ?? 'Class',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              c.location.isEmpty ? c.formattedRange : '${c.formattedRange} · ${c.location}',
                            ),
                            onTap: () => context.push('/timetable'),
                          ),
                        ),
                      ),
                  ],

                  // Free study gap detection
                  if (gaps.isNotEmpty) ...[
                    for (final gap in gaps)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          color: colors.primaryContainer,
                          child: ListTile(
                            leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
                            title: Text(
                              gap.formattedWindow,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text('Free study window between lectures'),
                            trailing: FilledButton(
                              onPressed: () => context.push('/focus'),
                              child: const Text('Focus'),
                            ),
                          ),
                        ),
                      ),
                  ],

                  // Academic Events
                  if (dayEvents.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Academic Events', style: theme.textTheme.labelLarge?.copyWith(color: colors.primary)),
                    const SizedBox(height: 6),
                    for (final e in dayEvents)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.school_outlined, color: colors.primary),
                            title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${e.type.label}${e.location.isNotEmpty ? ' · ${e.location}' : ''}',
                            ),
                            onTap: () => context.push('/events'),
                          ),
                        ),
                      ),
                  ],

                  // Tasks due on selected date
                  if (dayTasks.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Tasks Due', style: theme.textTheme.labelLarge?.copyWith(color: colors.primary)),
                    const SizedBox(height: 6),
                    for (final t in dayTasks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(
                              t.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: colors.primary,
                            ),
                            title: Text(t.title),
                            subtitle: Text(subjectMap[t.subjectId]?.displayLabel ?? t.priority.label),
                            onTap: () => context.push('/tasks/${t.id}'),
                          ),
                        ),
                      ),
                  ],

                  // Planned Study Blocks (from Study Planner)
                  if (dayPlannedSessions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Planned Study Blocks',
                      style: theme.textTheme.labelLarge?.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: 6),
                    for (final s in dayPlannedSessions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
                            title: Text(
                              taskMap[s.taskId]?.title ??
                                  subjectMap[s.subjectId]?.displayLabel ??
                                  'Planned Study Session',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${TimeOfDay.fromDateTime(s.startedAt.toLocal()).format(context)} · ${s.plannedMinutes} min',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton.tonal(
                                  onPressed: () => _openPlannedFocus(context, s),
                                  child: const Text('Start'),
                                ),
                                IconButton(
                                  tooltip: 'Remove planned session',
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => ref
                                      .read(plannerRepositoryProvider)
                                      .deleteStudySession(s.id),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],

                  if (dayClasses.isEmpty &&
                      dayEvents.isEmpty &&
                      dayTasks.isEmpty &&
                      dayPlannedSessions.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 34, color: colors.onSurfaceVariant),
                            const SizedBox(height: 8),
                            const Text('Nothing scheduled for this day'),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => showTaskEditorSheet(
                                context,
                                ref,
                                initialDueDate: DateTime(
                                  _selectedDate.year,
                                  _selectedDate.month,
                                  _selectedDate.day,
                                  17,
                                  0,
                                ),
                              ),
                              icon: const Icon(Icons.add),
                              label: const Text('Add task for this day'),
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
    );
  }

  void _openPlannedFocus(BuildContext context, StudySession session) {
    final params = <String, String>{
      'sessionId': session.id,
      'minutes': '${session.plannedMinutes}',
      'taskId': ?session.taskId,
      'subjectId': ?session.subjectId,
    };
    context.push(Uri(path: '/focus', queryParameters: params).toString());
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.selectedDate,
    required this.tasks,
    required this.events,
    required this.plannedSessions,
    required this.onSelect,
  });

  final DateTime selectedDate;
  final List<TaskItem> tasks;
  final List<AcademicEvent> events;
  final List<StudySession> plannedSessions;
  final ValueChanged<DateTime> onSelect;

  bool _hasItemsOn(DateTime day) {
    final hasTask = tasks.any((t) {
      if (t.dueAt == null) return false;
      final d = t.dueAt!.toLocal();
      return d.year == day.year && d.month == day.month && d.day == day.day;
    });
    if (hasTask) return true;
    final hasEvent = events.any((e) {
      final d = e.startsAt.toLocal();
      return d.year == day.year && d.month == day.month && d.day == day.day;
    });
    if (hasEvent) return true;
    return plannedSessions.any((s) {
      final d = s.startedAt.toLocal();
      return d.year == day.year && d.month == day.month && d.day == day.day;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstOfMonth = DateTime(selectedDate.year, selectedDate.month, 1);
    final daysInMonth = DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 1
    final totalCells = ((leadingEmpty + daysInMonth) / 7).ceil() * 7;
    final today = DateTime.now();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => onSelect(DateTime(selectedDate.year, selectedDate.month - 1, 1)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  MaterialLocalizations.of(context).formatMonthYear(selectedDate),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => onSelect(DateTime(selectedDate.year, selectedDate.month + 1, 1)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var d = 1; d <= 7; d++)
                  Expanded(
                    child: Center(
                      child: Text(
                        TimetableEntry.weekdayShort(d),
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                final dayNum = index - leadingEmpty + 1;
                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const SizedBox.shrink();
                }
                final date = DateTime(selectedDate.year, selectedDate.month, dayNum);
                final isSelected = date.year == selectedDate.year &&
                    date.month == selectedDate.month &&
                    date.day == selectedDate.day;
                final isToday = date.year == today.year &&
                    date.month == today.month &&
                    date.day == today.day;
                final hasDots = _hasItemsOn(date);

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelect(date),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primary
                          : isToday
                              ? colors.primaryContainer
                              : null,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected || isToday ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected
                                ? colors.onPrimary
                                : isToday
                                    ? colors.onPrimaryContainer
                                    : colors.onSurface,
                          ),
                        ),
                        if (hasDots)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? colors.onPrimary : colors.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.selectedDate, required this.onSelect});

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final monday = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = monday.add(Duration(days: i));
                final isSelected = day.year == selectedDate.year &&
                    day.month == selectedDate.month &&
                    day.day == selectedDate.day;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onSelect(day),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? colors.primary : colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? colors.primary : colors.outlineVariant,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            TimetableEntry.weekdayShort(day.weekday),
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isSelected ? colors.onPrimary : colors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}