import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/academic_event.dart';
import '../../../domain/models/note_item.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../domain/models/timetable_entry.dart';
import '../../../domain/models/user_preferences.dart';
import '../../../domain/services/planner_services.dart';

class ExportBackupScreen extends ConsumerStatefulWidget {
  const ExportBackupScreen({super.key});

  @override
  ConsumerState<ExportBackupScreen> createState() => _ExportBackupScreenState();
}

class _ExportBackupScreenState extends ConsumerState<ExportBackupScreen> {
  bool _includeTasks = true;
  bool _includeEvents = true;
  bool _includeTimetable = true;
  bool _exportingPdf = false;

  Future<void> _downloadPdfSummary({
    required UserPreferences prefs,
    required List<Subject> subjects,
    required List<TaskItem> tasks,
    required List<AcademicEvent> events,
    required List<TimetableEntry> timetable,
    required List<StudySession> sessions,
  }) async {
    if (!_includeTasks && !_includeEvents && !_includeTimetable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one section to include.')),
      );
      return;
    }

    setState(() => _exportingPdf = true);

    try {
      final subjectMap = {for (final s in subjects) s.id: s};
      final doc = pw.Document();
      final now = DateTime.now();
      final dateStr = '${now.day}/${now.month}/${now.year}';
      final studentName = prefs.displayName.isEmpty ? 'Student Planner' : prefs.displayName;

      final totalFocusMin = sessions
          .where((s) => s.status == StudySessionStatus.completed)
          .fold<int>(0, (sum, s) => sum + s.actualMinutes);

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (ctx) => [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 12),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.teal900, width: 1.5),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'TaskMint Academic Summary',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.teal900,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        '$studentName  |  Generated: $dateStr',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Focus logged: $totalFocusMin min',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.teal900,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // 1. Tasks Section
            if (_includeTasks) ...[
              _pdfSectionTitle('Tasks (${tasks.where((t) => !t.isCompleted).length} open)'),
              if (tasks.isEmpty)
                pw.Text('No tasks recorded.', style: const pw.TextStyle(fontSize: 10))
              else
                ...tasks.map((t) {
                  final sub = subjectMap[t.subjectId]?.courseCode ?? '';
                  final due = t.dueAt != null
                      ? '${t.dueAt!.toLocal().day}/${t.dueAt!.toLocal().month}/${t.dueAt!.toLocal().year}'
                      : 'No due date';
                  final status = t.isCompleted ? '[Done]' : '[${t.priority.label}]';
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 6),
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            '$status  ${t.title}${sub.isNotEmpty ? ' ($sub)' : ''}',
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Text(
                          'Due: $due',
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  );
                }),
              pw.SizedBox(height: 14),
            ],

            // 2. Academic Events Section
            if (_includeEvents) ...[
              _pdfSectionTitle('Assignments, Quizzes & Exams (${events.length})'),
              if (events.isEmpty)
                pw.Text('No academic events scheduled.', style: const pw.TextStyle(fontSize: 10))
              else
                ...events.map((e) {
                  final sub = subjectMap[e.subjectId]?.displayLabel ?? e.type.label;
                  final d = e.startsAt.toLocal();
                  final dateText = '${d.day}/${d.month}/${d.year}';
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 6),
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              '${e.type.label}: ${e.title}',
                              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.Text(dateText, style: const pw.TextStyle(fontSize: 10)),
                          ],
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '$sub${e.location.isNotEmpty ? '  |  Room: ${e.location}' : ''}'
                          '${e.gradeWeight.isNotEmpty ? '  |  Weight: ${e.gradeWeight}' : ''}',
                          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  );
                }),
              pw.SizedBox(height: 14),
            ],

            // 3. Class Timetable Section
            if (_includeTimetable) ...[
              _pdfSectionTitle('Weekly Class Timetable (${timetable.length} classes)'),
              if (timetable.isEmpty)
                pw.Text('No timetable classes added.', style: const pw.TextStyle(fontSize: 10))
              else
                ...timetable.map((c) {
                  final sub = subjectMap[c.subjectId]?.displayLabel ?? 'Class';
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 5),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '${TimetableEntry.weekdayName(c.weekday)}  -  $sub',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                        pw.Text(
                          '${c.formattedRange}${c.location.isNotEmpty ? ' (${c.location})' : ''}',
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ],
        ),
      );

      final Uint8List pdfBytes = await doc.save();
      await FilePicker.saveFile(
        dialogTitle: 'Save Academic Summary PDF',
        fileName: 'TaskMint_Summary.pdf',
        bytes: pdfBytes,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('TaskMint_Summary.pdf downloaded!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  pw.Widget _pdfSectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 13,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.teal900,
        ),
      ),
    );
  }

  Future<void> _saveSimpleBackup({
    required String profileId,
    required UserPreferences prefs,
    required List<Subject> subjects,
    required List<TaskItem> tasks,
    required List<AcademicEvent> events,
    required List<TimetableEntry> timetable,
    required List<StudySession> sessions,
    required List<NoteItem> notes,
  }) async {
    try {
      Map<String, dynamic>? gpaState;
      final rawGpa = await ref.read(plannerRepositoryProvider).getProfileBlob(profileId, 'gpa_state');
      if (rawGpa != null && rawGpa.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawGpa);
          if (decoded is Map<String, dynamic>) gpaState = decoded;
        } catch (_) {}
      }

      final json = PlannerServices.exportBackupJson(
        profileId: profileId,
        preferences: prefs,
        subjects: subjects,
        tasks: tasks,
        events: events,
        timetable: timetable,
        sessions: sessions,
        notes: notes,
        gpaState: gpaState,
      );
      await FilePicker.saveFile(
        dialogTitle: 'Save TaskMint Backup',
        fileName: 'TaskMint_Backup.json',
        bytes: Uint8List.fromList(utf8.encode(json)),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup file saved!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save backup: $e')),
      );
    }
  }

  Future<void> _restoreSimpleBackup(String profileId) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;

      final jsonText = await files.single.xFile.readAsString();
      final bundle = PlannerServices.parseBackupJson(
        jsonText,
        targetProfileId: profileId,
      );

      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore this backup?'),
          content: Text(
            'Found ${bundle.subjects.length} subjects, ${bundle.tasks.length} tasks, '
            '${bundle.events.length} events, ${bundle.notes.length} notes'
            '${bundle.gpaState != null ? ', and GPA & marks records' : ''}.\n\n'
            'Your existing items will be kept safe and merged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await ref.read(plannerRepositoryProvider).restoreBackup(
              profileId: profileId,
              bundle: bundle,
              replaceExisting: false,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Planner restored successfully!')),
          );
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That file is not a valid TaskMint backup.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profileId = ref.watch(activeProfileIdProvider);
    final prefs = ref.watch(userPreferencesProvider).asData?.value ??
        UserPreferences(profileId: profileId);
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final events = ref.watch(academicEventsProvider).asData?.value ?? const <AcademicEvent>[];
    final timetable = ref.watch(timetableProvider).asData?.value ?? const <TimetableEntry>[];
    final sessions = ref.watch(studySessionsProvider).asData?.value ?? const <StudySession>[];
    final notes = ref.watch(notesProvider).asData?.value ?? const <NoteItem>[];

    return Scaffold(
      appBar: AppBar(title: const Text('PDF Summary & Backup')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. Clean PDF Summary Export
                Text(
                  'PDF Academic Summary',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Download a clean, printable PDF of your semester schedule to share or keep offline.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _includeTasks,
                          onChanged: (v) => setState(() => _includeTasks = v ?? true),
                          title: Text('Tasks (${tasks.length})'),
                          subtitle: const Text('Open and completed coursework with due dates'),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _includeEvents,
                          onChanged: (v) => setState(() => _includeEvents = v ?? true),
                          title: Text('Assignments, Quizzes & Exams (${events.length})'),
                          subtitle: const Text('Dates, rooms, and grade weights'),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _includeTimetable,
                          onChanged: (v) => setState(() => _includeTimetable = v ?? true),
                          title: Text('Weekly Timetable (${timetable.length} classes)'),
                          subtitle: const Text('Class days, times, and locations'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _exportingPdf
                              ? null
                              : () => _downloadPdfSummary(
                                    prefs: prefs,
                                    subjects: subjects,
                                    tasks: tasks,
                                    events: events,
                                    timetable: timetable,
                                    sessions: sessions,
                                  ),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: Text(_exportingPdf ? 'Creating PDF…' : 'Download PDF Summary'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 2. Simple 2-Button Device Backup
                Text(
                  'Device Backup',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Saves your subjects, tasks, timetable, events, notes, and GPA & marks data as a single JSON file.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _saveSimpleBackup(
                              profileId: profileId,
                              prefs: prefs,
                              subjects: subjects,
                              tasks: tasks,
                              events: events,
                              timetable: timetable,
                              sessions: sessions,
                              notes: notes,
                            ),
                            icon: const Icon(Icons.save_alt_outlined),
                            label: const Text('Save Backup'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _restoreSimpleBackup(profileId),
                            icon: const Icon(Icons.restore_outlined),
                            label: const Text('Restore'),
                          ),
                        ),
                      ],
                    ),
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