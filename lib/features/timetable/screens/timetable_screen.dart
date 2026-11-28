import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/timetable_entry.dart';
import '../../../domain/services/planner_services.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  int _weekday = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final entries = ref.watch(timetableProvider).asData?.value ?? const <TimetableEntry>[];
    final subjectMap = {for (final s in subjects) s.id: s};

    final dayEntries = entries.where((e) => e.weekday == _weekday).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final gaps = PlannerServices.detectFreeGaps(entries, weekday: _weekday);

    return Scaffold(
      appBar: AppBar(title: const Text('Class Timetable')),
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
                      for (var d = 1; d <= 7; d++) ...[
                        ChoiceChip(
                          label: Text(TimetableEntry.weekdayShort(d)),
                          selected: _weekday == d,
                          onSelected: (_) => setState(() => _weekday = d),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      if (dayEntries.isEmpty)
                        Card(
                          child: ListTile(
                            leading: Icon(Icons.free_breakfast_outlined, color: colors.primary),
                            title: Text('No classes on ${TimetableEntry.weekdayName(_weekday)}'),
                            subtitle: const Text('Tap + Add class to schedule your timetable.'),
                          ),
                        )
                      else
                        for (final e in dayEntries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                leading: Icon(Icons.schedule, color: colors.primary),
                                title: Text(
                                  subjectMap[e.subjectId]?.displayLabel ?? 'Class',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  e.location.isEmpty ? e.formattedRange : '${e.formattedRange} · ${e.location}',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Delete class',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () =>
                                      ref.read(plannerRepositoryProvider).deleteTimetableEntry(e.id),
                                ),
                              ),
                            ),
                          ),
                      if (gaps.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        for (final g in gaps)
                          Card(
                            color: colors.primaryContainer,
                            child: ListTile(
                              leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
                              title: Text(g.formattedWindow, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: const Text('Suggested: Review notes or run a focus block'),
                              trailing: FilledButton(
                                onPressed: () => context.push('/focus'),
                                child: const Text('Study'),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddClassSheet(context, subjects, entries),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Add class'),
      ),
    );
  }

  Future<void> _showAddClassSheet(
    BuildContext context,
    List<Subject> subjects,
    List<TimetableEntry> existing,
  ) async {
    final activeSubjects = subjects.where((s) => !s.isArchived).toList();
    if (activeSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one subject first.')),
      );
      return;
    }

    var subjectId = activeSubjects.first.id;
    var start = const TimeOfDay(hour: 9, minute: 0);
    var end = const TimeOfDay(hour: 10, minute: 0);
    final locCtrl = TextEditingController();
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final startMin = start.hour * 60 + start.minute;
          final endMin = end.hour * 60 + end.minute;
          final overlaps = PlannerServices.findOverlaps(
            existing,
            weekday: _weekday,
            startMinutes: startMin,
            endMinutes: endMin,
          );

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add ${TimetableEntry.weekdayName(_weekday)} class',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: subjectId,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [
                    for (final s in activeSubjects)
                      DropdownMenuItem(value: s.id, child: Text(s.displayLabel)),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => subjectId = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(context: ctx, initialTime: start);
                          if (picked != null) setModalState(() => start = picked);
                        },
                        child: Text('Start: ${start.format(ctx)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(context: ctx, initialTime: end);
                          if (picked != null) setModalState(() => end = picked);
                        },
                        child: Text('End: ${end.format(ctx)}'),
                      ),
                    ),
                  ],
                ),
                if (overlaps.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Warning: Overlaps with ${overlaps.length} existing class(es).',
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: 'Room / Lab (optional)', hintText: 'Lab B'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (endMin <= startMin) {
                      setModalState(() => error = 'End time must be after start time.');
                      return;
                    }
                    final repo = ref.read(plannerRepositoryProvider);
                    final profileId = ref.read(activeProfileIdProvider);
                    final now = DateTime.now().toUtc();
                    await repo.upsertTimetableEntry(TimetableEntry(
                      id: repo.newId('tt'),
                      profileId: profileId,
                      subjectId: subjectId,
                      weekday: _weekday,
                      startMinutes: startMin,
                      endMinutes: endMin,
                      location: locCtrl.text.trim(),
                      createdAt: now,
                      updatedAt: now,
                    ));
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Save class'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
