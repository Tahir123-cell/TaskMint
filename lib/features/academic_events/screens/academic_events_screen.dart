import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/academic_event.dart';
import '../../../domain/models/subject.dart';
import '../../../shared/widgets/countdown_pill.dart';

class AcademicEventsScreen extends ConsumerStatefulWidget {
  const AcademicEventsScreen({super.key});

  @override
  ConsumerState<AcademicEventsScreen> createState() => _AcademicEventsScreenState();
}

class _AcademicEventsScreenState extends ConsumerState<AcademicEventsScreen> {
  AcademicEventType? _filter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final events = ref.watch(academicEventsProvider).asData?.value ?? const <AcademicEvent>[];
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final subjectMap = {for (final s in subjects) s.id: s};
    final repo = ref.read(plannerRepositoryProvider);

    final filtered = _filter == null ? events : events.where((e) => e.type == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Assignments, Quizzes & Exams')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                      ),
                      const SizedBox(width: 8),
                      for (final t in AcademicEventType.values) ...[
                        ChoiceChip(
                          label: Text(t.label),
                          selected: _filter == t,
                          onSelected: (_) => setState(() => _filter = t),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(child: Text('No academic events yet. Tap + Add event.'))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final ev = filtered[index];
                            final sub = subjectMap[ev.subjectId];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${sub?.courseCode ?? ev.type.label} · ${ev.type.label}',
                                            style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                        CountdownPill(target: ev.startsAt),
                                        IconButton(
                                          tooltip: 'Delete event',
                                          icon: const Icon(Icons.delete_outline, size: 20),
                                          onPressed: () => repo.deleteEvent(ev.id),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      ev.title,
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${MaterialLocalizations.of(context).formatFullDate(ev.startsAt.toLocal())} · '
                                      '${TimeOfDay.fromDateTime(ev.startsAt.toLocal()).format(context)}',
                                      style: TextStyle(color: colors.onSurfaceVariant),
                                    ),
                                    if (ev.location.isNotEmpty) Text('Room: ${ev.location}'),
                                    if (ev.syllabusTopics.isNotEmpty) ...[
                                      const Divider(height: 20),
                                      const Text('Syllabus checklist', style: TextStyle(fontWeight: FontWeight.w600)),
                                      for (var i = 0; i < ev.syllabusTopics.length; i++)
                                        CheckboxListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          value: ev.syllabusTopics[i].covered,
                                          title: Text(ev.syllabusTopics[i].title),
                                          onChanged: (val) async {
                                            final next = List<SyllabusTopic>.from(ev.syllabusTopics);
                                            next[i] = next[i].copyWith(covered: val ?? false);
                                            await repo.upsertEvent(ev.copyWith(
                                              syllabusTopics: next,
                                              updatedAt: DateTime.now().toUtc(),
                                            ));
                                          },
                                        ),
                                    ],
                                  ],
                                ),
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
        onPressed: () => _showAddEventSheet(context, subjects),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Add event'),
      ),
    );
  }

  Future<void> _showAddEventSheet(BuildContext context, List<Subject> subjects) async {
    final activeSubjects = subjects.where((s) => !s.isArchived).toList();
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final syllabusCtrl = TextEditingController();
    var type = AcademicEventType.exam;
    String? subjectId = activeSubjects.isEmpty ? null : activeSubjects.first.id;
    var startsAt = DateTime.now().add(const Duration(days: 3));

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
                  'New academic event',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SegmentedButton<AcademicEventType>(
                  segments: const [
                    ButtonSegment(value: AcademicEventType.assignment, label: Text('Assignment')),
                    ButtonSegment(value: AcademicEventType.quiz, label: Text('Quiz')),
                    ButtonSegment(value: AcademicEventType.exam, label: Text('Exam')),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setModalState(() => type = v.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *', hintText: 'Linear Algebra Midterm'),
                ),
                const SizedBox(height: 10),
                if (activeSubjects.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: subjectId,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('No subject')),
                      for (final s in activeSubjects)
                        DropdownMenuItem<String?>(value: s.id, child: Text(s.displayLabel)),
                    ],
                    onChanged: (v) => setModalState(() => subjectId = v),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: startsAt,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                    );
                    if (d == null || !ctx.mounted) return;
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(startsAt),
                    );
                    setModalState(() {
                      startsAt = DateTime(d.year, d.month, d.day, t?.hour ?? 9, t?.minute ?? 0);
                    });
                  },
                  icon: const Icon(Icons.event),
                  label: Text(
                    '${MaterialLocalizations.of(ctx).formatShortMonthDay(startsAt)} · ${TimeOfDay.fromDateTime(startsAt).format(ctx)}',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: 'Room / Hall (optional)', hintText: 'Hall C · Seat B-14'),
                ),

                const SizedBox(height: 10),
                TextField(
                  controller: syllabusCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Syllabus topics (comma-separated)',
                    hintText: 'Vectors, Eigenvalues, Orthogonality',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    final repo = ref.read(plannerRepositoryProvider);
                    final profileId = ref.read(activeProfileIdProvider);
                    final now = DateTime.now().toUtc();
                    final topics = syllabusCtrl.text
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .map((e) => SyllabusTopic(title: e))
                        .toList();
                    await repo.upsertEvent(AcademicEvent(
                      id: repo.newId('ev'),
                      profileId: profileId,
                      subjectId: subjectId,
                      type: type,
                      title: titleCtrl.text.trim(),
                      startsAt: startsAt.toUtc(),
                      location: locCtrl.text.trim(),
                      gradeWeight: '',
                      syllabusTopics: topics,
                      createdAt: now,
                      updatedAt: now,
                    ));
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Save event'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
