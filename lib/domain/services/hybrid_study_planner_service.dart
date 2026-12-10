import 'dart:convert';

import '../models/academic_event.dart';
import '../models/study_plan_suggestion.dart';
import '../models/subject.dart';
import '../models/task_item.dart';
import '../models/timetable_entry.dart';
import 'hybrid_ai_transport_stub.dart'
    if (dart.library.io) 'hybrid_ai_transport_io.dart';
import 'planner_services.dart';

enum StudyPlannerMode {
  autoHybrid('Auto (Online AI)'),
  offlineOnly('Offline Only');

  const StudyPlannerMode(this.label);
  final String label;
}

abstract final class HybridStudyPlannerService {
  static const String workerUrl =
    'https://your-cloudflare-worker.your-subdomain.workers.dev';

  static bool get supportsOnlineAi => isOnlineAiTransportSupported;

  static Future<StudyPlanResult> generateHybridPlan({
    required StudyPlannerMode mode,
    String? apiKey,
    required List<TaskItem> openTasks,
    required List<Subject> subjects,
    required List<TimetableEntry> timetable,
    required List<AcademicEvent> events,
    required int dailyAvailableMinutes,
    required int preferredStartMinutes,
    required DateTime now,
    String? userInstruction,
  }) async {
    StudyPlanResult buildOffline({String? notice}) {
      final blocks = PlannerServices.generateDeterministicStudyPlan(
        openTasks: openTasks,
        dailyAvailableMinutes: dailyAvailableMinutes,
        startDate: now,
        preferredStartMinutes: preferredStartMinutes,
        timetable: timetable,
        events: events,
        subjects: subjects,
        userInstruction: userInstruction,
      );
      return StudyPlanResult(
        blocks: blocks,
        usedOnlineAi: false,
        providerLabel: 'Smart Offline Planner',
        fallbackNotice: notice,
      );
    }

    final activeTasks = openTasks.where((t) => !t.isCompleted).toList();
    if (activeTasks.isEmpty) {
      return buildOffline();
    }

    if (mode == StudyPlannerMode.offlineOnly) {
      return buildOffline();
    }

    if (!supportsOnlineAi) {
      return buildOffline(
        notice:
            'Browser preview uses Smart Offline Planner. Online AI runs on Android.',
      );
    }

    final payload = _buildPayload(
      openTasks: activeTasks,
      subjects: subjects,
      timetable: timetable,
      events: events,
      dailyAvailableMinutes: dailyAvailableMinutes,
      preferredStartMinutes: preferredStartMinutes,
      now: now,
      userInstruction: userInstruction,
    );

    try {
      final raw = await postWorkerJson(
        url: workerUrl,
        body: payload,
      );
      final blocks = _parseWorkerBlocks(
        raw,
        openTasks: activeTasks,
        now: now,
      );
      if (blocks.isNotEmpty) {
        return StudyPlanResult(
          blocks: blocks,
          usedOnlineAi: true,
          providerLabel: 'TaskMint AI (Online)',
        );
      }
      return buildOffline(
        notice: 'AI returned an empty schedule. Switched to Smart Offline Planner.',
      );
    } on FormatException catch (e) {
      return buildOffline(
        notice: '${e.message} Switched to Smart Offline Planner.',
      );
    } catch (e) {
      final cleanErr = e.toString().replaceFirst('Exception: ', '');
      final shortErr =
          cleanErr.length > 90 ? '${cleanErr.substring(0, 90)}...' : cleanErr;
      return buildOffline(
        notice: 'Online error ($shortErr). Switched to Smart Offline Planner.',
      );
    }
  }

  static Map<String, dynamic> _buildPayload({
    required List<TaskItem> openTasks,
    required List<Subject> subjects,
    required List<TimetableEntry> timetable,
    required List<AcademicEvent> events,
    required int dailyAvailableMinutes,
    required int preferredStartMinutes,
    required DateTime now,
    String? userInstruction,
  }) {
    final subjectMap = {for (final s in subjects) s.id: s};
    final prefTime = TimetableEntry.formatMinutes(preferredStartMinutes);

    final taskRows = [
      for (final t in openTasks.take(12))
        {
          'taskId': t.id,
          'title': t.title,
          'priority': t.priority.label,
          'dueLocal': t.dueAt?.toLocal().toIso8601String(),
          'subject':
              t.subjectId != null ? subjectMap[t.subjectId]?.displayLabel : null,
          'subtasksRemaining': t.subtasks.where((s) => !s.isCompleted).length,
        },
    ];

    final classRows = [
      for (final c in timetable)
        {
          'weekday': TimetableEntry.weekdayName(c.weekday),
          'weekdayNumber': c.weekday,
          'range': c.formattedRange,
          'startMinutes': c.startMinutes,
          'endMinutes': c.endMinutes,
          'subject': subjectMap[c.subjectId]?.displayLabel ?? 'Class',
        },
    ];

    final upcomingEvents = [
      for (final e in events)
        if (e.status != AcademicEventStatus.completed &&
            e.startsAt.toLocal().isAfter(now) &&
            e.startsAt.toLocal().difference(now).inDays <= 14)
          {
            'type': e.type.label,
            'title': e.title,
            'subject':
                e.subjectId != null ? subjectMap[e.subjectId]?.displayLabel : null,
            'startsLocal': e.startsAt.toLocal().toIso8601String(),
          },
    ];

    return {
      'currentLocalDateTime': now.toIso8601String(),
      'currentWeekday': TimetableEntry.weekdayName(now.weekday),
      'dailyAvailableMinutes': dailyAvailableMinutes,
      'preferredStudyStartTime': prefTime,
      'preferredStartMinutesFromMidnight': preferredStartMinutes,
      'studentNote': (userInstruction ?? '').trim(),
      'openTasks': taskRows,
      'weeklyClasses': classRows,
      'upcomingEventsNext14Days': upcomingEvents,
    };
  }

  static List<StudyPlanBlock> _parseWorkerBlocks(
    String rawResponse, {
    required List<TaskItem> openTasks,
    required DateTime now,
  }) {
    var jsonText = rawResponse.trim();
    if (jsonText.startsWith('```')) {
      jsonText = jsonText.replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
      jsonText = jsonText.replaceFirst(RegExp(r'\s*```$'), '');
    }

    final parsed = jsonDecode(jsonText);
    final rawBlocks = parsed is Map<String, dynamic>
        ? parsed['blocks']
        : (parsed is List ? parsed : null);
    if (rawBlocks is! List) return const [];

    final taskMap = {for (final t in openTasks) t.id: t};
    final result = <StudyPlanBlock>[];

    for (final item in rawBlocks) {
      if (item is! Map<String, dynamic>) continue;
      final taskId = item['taskId']?.toString();
      final task = taskId != null ? taskMap[taskId] : null;
      if (task == null) continue;

      final startStr = item['scheduledStart']?.toString();
      final parsedStart = startStr != null ? DateTime.tryParse(startStr) : null;
      if (parsedStart == null) continue;

      final localStart = parsedStart.isUtc ? parsedStart.toLocal() : parsedStart;
      final safeStart = localStart.isBefore(now)
          ? now.add(const Duration(minutes: 15))
          : localStart;

      final rawDur = (item['durationMinutes'] as num?)?.round() ?? 25;
      final duration = rawDur.clamp(15, 90);

      final reason =
          ((item['reason'] as String?) ?? 'AI-scheduled focus block').trim();

      result.add(StudyPlanBlock(
        taskId: task.id,
        taskTitle: task.title,
        subjectId: task.subjectId,
        scheduledStart: safeStart,
        durationMinutes: duration,
        reason: reason.isEmpty ? 'AI-scheduled focus block' : reason,
      ));
    }

    result.sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));

    // Ensure at least a 10-minute break between consecutive study blocks
    final spaced = <StudyPlanBlock>[];
    for (final block in result.take(8)) {
      var start = block.scheduledStart;
      if (spaced.isNotEmpty) {
        final prev = spaced.last;
        final prevEndWithBreak = prev.scheduledStart.add(
          Duration(minutes: prev.durationMinutes + 10),
        );
        if (start.isBefore(prevEndWithBreak)) {
          start = prevEndWithBreak;
        }
      }
      spaced.add(StudyPlanBlock(
        taskId: block.taskId,
        taskTitle: block.taskTitle,
        subjectId: block.subjectId,
        scheduledStart: start,
        durationMinutes: block.durationMinutes,
        reason: block.reason,
      ));
    }
    return spaced;
  }
}