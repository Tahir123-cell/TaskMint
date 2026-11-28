import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/subject.dart';

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final colors = Theme.of(context).colorScheme;
    final repo = ref.read(plannerRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Subjects & Courses')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: subjects.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No subjects yet. Tap + Add subject to organize your semester.'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final s = subjects[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(s.colorHex),
                            foregroundColor: Colors.white,
                            child: Text(
                              (s.courseCode.isNotEmpty ? s.courseCode : s.name)
                                  .substring(0, 1)
                                  .toUpperCase(),
                            ),
                          ),
                          title: Text(
                            s.displayLabel,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: s.isArchived ? colors.onSurfaceVariant : null,
                            ),
                          ),
                          subtitle: Text(
                            '${s.semester}${s.instructor.isNotEmpty ? ' · ${s.instructor}' : ''}${s.isArchived ? ' · Archived' : ''}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              if (action == 'edit') {
                                _showSubjectDialog(context, ref, existing: s);
                              } else if (action == 'archive') {
                                await repo.upsertSubject(
                                  s.copyWith(isArchived: !s.isArchived, updatedAt: DateTime.now().toUtc()),
                                );
                              } else if (action == 'delete') {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Delete subject?'),
                                    content: Text(
                                      'Deleting "${s.name}" will keep your tasks and notes safe (unlinked from this subject) and remove its timetable classes.',
                                    ),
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
                                if (ok == true) await repo.deleteSubject(s.id);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'archive',
                                child: Text(s.isArchived ? 'Unarchive' : 'Archive'),
                              ),
                              const PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubjectDialog(context, ref),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Add subject'),
      ),
    );
  }

  Future<void> _showSubjectDialog(BuildContext context, WidgetRef ref, {Subject? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.courseCode ?? '');
    final semCtrl = TextEditingController(text: existing?.semester ?? 'Fall 2026');
    final instCtrl = TextEditingController(text: existing?.instructor ?? '');
    var selectedColor = existing?.colorHex ?? AppColors.subjectPalette.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'New subject' : 'Edit subject',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Subject name *', hintText: 'Data Structures'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Course code', hintText: 'CS 201'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: semCtrl,
                  decoration: const InputDecoration(labelText: 'Semester', hintText: 'Fall 2026'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instCtrl,
                  decoration: const InputDecoration(labelText: 'Instructor (optional)'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final hex in AppColors.subjectPalette)
                      GestureDetector(
                        onTap: () => setModalState(() => selectedColor = hex),
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: Color(hex),
                          child: selectedColor == hex
                              ? const Icon(Icons.check, color: Colors.white, size: 18)
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final repo = ref.read(plannerRepositoryProvider);
                    final profileId = ref.read(activeProfileIdProvider);
                    final now = DateTime.now().toUtc();
                    final subject = existing == null
                        ? Subject(
                            id: repo.newId('sub'),
                            profileId: profileId,
                            name: nameCtrl.text.trim(),
                            courseCode: codeCtrl.text.trim(),
                            semester: semCtrl.text.trim().isEmpty ? 'Fall 2026' : semCtrl.text.trim(),
                            colorHex: selectedColor,
                            instructor: instCtrl.text.trim(),
                            createdAt: now,
                            updatedAt: now,
                          )
                        : existing.copyWith(
                            name: nameCtrl.text.trim(),
                            courseCode: codeCtrl.text.trim(),
                            semester: semCtrl.text.trim(),
                            colorHex: selectedColor,
                            instructor: instCtrl.text.trim(),
                            updatedAt: now,
                          );
                    await repo.upsertSubject(subject);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Save subject'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
