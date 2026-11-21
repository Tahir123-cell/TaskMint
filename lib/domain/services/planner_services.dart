import 'dart:convert';

import '../models/academic_event.dart';
import '../models/note_item.dart';
import '../models/study_plan_suggestion.dart';
import '../models/study_session.dart';
import '../models/subject.dart';
import '../models/task_item.dart';
import '../models/timetable_entry.dart';
import '../models/user_preferences.dart';

abstract final class PlannerServices {
  /// Detects overlapping classes on the same weekday.
  static List<TimetableEntry> findOverlaps(
    List<TimetableEntry> existing, {
    required int weekday,
    required int startMinutes,
    required int endMinutes,
    String? ignoreId,
  }) {
    return existing.where((entry) {
      if (entry.id == ignoreId || entry.weekday != weekday) return false;
      return startMinutes < entry.endMinutes && endMinutes > entry.startMinutes;
    }).toList();
  }

  /// Detects free study gaps (>= minGapMinutes) between classes on a weekday.
  static List<FreeStudyGap> detectFreeGaps(
    List<TimetableEntry> entries, {
    required int weekday,
    int minGapMinutes = 45,
  }) {
    final dayClasses = entries.where((e) => e.weekday == weekday).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    final gaps = <FreeStudyGap>[];
    for (var i = 0; i < dayClasses.length - 1; i++) {
      final currentEnd = dayClasses[i].endMinutes;
      final nextStart = dayClasses[i + 1].startMinutes;
      if (nextStart - currentEnd >= minGapMinutes) {
        gaps.add(FreeStudyGap(
          weekday: weekday,
          startMinutes: currentEnd,
          endMinutes: nextStart,
        ));
      }
    }
    return gaps;
  }

  static int? _extractRequestedMinutes(String instr) {
    final durMatch = RegExp(
      r'\b(\d{2,3})\s*(?:min(?:ute)?s?|mn|m)\b',
      caseSensitive: false,
    ).firstMatch(instr);
    if (durMatch == null) return null;
    final parsed = int.tryParse(durMatch.group(1) ?? '');
    if (parsed == null) return null;
    return parsed.clamp(15, 90).toInt();
  }

  /// Smart deterministic rule-based study scheduler (offline engine & automatic AI fallback).
  /// Respects preferred start time, custom durations in focus note (e.g. "20 mn"),
  /// avoids class timetable overlaps, and boosts exam subjects.
  static List<StudyPlanBlock> generateDeterministicStudyPlan({
    required List<TaskItem> openTasks,
    required int dailyAvailableMinutes,
    required DateTime startDate,
    int preferredStartMinutes = 18 * 60,
    List<TimetableEntry> timetable = const [],
    List<AcademicEvent> events = const [],
    List<Subject> subjects = const [],
    String? userInstruction,
  }) {
    final eligible = openTasks.where((t) => !t.isCompleted).toList();
    if (eligible.isEmpty) return const [];

    final now = startDate;
    final instr = (userInstruction ?? '').trim().toLowerCase();
    final requestedDuration = _extractRequestedMinutes(instr);

    final preferLightBlocks = instr.contains('25') ||
        instr.contains('short') ||
        instr.contains('light') ||
        instr.contains('tired') ||
        instr.contains('quick') ||
        instr.contains('halk');

    final subjectMap = {for (final s in subjects) s.id: s};

    // Subjects that have an exam or quiz in the next 7 days get a priority boost.
    final examBoostSubjectIds = <String>{};
    for (final ev in events) {
      if (ev.status == AcademicEventStatus.completed) continue;
      final diffDays = ev.startsAt.toLocal().difference(now).inDays;
      if (diffDays >= 0 && diffDays <= 7 && ev.subjectId != null) {
        examBoostSubjectIds.add(ev.subjectId!);
      }
    }

    bool matchesInstruction(TaskItem t) {
      if (instr.isEmpty) return false;
      final titleLower = t.title.toLowerCase();
      if (instr.contains(titleLower)) return true;
      final sub = t.subjectId != null ? subjectMap[t.subjectId] : null;
      if (sub != null) {
        if (sub.courseCode.isNotEmpty && instr.contains(sub.courseCode.toLowerCase())) {
          return true;
        }
        if (sub.name.isNotEmpty && instr.contains(sub.name.toLowerCase())) {
          return true;
        }
      }
      return false;
    }

    eligible.sort((a, b) {
      final aMatch = matchesInstruction(a) ? 0 : 1;
      final bMatch = matchesInstruction(b) ? 0 : 1;
      if (aMatch != bMatch) return aMatch.compareTo(bMatch);

      final aOverdue = a.isOverdue(now) ? 0 : 1;
      final bOverdue = b.isOverdue(now) ? 0 : 1;
      if (aOverdue != bOverdue) return aOverdue.compareTo(bOverdue);

      final aExam = (a.subjectId != null && examBoostSubjectIds.contains(a.subjectId)) ? 0 : 1;
      final bExam = (b.subjectId != null && examBoostSubjectIds.contains(b.subjectId)) ? 0 : 1;
      if (aExam != bExam) return aExam.compareTo(bExam);

      final aDue = a.dueAt ?? DateTime(2099);
      final bDue = b.dueAt ?? DateTime(2099);
      final dueCompare = aDue.compareTo(bDue);
      if (dueCompare != 0) return dueCompare;

      return b.priority.index.compareTo(a.priority.index);
    });

    const latestEndMinute = 23 * 60 + 30;
    const breakMinutes = 10;
    final minSlot = requestedDuration ?? 25;

    int initialMinuteForDay(int dayOffset) {
      if (dayOffset > 0) return preferredStartMinutes.clamp(6 * 60, 22 * 60).toInt();
      final nowMinutes = now.hour * 60 + now.minute;
      final soonest = ((nowMinutes + 14) ~/ 5) * 5;
      return preferredStartMinutes >= soonest ? preferredStartMinutes : soonest;
    }

    int findNextFreeMinute(int weekday, int candidateStart, int duration) {
      final dayClasses = timetable.where((e) => e.weekday == weekday).toList()
        ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
      var cursor = candidateStart;
      var shifted = true;
      while (shifted) {
        shifted = false;
        final candidateEnd = cursor + duration;
        for (final cls in dayClasses) {
          final busyStart = (cls.startMinutes - 10).clamp(0, 24 * 60).toInt();
          final busyEnd = (cls.endMinutes + 10).clamp(0, 24 * 60).toInt();
          if (cursor < busyEnd && candidateEnd > busyStart) {
            cursor = busyEnd;
            shifted = true;
          }
        }
      }
      return cursor;
    }

    int fallbackDaySlot() {
      final custom = requestedDuration;
      if (custom != null) {
        return custom <= dailyAvailableMinutes ? custom : dailyAvailableMinutes;
      }
      return 25;
    }

    int pickSlotDuration(int remainingBudget) {
      final custom = requestedDuration;
      if (custom != null) {
        return remainingBudget >= custom ? custom : 0;
      }
      if (preferLightBlocks) return 25;
      if (remainingBudget >= 50) return 50;
      if (remainingBudget >= 25) return 25;
      return 0;
    }

    final blocks = <StudyPlanBlock>[];
    var dayOffset = 0;
    var usedMinutesToday = 0;
    var cursorMinute = initialMinuteForDay(0);

    if (cursorMinute + minSlot > latestEndMinute) {
      dayOffset = 1;
      cursorMinute = initialMinuteForDay(1);
    }

    for (final task in eligible.take(8)) {
      var remainingBudget = dailyAvailableMinutes - usedMinutesToday;
      var slotDuration = pickSlotDuration(remainingBudget);

      if (slotDuration == 0) {
        dayOffset++;
        usedMinutesToday = 0;
        cursorMinute = initialMinuteForDay(dayOffset);
        remainingBudget = dailyAvailableMinutes;
        slotDuration = pickSlotDuration(remainingBudget);
        if (slotDuration == 0) slotDuration = fallbackDaySlot();
      }

      var targetDate = DateTime(now.year, now.month, now.day + dayOffset);
      var freeStart = findNextFreeMinute(targetDate.weekday, cursorMinute, slotDuration);
      var avoidedClass = freeStart != cursorMinute;

      if (freeStart + slotDuration > latestEndMinute) {
        dayOffset++;
        usedMinutesToday = 0;
        targetDate = DateTime(now.year, now.month, now.day + dayOffset);
        cursorMinute = initialMinuteForDay(dayOffset);
        slotDuration = pickSlotDuration(dailyAvailableMinutes);
        if (slotDuration == 0) slotDuration = fallbackDaySlot();
        freeStart = findNextFreeMinute(targetDate.weekday, cursorMinute, slotDuration);
        avoidedClass = freeStart != cursorMinute;
      }

      final scheduled = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        freeStart ~/ 60,
        freeStart % 60,
      );

      final reasons = <String>[];
      if (matchesInstruction(task)) {
        reasons.add('Matched your focus note');
      } else if (task.isOverdue(now)) {
        reasons.add('Overdue · Urgent catch-up');
      } else if (task.subjectId != null && examBoostSubjectIds.contains(task.subjectId)) {
        reasons.add('Upcoming exam/quiz boost');
      } else if (task.dueAt != null) {
        reasons.add('Prioritized by deadline (${task.priority.label})');
      } else {
        reasons.add('${task.priority.label} priority');
      }
      if (requestedDuration != null) {
        reasons.add('Custom ${slotDuration}m block');
      }
      if (avoidedClass) {
        reasons.add('Scheduled around classes');
      }

      blocks.add(StudyPlanBlock(
        taskId: task.id,
        taskTitle: task.title,
        subjectId: task.subjectId,
        scheduledStart: scheduled,
        durationMinutes: slotDuration,
        reason: reasons.join(' · '),
      ));

      usedMinutesToday += slotDuration;
      cursorMinute = freeStart + slotDuration + breakMinutes;
    }

    return blocks;
  }

  /// Calculates consecutive days with >= minDailyMinutes recorded focus time.
  static int calculateFocusStreak(
    List<StudySession> sessions, {
    required DateTime now,
    int minDailyMinutes = 25,
  }) {
    final minutesByDay = <DateTime, int>{};
    for (final s in sessions) {
      if (s.status != StudySessionStatus.completed || s.actualMinutes <= 0) {
        continue;
      }
      final local = (s.completedAt ?? s.startedAt).toLocal();
      final key = DateTime(local.year, local.month, local.day);
      minutesByDay[key] = (minutesByDay[key] ?? 0) + s.actualMinutes;
    }

    var streak = 0;
    var cursor = DateTime(now.year, now.month, now.day);
    if ((minutesByDay[cursor] ?? 0) < minDailyMinutes) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while ((minutesByDay[cursor] ?? 0) >= minDailyMinutes) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Exports tasks to RFC-4180 compliant UTF-8 CSV.
  static String exportTasksCsv(List<TaskItem> tasks, Map<String, Subject> subjectMap) {
    String esc(String value) {
      final needsQuotes = value.contains(',') || value.contains('"') || value.contains('\n');
      final escaped = value.replaceAll('"', '""');
      return needsQuotes ? '"$escaped"' : escaped;
    }

    final buffer = StringBuffer();
    buffer.writeln('id,title,subject,priority,status,due_at,subtasks_done,subtasks_total');
    for (final t in tasks) {
      final subjectName = t.subjectId != null ? (subjectMap[t.subjectId]?.displayLabel ?? '') : '';
      buffer.writeln([
        esc(t.id),
        esc(t.title),
        esc(subjectName),
        esc(t.priority.label),
        esc(t.status.label),
        esc(t.dueAt?.toIso8601String() ?? ''),
        '${t.completedSubtasksCount}',
        '${t.subtasks.length}',
      ].join(','));
    }
    return buffer.toString();
  }

  /// Exports a versioned TaskMint JSON backup archive.
  static String exportBackupJson({
    required String profileId,
    required UserPreferences preferences,
    required List<Subject> subjects,
    required List<TaskItem> tasks,
    required List<AcademicEvent> events,
    required List<TimetableEntry> timetable,
    required List<StudySession> sessions,
    required List<NoteItem> notes,
    Map<String, dynamic>? gpaState,
  }) {
    final payload = {
      'schemaVersion': 1,
      'app': 'TaskMint',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'profileId': profileId,
      'preferences': preferences.toJson(),
      'subjects': subjects.map((e) => e.toJson()).toList(),
      'tasks': tasks.map((e) => e.toJson()).toList(),
      'academicEvents': events.map((e) => e.toJson()).toList(),
      'timetableEntries': timetable.map((e) => e.toJson()).toList(),
      'studySessions': sessions.map((e) => e.toJson()).toList(),
      'notes': notes.map((e) => e.toJson()).toList(),
      if (gpaState != null) 'gpaState': gpaState,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static List<T> _parseItems<T>(
    dynamic rawList,
    T Function(Map<String, dynamic> json) parser,
  ) {
    if (rawList is! List) return <T>[];
    final items = <T>[];
    for (final entry in rawList) {
      if (entry is Map<String, dynamic>) {
        items.add(parser(entry));
      }
    }
    return items;
  }

  /// Validates and parses a JSON backup before touching the database.
  static BackupBundle parseBackupJson(String rawJson, {required String targetProfileId}) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file must be a JSON object.');
    }
    final version = decoded['schemaVersion'];
    if (version != 1) {
      throw FormatException('Unsupported backup schema version: $version');
    }

    final subjects = _parseItems(
      decoded['subjects'],
      (e) => Subject.fromJson(e, fallbackProfileId: targetProfileId),
    );
    final tasks = _parseItems(
      decoded['tasks'],
      (e) => TaskItem.fromJson(e, fallbackProfileId: targetProfileId),
    );
    final events = _parseItems(
      decoded['academicEvents'],
      (e) => AcademicEvent.fromJson(e, fallbackProfileId: targetProfileId),
    );
    final timetable = _parseItems(
      decoded['timetableEntries'],
      (e) => TimetableEntry.fromJson(e, fallbackProfileId: targetProfileId),
    );
    final sessions = _parseItems(
      decoded['studySessions'],
      (e) => StudySession.fromJson(e, fallbackProfileId: targetProfileId),
    );
    final notes = _parseItems(
      decoded['notes'],
      (e) => NoteItem.fromJson(e, fallbackProfileId: targetProfileId),
    );

    UserPreferences? prefs;
    if (decoded['preferences'] is Map<String, dynamic>) {
      prefs = UserPreferences.fromJson(
        decoded['preferences'] as Map<String, dynamic>,
        fallbackProfileId: targetProfileId,
      );
    }

    Map<String, dynamic>? gpaState;
    if (decoded['gpaState'] is Map<String, dynamic>) {
      gpaState = Map<String, dynamic>.from(decoded['gpaState'] as Map<String, dynamic>);
    }

    return BackupBundle(
      subjects: subjects,
      tasks: tasks,
      events: events,
      timetable: timetable,
      sessions: sessions,
      notes: notes,
      preferences: prefs,
      gpaState: gpaState,
    );
  }
}

class BackupBundle {
  const BackupBundle({
    required this.subjects,
    required this.tasks,
    required this.events,
    required this.timetable,
    required this.sessions,
    required this.notes,
    this.preferences,
    this.gpaState,
  });

  final List<Subject> subjects;
  final List<TaskItem> tasks;
  final List<AcademicEvent> events;
  final List<TimetableEntry> timetable;
  final List<StudySession> sessions;
  final List<NoteItem> notes;
  final UserPreferences? preferences;
  final Map<String, dynamic>? gpaState;
}