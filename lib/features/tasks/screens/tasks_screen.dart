import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../shared/widgets/priority_badge.dart';

enum _TaskSegment { today, upcoming, overdue, all, completed }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  _TaskSegment _segment = _TaskSegment.all;
  String _query = '';
  TaskPriority? _priorityFilter;
  String? _subjectFilterId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();

    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final subjectMap = {for (final s in subjects) s.id: s};

    final filtered = tasks.where((t) {
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        if (!t.title.toLowerCase().contains(q) && !t.description.toLowerCase().contains(q)) {
          return false;
        }
      }
      if (_priorityFilter != null && t.priority != _priorityFilter) return false;
      if (_subjectFilterId != null && t.subjectId != _subjectFilterId) return false;

      return switch (_segment) {
        _TaskSegment.today => !t.isCompleted && t.isDueToday(now),
        _TaskSegment.upcoming =>
          !t.isCompleted && t.dueAt != null && t.dueAt!.isAfter(now) && !t.isDueToday(now),
        _TaskSegment.overdue => t.isOverdue(now),
        _TaskSegment.all => !t.isCompleted,
        _TaskSegment.completed => t.isCompleted,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          if (_priorityFilter != null || _subjectFilterId != null || _query.isNotEmpty)
            TextButton(
              onPressed: () => setState(() {
                _priorityFilter = null;
                _subjectFilterId = null;
                _query = '';
              }),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search tasks…',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final seg in _TaskSegment.values) ...[
                        ChoiceChip(
                          label: Text(_segmentLabel(seg)),
                          selected: _segment == seg,
                          onSelected: (_) => setState(() => _segment = seg),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final p in TaskPriority.values) ...[
                        FilterChip(
                          label: Text(p.label),
                          selected: _priorityFilter == p,
                          onSelected: (sel) => setState(() => _priorityFilter = sel ? p : null),
                        ),
                        const SizedBox(width: 6),
                      ],
                      for (final s in subjects.where((e) => !e.isArchived)) ...[
                        FilterChip(
                          label: Text(s.courseCode.isNotEmpty ? s.courseCode : s.name),
                          selected: _subjectFilterId == s.id,
                          onSelected: (sel) => setState(() => _subjectFilterId = sel ? s.id : null),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.task_alt, size: 42, color: colors.onSurfaceVariant),
                                const SizedBox(height: 10),
                                Text(
                                  'No tasks in this view',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap + Add task to create a coursework item.',
                                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final task = filtered[index];
                            final subject = subjectMap[task.subjectId];
                            final overdue = task.isOverdue(now);
                            return Card(
                              child: ListTile(
                                onTap: () => context.push('/tasks/${task.id}'),
                                leading: IconButton(
                                  tooltip: task.isCompleted ? 'Reopen task' : 'Complete task',
                                  onPressed: () => _toggleComplete(task),
                                  icon: Icon(
                                    task.isCompleted
                                        ? Icons.check_circle
                                        : Icons.radio_button_unchecked,
                                    color: colors.primary,
                                  ),
                                ),
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      PriorityBadge(priority: task.priority),
                                      if (subject != null)
                                        Text(subject.courseCode.isNotEmpty
                                            ? subject.courseCode
                                            : subject.name),
                                      if (task.dueAt != null)
                                        Text(
                                          MaterialLocalizations.of(context)
                                              .formatShortMonthDay(task.dueAt!.toLocal()),
                                          style: TextStyle(
                                            color: overdue ? colors.error : colors.onSurfaceVariant,
                                            fontWeight: overdue ? FontWeight.w600 : FontWeight.normal,
                                          ),
                                        ),
                                      if (task.subtasks.isNotEmpty)
                                        Text(
                                          '${task.completedSubtasksCount}/${task.subtasks.length} subtasks',
                                          style: TextStyle(color: colors.onSurfaceVariant),
                                        ),
                                    ],
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                              ),
                            );
                          },
                        ),
                ),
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

  Future<void> _toggleComplete(TaskItem task) async {
    final repo = ref.read(plannerRepositoryProvider);
    final now = DateTime.now().toUtc();
    final updated = task.isCompleted
        ? task.copyWith(status: TaskStatus.open, clearCompletedAt: true, updatedAt: now)
        : task.copyWith(status: TaskStatus.completed, completedAt: now, updatedAt: now);
    await repo.upsertTask(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(updated.isCompleted ? 'Task completed' : 'Task reopened'),
        action: SnackBarAction(label: 'Undo', onPressed: () => repo.upsertTask(task)),
      ),
    );
  }

  String _segmentLabel(_TaskSegment seg) => switch (seg) {
        _TaskSegment.today => 'Today',
        _TaskSegment.upcoming => 'Upcoming',
        _TaskSegment.overdue => 'Overdue',
        _TaskSegment.all => 'All Open',
        _TaskSegment.completed => 'Completed',
      };
}

Future<void> showTaskEditorSheet(
  BuildContext context,
  WidgetRef ref, {
  TaskItem? existing,
  DateTime? initialDueDate,
}) async {
  final subjects = ref.read(subjectsProvider).asData?.value ?? const <Subject>[];
  final activeSubjects = subjects.where((s) => !s.isArchived).toList();

  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  final subtaskCtrl = TextEditingController();

  var priority = existing?.priority ?? TaskPriority.medium;
  String? subjectId = existing?.subjectId;
  DateTime? dueAt = existing?.dueAt?.toLocal() ?? initialDueDate;
  final subtasks = List<SubtaskItem>.from(existing?.subtasks ?? const []);
  String? error;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        existing == null ? 'New task' : 'Edit task',
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    autofocus: existing == null,
                    decoration: InputDecoration(
                      labelText: 'Task title *',
                      hintText: 'e.g. Trace binary search',
                      errorText: error,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notes / description',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: activeSubjects.any((s) => s.id == subjectId) ? subjectId : null,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('No subject')),
                      for (final s in activeSubjects)
                        DropdownMenuItem<String?>(value: s.id, child: Text(s.displayLabel)),
                    ],
                    onChanged: (v) => setModalState(() => subjectId = v),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final p in TaskPriority.values)
                        ChoiceChip(
                          label: Text(p.label),
                          selected: priority == p,
                          onSelected: (_) => setModalState(() => priority = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final pickedDate = await showDatePicker(
                              context: ctx,
                              initialDate: dueAt ?? DateTime.now(),
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2035),
                            );
                            if (pickedDate == null || !ctx.mounted) return;
                            final pickedTime = await showTimePicker(
                              context: ctx,
                              initialTime: dueAt != null
                                  ? TimeOfDay.fromDateTime(dueAt!)
                                  : const TimeOfDay(hour: 17, minute: 0),
                            );
                            setModalState(() {
                              dueAt = DateTime(
                                pickedDate.year,
                                pickedDate.month,
                                pickedDate.day,
                                pickedTime?.hour ?? 17,
                                pickedTime?.minute ?? 0,
                              );
                            });
                          },
                          icon: const Icon(Icons.event),
                          label: Text(
                            dueAt == null
                                ? 'Set due date'
                                : '${MaterialLocalizations.of(ctx).formatShortMonthDay(dueAt!)} · ${TimeOfDay.fromDateTime(dueAt!).format(ctx)}',
                          ),
                        ),
                      ),
                      if (dueAt != null)
                        IconButton(
                          tooltip: 'Clear due date',
                          onPressed: () => setModalState(() => dueAt = null),
                          icon: const Icon(Icons.clear),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: subtaskCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Add checklist subtask',
                            hintText: 'e.g. Review lecture slides',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: () {
                          final text = subtaskCtrl.text.trim();
                          if (text.isEmpty) return;
                          setModalState(() {
                            subtasks.add(SubtaskItem(
                              id: 'st_${DateTime.now().microsecondsSinceEpoch}',
                              title: text,
                            ));
                            subtaskCtrl.clear();
                          });
                        },
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  if (subtasks.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    for (var i = 0; i < subtasks.length; i++)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.subdirectory_arrow_right, size: 18),
                        title: Text(subtasks[i].title),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setModalState(() => subtasks.removeAt(i)),
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) {
                        setModalState(() => error = 'Task title is required.');
                        return;
                      }
                      final repo = ref.read(plannerRepositoryProvider);
                      final profileId = ref.read(activeProfileIdProvider);
                      final now = DateTime.now().toUtc();
                      final item = existing == null
                          ? TaskItem(
                              id: repo.newId('task'),
                              profileId: profileId,
                              subjectId: subjectId,
                              title: title,
                              description: descCtrl.text.trim(),
                              priority: priority,
                              dueAt: dueAt?.toUtc(),
                              subtasks: subtasks,
                              createdAt: now,
                              updatedAt: now,
                            )
                          : existing.copyWith(
                              subjectId: subjectId,
                              clearSubject: subjectId == null,
                              title: title,
                              description: descCtrl.text.trim(),
                              priority: priority,
                              dueAt: dueAt?.toUtc(),
                              clearDueAt: dueAt == null,
                              subtasks: subtasks,
                              updatedAt: now,
                            );
                      await repo.upsertTask(item);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(existing == null ? 'Save task' : 'Update task'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
