import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/academic_event.dart';
import '../../../domain/models/study_plan_suggestion.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';
import '../../../domain/models/timetable_entry.dart';
import '../../../domain/models/user_preferences.dart';
import '../../../domain/services/hybrid_study_planner_service.dart';

class AiPlannerScreen extends ConsumerStatefulWidget {
  const AiPlannerScreen({super.key});

  @override
  ConsumerState<AiPlannerScreen> createState() => _AiPlannerScreenState();
}

class _AiPlannerScreenState extends ConsumerState<AiPlannerScreen> {
  static const _settingsBlobKey = 'study_planner_settings';

  final _noteCtrl = TextEditingController();

  StudyPlannerMode _mode = StudyPlannerMode.autoHybrid;
  int _dailyMinutes = 90;
  TimeOfDay _preferredStart = const TimeOfDay(hour: 18, minute: 0);

  bool _loadingSettings = true;
  String? _loadedProfileId;
  bool _generating = false;

  List<StudyPlanBlock> _draftBlocks = const [];
  bool _draftUsedOnlineAi = false;
  String? _draftProviderLabel;
  String? _fallbackNotice;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _formatHoursMinutes(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) return '$mins min';
    if (mins == 0) return '$hours hr';
    return '$hours hr $mins min';
  }

  void _ensureLoaded(String profileId) {
    if (_loadedProfileId == profileId) return;
    _loadedProfileId = profileId;
    _loadSettings(profileId);
  }

  Future<void> _loadSettings(String profileId) async {
    final repo = ref.read(plannerRepositoryProvider);
    try {
      final rawSettings = await repo.getProfileBlob(profileId, _settingsBlobKey);
      var daily = _dailyMinutes;
      var start = _preferredStart;
      var mode = _mode;

      if (rawSettings != null && rawSettings.isNotEmpty) {
        final decoded = jsonDecode(rawSettings);
        if (decoded is Map<String, dynamic>) {
          daily = ((decoded['dailyMinutes'] as num?)?.toInt() ?? 90)
              .clamp(15, 16 * 60)
              .toInt();
          final startMin = (decoded['preferredStartMinutes'] as num?)?.toInt();
          if (startMin != null && startMin >= 0 && startMin < 24 * 60) {
            start = TimeOfDay(hour: startMin ~/ 60, minute: startMin % 60);
          }
          final modeName = decoded['mode'] as String?;
          mode = StudyPlannerMode.values.firstWhere(
            (m) => m.name == modeName,
            orElse: () => StudyPlannerMode.autoHybrid,
          );
        }
      }

      if (!mounted || _loadedProfileId != profileId) return;
      setState(() {
        _dailyMinutes = daily;
        _preferredStart = start;
        _mode = mode;
        _loadingSettings = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSettings = false);
    }
  }

  Future<void> _persistSettings(String profileId) async {
    final repo = ref.read(plannerRepositoryProvider);
    final payload = jsonEncode({
      'dailyMinutes': _dailyMinutes,
      'preferredStartMinutes': _preferredStart.hour * 60 + _preferredStart.minute,
      'mode': _mode.name,
    });
    try {
      await repo.saveProfileBlob(profileId, _settingsBlobKey, payload);
    } catch (_) {}
  }

  Future<void> _pickDailyStudyTime(String profileId) async {
    var hours = _dailyMinutes ~/ 60;
    var minutes = _dailyMinutes % 60;

    final pickedTotal = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          final colors = theme.colorScheme;
          final total = hours * 60 + minutes;
          final isValid = total >= 15;

          return AlertDialog(
            title: const Text('Daily Study Time'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Set how many hours and minutes you want to study per day.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Quick Hour Presets
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final presetHrs in const [1, 2, 3, 4, 6, 8])
                        ChoiceChip(
                          label: Text('$presetHrs hr'),
                          selected: hours == presetHrs && minutes == 0,
                          onSelected: (_) {
                            setDialogState(() {
                              hours = presetHrs;
                              minutes = 0;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Hours Stepper
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Hours',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: hours > 0
                                  ? () => setDialogState(() => hours--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            SizedBox(
                              width: 56,
                              child: Text(
                                '$hours hr',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: hours < 16
                                  ? () => setDialogState(() => hours++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Minutes Stepper
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Minutes',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: minutes > 0
                                  ? () => setDialogState(
                                      () => minutes = (minutes - 5).clamp(0, 55))
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            SizedBox(
                              width: 56,
                              child: Text(
                                '$minutes min',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: minutes < 55
                                  ? () => setDialogState(
                                      () => minutes = (minutes + 5).clamp(0, 55))
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Quick Minute Chips
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final m in const [0, 15, 30, 45])
                        ChoiceChip(
                          label: Text('$m min'),
                          selected: minutes == m,
                          onSelected: (_) => setDialogState(() => minutes = m),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Total Preview Banner
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isValid
                          ? colors.primaryContainer
                          : colors.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isValid
                          ? 'Total: ${_formatHoursMinutes(total)} ($total min/day)'
                          : 'Please select at least 15 minutes',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isValid
                            ? colors.onPrimaryContainer
                            : colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: isValid ? () => Navigator.of(ctx).pop(total) : null,
                child: const Text('Set Time'),
              ),
            ],
          );
        },
      ),
    );

    if (pickedTotal != null && mounted) {
      setState(() => _dailyMinutes = pickedTotal);
      await _persistSettings(profileId);
    }
  }

  Future<void> _generatePlan({
    required List<TaskItem> openTasks,
    required List<Subject> subjects,
    required List<TimetableEntry> timetable,
    required List<AcademicEvent> events,
  }) async {
    setState(() {
      _generating = true;
      _fallbackNotice = null;
    });

    try {
      final result = await HybridStudyPlannerService.generateHybridPlan(
        mode: _mode,
        openTasks: openTasks,
        subjects: subjects,
        timetable: timetable,
        events: events,
        dailyAvailableMinutes: _dailyMinutes,
        preferredStartMinutes: _preferredStart.hour * 60 + _preferredStart.minute,
        now: DateTime.now(),
        userInstruction: _noteCtrl.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _draftBlocks = result.blocks;
        _draftUsedOnlineAi = result.usedOnlineAi;
        _draftProviderLabel = result.providerLabel;
        _fallbackNotice = result.fallbackNotice;
      });
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _editDraftBlock(int index) async {
    final current = _draftBlocks[index];
    var date = DateTime(
      current.scheduledStart.year,
      current.scheduledStart.month,
      current.scheduledStart.day,
    );
    var time = TimeOfDay.fromDateTime(current.scheduledStart);
    var duration = current.durationMinutes;

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Adjust study block',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                current.taskTitle,
                style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime.now().subtract(const Duration(days: 1)),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setModalState(() => date = picked);
                      },
                      icon: const Icon(Icons.event),
                      label: Text(MaterialLocalizations.of(ctx).formatShortMonthDay(date)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: time,
                        );
                        if (picked != null) setModalState(() => time = picked);
                      },
                      icon: const Icon(Icons.schedule),
                      label: Text(time.format(ctx)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Duration', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final mins in const [20, 25, 45, 50])
                    ChoiceChip(
                      label: Text('$mins min'),
                      selected: duration == mins,
                      onSelected: (_) => setModalState(() => duration = mins),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () {
                  final updated = List<StudyPlanBlock>.from(_draftBlocks);
                  updated[index] = current.copyWith(
                    scheduledStart: DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    ),
                    durationMinutes: duration,
                  );
                  updated.sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
                  setState(() => _draftBlocks = updated);
                  Navigator.of(ctx).pop();
                },
                child: const Text('Update block'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPlannedFocus(BuildContext context, StudySession session) {
    final params = <String, String>{
      'sessionId': session.id,
      'minutes': '${session.plannedMinutes}',
      if (session.taskId != null) 'taskId': session.taskId!,
      if (session.subjectId != null) 'subjectId': session.subjectId!,
    };
    context.push(Uri(path: '/focus', queryParameters: params).toString());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profileId = ref.watch(activeProfileIdProvider);
    _ensureLoaded(profileId);

    final prefs = ref.watch(userPreferencesProvider).asData?.value ??
        UserPreferences(profileId: profileId);
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final tasks = ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[];
    final timetable = ref.watch(timetableProvider).asData?.value ?? const <TimetableEntry>[];
    final events = ref.watch(academicEventsProvider).asData?.value ?? const <AcademicEvent>[];
    final sessions = ref.watch(studySessionsProvider).asData?.value ?? const <StudySession>[];

    final openTasks = tasks.where((t) => !t.isCompleted).toList();
    final taskMap = {for (final t in tasks) t.id: t};
    final subjectMap = {for (final s in subjects) s.id: s};
    final plannedSessions = sessions
        .where((s) => s.status == StudySessionStatus.planned)
        .toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final repo = ref.read(plannerRepositoryProvider);

    final onlineActive =
        _mode == StudyPlannerMode.autoHybrid && HybridStudyPlannerService.supportsOnlineAi;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Planner'),
      ),
      body: SafeArea(
        child: _loadingSettings
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                    children: [
                      // 1. Hybrid Status Card (Zero-Setup Online AI + Offline Fallback)
                      Card(
                        color: onlineActive ? colors.primaryContainer : colors.surfaceContainer,
                        child: ListTile(
                          leading: Icon(
                            onlineActive ? Icons.auto_awesome : Icons.offline_bolt_outlined,
                            color: onlineActive ? colors.onPrimaryContainer : colors.primary,
                          ),
                          title: Text(
                            onlineActive
                                ? 'Hybrid Mode · Online AI Ready'
                                : 'Smart Offline Planner Active',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: onlineActive ? colors.onPrimaryContainer : null,
                            ),
                          ),
                          subtitle: Text(
                            onlineActive
                                ? '1-tap AI scheduling with automatic offline fallback — no setup required.'
                                : 'Avoids class overlaps, respects your start time, and works without internet.',
                            style: TextStyle(
                              color: onlineActive
                                  ? colors.onPrimaryContainer
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2. Consent Switch
                      Card(
                        child: SwitchListTile(
                          title: const Text('Study Planner Consent'),
                          subtitle: const Text(
                            'Review and edit suggested study blocks before anything is saved.',
                          ),
                          value: prefs.aiConsentGiven,
                          onChanged: (val) =>
                              repo.savePreferences(prefs.copyWith(aiConsentGiven: val)),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 3. Planner Controls Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedButton<StudyPlannerMode>(
                                segments: const [
                                  ButtonSegment(
                                    value: StudyPlannerMode.autoHybrid,
                                    icon: Icon(Icons.auto_awesome_outlined),
                                    label: Text('Auto (Online AI)'),
                                  ),
                                  ButtonSegment(
                                    value: StudyPlannerMode.offlineOnly,
                                    icon: Icon(Icons.offline_pin_outlined),
                                    label: Text('Offline Only'),
                                  ),
                                ],
                                selected: {_mode},
                                onSelectionChanged: (sel) {
                                  setState(() => _mode = sel.first);
                                  _persistSettings(profileId);
                                },
                              ),
                              const SizedBox(height: 16),

                              // Preferred Start Time Picker
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Preferred study start time',
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      final picked = await showTimePicker(
                                        context: context,
                                        initialTime: _preferredStart,
                                      );
                                      if (picked != null) {
                                        setState(() => _preferredStart = picked);
                                        await _persistSettings(profileId);
                                      }
                                    },
                                    icon: const Icon(Icons.schedule, size: 18),
                                    label: Text(_preferredStart.format(context)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Dynamic Daily Available Study Time (Hours & Minutes)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Daily available study time',
                                      style: TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _pickDailyStudyTime(profileId),
                                    icon: const Icon(Icons.timer_outlined, size: 18),
                                    label: Text(_formatHoursMinutes(_dailyMinutes)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Optional 1-line focus instruction
                              TextField(
                                controller: _noteCtrl,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: 'Focus note (optional)',
                                  hintText: 'e.g. Light 20 min blocks today, prioritize CS midterm',
                                  prefixIcon: Icon(Icons.tune_outlined),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // 1-Tap Generate Button
                              FilledButton.icon(
                                onPressed: (!prefs.aiConsentGiven || openTasks.isEmpty || _generating)
                                    ? null
                                    : () => _generatePlan(
                                          openTasks: openTasks,
                                          subjects: subjects,
                                          timetable: timetable,
                                          events: events,
                                        ),
                                icon: _generating
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: colors.onPrimary,
                                        ),
                                      )
                                    : const Icon(Icons.auto_awesome),
                                label: Text(
                                  _generating
                                      ? 'Building your study plan…'
                                      : openTasks.isEmpty
                                          ? 'Add open tasks first'
                                          : 'Generate 1-tap study plan (${openTasks.length} tasks)',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 4. Draft Plan Section
                      if (_draftBlocks.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Proposed Draft Plan',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_draftProviderLabel != null)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  _draftUsedOnlineAi
                                      ? Icons.cloud_done_outlined
                                      : Icons.offline_bolt_outlined,
                                  size: 15,
                                  color: colors.onPrimaryContainer,
                                ),
                                label: Text(
                                  _draftProviderLabel!,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                backgroundColor: colors.primaryContainer,
                                side: BorderSide.none,
                              ),
                          ],
                        ),
                        if (_fallbackNotice != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _fallbackNotice!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        for (var i = 0; i < _draftBlocks.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                onTap: () => _editDraftBlock(i),
                                leading: Icon(Icons.schedule, color: colors.primary),
                                title: Text(
                                  _draftBlocks[i].taskTitle,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${MaterialLocalizations.of(context).formatShortMonthDay(_draftBlocks[i].scheduledStart)} · '
                                  '${TimeOfDay.fromDateTime(_draftBlocks[i].scheduledStart).format(context)} – '
                                  '${TimeOfDay.fromDateTime(_draftBlocks[i].scheduledStart.add(Duration(minutes: _draftBlocks[i].durationMinutes))).format(context)} '
                                  '(${_draftBlocks[i].durationMinutes} min)\n${_draftBlocks[i].reason}',
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit time or duration',
                                      icon: const Icon(Icons.edit_outlined, size: 19),
                                      onPressed: () => _editDraftBlock(i),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove from draft',
                                      icon: const Icon(Icons.close, size: 19),
                                      onPressed: () {
                                        final next = List<StudyPlanBlock>.from(_draftBlocks)
                                          ..removeAt(i);
                                        setState(() => _draftBlocks = next);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () async {
                            final now = DateTime.now().toUtc();
                            for (final b in _draftBlocks) {
                              await repo.insertStudySession(StudySession(
                                id: repo.newId('ss'),
                                profileId: profileId,
                                subjectId: b.subjectId,
                                taskId: b.taskId,
                                mode: b.durationMinutes >= 50
                                    ? FocusProtocolMode.deepFlow
                                    : (b.durationMinutes >= 40
                                        ? FocusProtocolMode.continuous
                                        : FocusProtocolMode.classic),
                                plannedMinutes: b.durationMinutes,
                                actualMinutes: 0,
                                status: StudySessionStatus.planned,
                                startedAt: b.scheduledStart.toUtc(),
                                createdAt: now,
                              ));
                            }
                            setState(() => _draftBlocks = const []);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('Study plan saved to Calendar!'),
                                  action: SnackBarAction(
                                    label: 'Calendar',
                                    onPressed: () => context.go('/calendar'),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Approve & Save to Calendar'),
                        ),
                      ],

                      // 5. Saved Planned Study Blocks
                      if (plannedSessions.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Text(
                          'Saved Study Plan (${plannedSessions.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final s in plannedSessions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Icon(Icons.play_circle_outline, color: colors.primary),
                                title: Text(
                                  taskMap[s.taskId]?.title ??
                                      subjectMap[s.subjectId]?.displayLabel ??
                                      'Study Session',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${MaterialLocalizations.of(context).formatShortMonthDay(s.startedAt.toLocal())} · '
                                  '${TimeOfDay.fromDateTime(s.startedAt.toLocal()).format(context)} – '
                                  '${TimeOfDay.fromDateTime(s.startedAt.toLocal().add(Duration(minutes: s.plannedMinutes))).format(context)} '
                                  '(${s.plannedMinutes} min)',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FilledButton.tonal(
                                      onPressed: () => _openPlannedFocus(context, s),
                                      child: const Text('Start'),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete planned session',
                                      icon: const Icon(Icons.delete_outline, size: 19),
                                      onPressed: () => repo.deleteStudySession(s.id),
                                    ),
                                  ],
                                ),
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