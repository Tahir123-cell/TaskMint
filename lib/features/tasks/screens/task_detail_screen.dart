import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../shared/widgets/priority_badge.dart';
import 'tasks_screen.dart';

class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final task = tasks.where((t) => t.id == taskId).firstOrNull;

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task detail')),
        body: const Center(child: Text('Task not found.')),
      );
    }

    final subject = subjects.where((s) => s.id == task.subjectId).firstOrNull;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final repo = ref.read(plannerRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          IconButton(
            tooltip: 'Edit task',
            onPressed: () => showTaskEditorSheet(context, ref, existing: task),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete task',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete task?'),
                  content: Text('Delete "${task.title}"? This action cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await repo.deleteTask(task.id);
                if (context.mounted) context.pop();
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (subject != null)
                  Text(
                    subject.displayLabel,
                    style: theme.textTheme.labelLarge?.copyWith(color: colors.primary),
                  ),
                const SizedBox(height: 4),
                Text(
                  task.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PriorityBadge(priority: task.priority),
                    Chip(label: Text(task.status.label)),
                    if (task.dueAt != null)
                      Chip(
                        avatar: const Icon(Icons.event, size: 16),
                        label: Text(
                          '${MaterialLocalizations.of(context).formatShortMonthDay(task.dueAt!.toLocal())} · '
                          '${TimeOfDay.fromDateTime(task.dueAt!.toLocal()).format(context)}',
                        ),
                      ),
                  ],
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(task.description, style: theme.textTheme.bodyLarge),
                    ),
                  ),
                ],
                if (task.subtasks.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Subtasks',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${task.completedSubtasksCount} of ${task.subtasks.length} done (${(task.subtaskProgress * 100).round()}%)',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: task.subtaskProgress,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < task.subtasks.length; i++)
                          CheckboxListTile(
                            value: task.subtasks[i].isCompleted,
                            title: Text(
                              task.subtasks[i].title,
                              style: TextStyle(
                                decoration: task.subtasks[i].isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            onChanged: (val) async {
                              final updatedSubs = List<SubtaskItem>.from(task.subtasks);
                              updatedSubs[i] = updatedSubs[i].copyWith(isCompleted: val ?? false);
                              await repo.upsertTask(task.copyWith(
                                subtasks: updatedSubs,
                                updatedAt: DateTime.now().toUtc(),
                              ));
                            },
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () async {
                    final now = DateTime.now().toUtc();
                    await repo.upsertTask(
                      task.isCompleted
                          ? task.copyWith(status: TaskStatus.open, clearCompletedAt: true, updatedAt: now)
                          : task.copyWith(status: TaskStatus.completed, completedAt: now, updatedAt: now),
                    );
                  },
                  icon: Icon(task.isCompleted ? Icons.replay : Icons.check),
                  label: Text(task.isCompleted ? 'Reopen task' : 'Mark complete'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => context.push('/focus?taskId=${task.id}'),
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Start focus session for this task'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
