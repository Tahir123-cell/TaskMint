import 'dart:async';
import 'dart:convert';
import 'dart:math';


import 'package:drift/drift.dart';
import 'package:flutter/material.dart';

import '../../domain/models/academic_event.dart';
import '../../domain/models/note_item.dart';
import '../../domain/models/study_session.dart';
import '../../domain/models/subject.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/timetable_entry.dart';
import '../../domain/models/user_preferences.dart';
import '../../domain/services/planner_services.dart';
import '../local/database/app_database.dart';

class DriftPlannerRepository {
  DriftPlannerRepository(this._db);

  final AppDatabase _db;
  final _changes = StreamController<void>.broadcast();
  final _avatarChanges = StreamController<void>.broadcast();
  final Map<String, Uint8List?> _avatarCache = {};
  final Set<String> _avatarLoaded = {};
  final _random = Random();

  Stream<void> get onChanged => _changes.stream;
  Stream<void> get onAvatarChanged => _avatarChanges.stream;

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void dispose() {
    _changes.close();
    _avatarChanges.close();
  }

  String newId(String prefix) {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(1 << 20).toRadixString(36);
    return '${prefix}_${ts}_$rand';
  }

  // ---------- PREFERENCES ----------
  Future<UserPreferences> getPreferences(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM user_preferences WHERE profile_id = ?',
      variables: [Variable.withString(profileId)],
    ).get();

    if (rows.isEmpty) {
      return UserPreferences(profileId: profileId);
    }
    final r = rows.first.data;
    final themeStr = r['theme_mode'] as String?;
    return UserPreferences(
      profileId: profileId,
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeStr,
        orElse: () => ThemeMode.system,
      ),
      dailyGoalMinutes: (r['daily_goal_minutes'] as int?) ?? 50,
      weekStartDay: (r['week_start_day'] as int?) ?? DateTime.monday,
      notificationsEnabled: ((r['notifications_enabled'] as int?) ?? 1) == 1,
      aiConsentGiven: ((r['ai_consent_given'] as int?) ?? 0) == 1,
      displayName: (r['display_name'] as String?) ?? '',
      accountEmail: r['account_email'] as String?,
    );
  }

  Future<void> savePreferences(UserPreferences prefs) async {
    await _db.customStatement(
      '''
      INSERT INTO user_preferences (
        profile_id, theme_mode, daily_goal_minutes, week_start_day,
        notifications_enabled, ai_consent_given, display_name, account_email, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(profile_id) DO UPDATE SET
        theme_mode = excluded.theme_mode,
        daily_goal_minutes = excluded.daily_goal_minutes,
        week_start_day = excluded.week_start_day,
        notifications_enabled = excluded.notifications_enabled,
        ai_consent_given = excluded.ai_consent_given,
        display_name = excluded.display_name,
        account_email = excluded.account_email,
        updated_at = excluded.updated_at
      ''',
      [
        prefs.profileId,
        prefs.themeMode.name,
        prefs.dailyGoalMinutes,
        prefs.weekStartDay,
        prefs.notificationsEnabled ? 1 : 0,
        prefs.aiConsentGiven ? 1 : 0,
        prefs.displayName,
        prefs.accountEmail,
        DateTime.now().toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  // ---------- SUBJECTS ----------
  Future<List<Subject>> getSubjects(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM subjects WHERE profile_id = ? ORDER BY is_archived ASC, name ASC',
      variables: [Variable.withString(profileId)],
    ).get();

    return rows.map((row) {
      final d = row.data;
      return Subject(
        id: d['id'] as String,
        profileId: d['profile_id'] as String,
        name: d['name'] as String,
        courseCode: (d['course_code'] as String?) ?? '',
        semester: (d['semester'] as String?) ?? 'Fall 2026',
        colorHex: (d['color_hex'] as int?) ?? 0xFF175642,
        instructor: (d['instructor'] as String?) ?? '',
        notes: (d['notes'] as String?) ?? '',
        isArchived: ((d['is_archived'] as int?) ?? 0) == 1,
        createdAt: DateTime.parse(d['created_at'] as String),
        updatedAt: DateTime.parse(d['updated_at'] as String),
      );
    }).toList();
  }

  Future<void> upsertSubject(Subject subject) async {
    await _db.customStatement(
      '''
      INSERT INTO subjects (
        id, profile_id, name, course_code, semester, color_hex,
        instructor, notes, is_archived, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        name = excluded.name,
        course_code = excluded.course_code,
        semester = excluded.semester,
        color_hex = excluded.color_hex,
        instructor = excluded.instructor,
        notes = excluded.notes,
        is_archived = excluded.is_archived,
        updated_at = excluded.updated_at
      ''',
      [
        subject.id,
        subject.profileId,
        subject.name,
        subject.courseCode,
        subject.semester,
        subject.colorHex,
        subject.instructor,
        subject.notes,
        subject.isArchived ? 1 : 0,
        subject.createdAt.toUtc().toIso8601String(),
        subject.updatedAt.toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  Future<void> deleteSubject(String subjectId) async {
    await _db.transaction(() async {
      await _db.customStatement(
        'UPDATE tasks SET subject_id = NULL WHERE subject_id = ?',
        [subjectId],
      );
      await _db.customStatement(
        'UPDATE academic_events SET subject_id = NULL WHERE subject_id = ?',
        [subjectId],
      );
      await _db.customStatement(
        'UPDATE notes SET subject_id = NULL WHERE subject_id = ?',
        [subjectId],
      );
      await _db.customStatement(
        'DELETE FROM timetable_entries WHERE subject_id = ?',
        [subjectId],
      );
      await _db.customStatement('DELETE FROM subjects WHERE id = ?', [subjectId]);
    });
    _notify();
  }

  // ---------- TASKS ----------
  Future<List<TaskItem>> getTasks(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM tasks WHERE profile_id = ? ORDER BY due_at IS NULL, due_at ASC, created_at DESC',
      variables: [Variable.withString(profileId)],
    ).get();

    return rows.map((row) {
      final d = row.data;
      final tagsList = (jsonDecode((d['tags_json'] as String?) ?? '[]') as List<dynamic>)
          .map((e) => '$e')
          .toList();
      final subtasksList = [
        for (final item in (jsonDecode((d['subtasks_json'] as String?) ?? '[]') as List))
          if (item is Map<String, dynamic>) SubtaskItem.fromJson(item),
      ];

      return TaskItem(
        id: d['id'] as String,
        profileId: d['profile_id'] as String,
        subjectId: d['subject_id'] as String?,
        title: d['title'] as String,
        description: (d['description'] as String?) ?? '',
        status: TaskStatus.fromName(d['status'] as String?),
        priority: TaskPriority.fromName(d['priority'] as String?),
        dueAt: d['due_at'] != null ? DateTime.tryParse(d['due_at'] as String) : null,
        tags: tagsList,
        subtasks: subtasksList,
        reminderAt:
            d['reminder_at'] != null ? DateTime.tryParse(d['reminder_at'] as String) : null,
        completedAt:
            d['completed_at'] != null ? DateTime.tryParse(d['completed_at'] as String) : null,
        createdAt: DateTime.parse(d['created_at'] as String),
        updatedAt: DateTime.parse(d['updated_at'] as String),
      );
    }).toList();
  }

  Future<void> upsertTask(TaskItem task) async {
    await _db.customStatement(
      '''
      INSERT INTO tasks (
        id, profile_id, subject_id, title, description, status, priority,
        due_at, tags_json, subtasks_json, reminder_at, completed_at, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        subject_id = excluded.subject_id,
        title = excluded.title,
        description = excluded.description,
        status = excluded.status,
        priority = excluded.priority,
        due_at = excluded.due_at,
        tags_json = excluded.tags_json,
        subtasks_json = excluded.subtasks_json,
        reminder_at = excluded.reminder_at,
        completed_at = excluded.completed_at,
        updated_at = excluded.updated_at
      ''',
      [
        task.id,
        task.profileId,
        task.subjectId,
        task.title,
        task.description,
        task.status.name,
        task.priority.name,
        task.dueAt?.toUtc().toIso8601String(),
        jsonEncode(task.tags),
        jsonEncode(task.subtasks.map((e) => e.toJson()).toList()),
        task.reminderAt?.toUtc().toIso8601String(),
        task.completedAt?.toUtc().toIso8601String(),
        task.createdAt.toUtc().toIso8601String(),
        task.updatedAt.toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  Future<void> deleteTask(String taskId) async {
    await _db.customStatement('DELETE FROM tasks WHERE id = ?', [taskId]);
    _notify();
  }

  // ---------- ACADEMIC EVENTS ----------
  Future<List<AcademicEvent>> getEvents(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM academic_events WHERE profile_id = ? ORDER BY starts_at ASC',
      variables: [Variable.withString(profileId)],
    ).get();

    return rows.map((row) {
      final d = row.data;
      final syllabus = [
        for (final item in (jsonDecode((d['syllabus_json'] as String?) ?? '[]') as List))
          if (item is Map<String, dynamic>) SyllabusTopic.fromJson(item),
      ];
      return AcademicEvent(
        id: d['id'] as String,
        profileId: d['profile_id'] as String,
        subjectId: d['subject_id'] as String?,
        type: AcademicEventType.fromName(d['type'] as String?),
        title: d['title'] as String,
        startsAt: DateTime.parse(d['starts_at'] as String),
        endsAt: d['ends_at'] != null ? DateTime.tryParse(d['ends_at'] as String) : null,
        location: (d['location'] as String?) ?? '',
        gradeWeight: (d['grade_weight'] as String?) ?? '',
        syllabusTopics: syllabus,
        status: AcademicEventStatus.fromName(d['status'] as String?),
        notes: (d['notes'] as String?) ?? '',
        createdAt: DateTime.parse(d['created_at'] as String),
        updatedAt: DateTime.parse(d['updated_at'] as String),
      );
    }).toList();
  }

  Future<void> upsertEvent(AcademicEvent event) async {
    await _db.customStatement(
      '''
      INSERT INTO academic_events (
        id, profile_id, subject_id, type, title, starts_at, ends_at,
        location, grade_weight, syllabus_json, status, notes, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        subject_id = excluded.subject_id,
        type = excluded.type,
        title = excluded.title,
        starts_at = excluded.starts_at,
        ends_at = excluded.ends_at,
        location = excluded.location,
        grade_weight = excluded.grade_weight,
        syllabus_json = excluded.syllabus_json,
        status = excluded.status,
        notes = excluded.notes,
        updated_at = excluded.updated_at
      ''',
      [
        event.id,
        event.profileId,
        event.subjectId,
        event.type.name,
        event.title,
        event.startsAt.toUtc().toIso8601String(),
        event.endsAt?.toUtc().toIso8601String(),
        event.location,
        event.gradeWeight,
        jsonEncode(event.syllabusTopics.map((e) => e.toJson()).toList()),
        event.status.name,
        event.notes,
        event.createdAt.toUtc().toIso8601String(),
        event.updatedAt.toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  Future<void> deleteEvent(String eventId) async {
    await _db.customStatement('DELETE FROM academic_events WHERE id = ?', [eventId]);
    _notify();
  }

  // ---------- TIMETABLE ----------
  Future<List<TimetableEntry>> getTimetable(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM timetable_entries WHERE profile_id = ? ORDER BY weekday ASC, start_minutes ASC',
      variables: [Variable.withString(profileId)],
    ).get();

    return rows.map((row) {
      final d = row.data;
      return TimetableEntry(
        id: d['id'] as String,
        profileId: d['profile_id'] as String,
        subjectId: d['subject_id'] as String,
        weekday: d['weekday'] as int,
        startMinutes: d['start_minutes'] as int,
        endMinutes: d['end_minutes'] as int,
        location: (d['location'] as String?) ?? '',
        createdAt: DateTime.parse(d['created_at'] as String),
        updatedAt: DateTime.parse(d['updated_at'] as String),
      );
    }).toList();
  }

  Future<void> upsertTimetableEntry(TimetableEntry entry) async {
    await _db.customStatement(
      '''
      INSERT INTO timetable_entries (
        id, profile_id, subject_id, weekday, start_minutes, end_minutes,
        location, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        subject_id = excluded.subject_id,
        weekday = excluded.weekday,
        start_minutes = excluded.start_minutes,
        end_minutes = excluded.end_minutes,
        location = excluded.location,
        updated_at = excluded.updated_at
      ''',
      [
        entry.id,
        entry.profileId,
        entry.subjectId,
        entry.weekday,
        entry.startMinutes,
        entry.endMinutes,
        entry.location,
        entry.createdAt.toUtc().toIso8601String(),
        entry.updatedAt.toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  Future<void> deleteTimetableEntry(String entryId) async {
    await _db.customStatement('DELETE FROM timetable_entries WHERE id = ?', [entryId]);
    _notify();
  }

  // ---------- STUDY SESSIONS ----------
  Future<List<StudySession>> getStudySessions(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM study_sessions WHERE profile_id = ? ORDER BY started_at DESC',
      variables: [Variable.withString(profileId)],
    ).get();

    return rows.map((row) {
      final d = row.data;
      return StudySession(
        id: d['id'] as String,
        profileId: d['profile_id'] as String,
        subjectId: d['subject_id'] as String?,
        taskId: d['task_id'] as String?,
        mode: FocusProtocolMode.fromName(d['mode'] as String?),
        plannedMinutes: (d['planned_minutes'] as int?) ?? 25,
        actualMinutes: (d['actual_minutes'] as int?) ?? 0,
        status: StudySessionStatus.fromName(d['status'] as String?),
        startedAt: DateTime.parse(d['started_at'] as String),
        completedAt:
            d['completed_at'] != null ? DateTime.tryParse(d['completed_at'] as String) : null,
        createdAt: DateTime.parse(d['created_at'] as String),
      );
    }).toList();
  }

  Future<void> insertStudySession(StudySession session) async {
    await _db.customStatement(
      '''
      INSERT INTO study_sessions (
        id, profile_id, subject_id, task_id, mode, planned_minutes,
        actual_minutes, status, started_at, completed_at, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        actual_minutes = excluded.actual_minutes,
        status = excluded.status,
        completed_at = excluded.completed_at
      ''',
      [
        session.id,
        session.profileId,
        session.subjectId,
        session.taskId,
        session.mode.name,
        session.plannedMinutes,
        session.actualMinutes,
        session.status.name,
        session.startedAt.toUtc().toIso8601String(),
        session.completedAt?.toUtc().toIso8601String(),
        session.createdAt.toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  Future<void> deleteStudySession(String sessionId) async {
    await _db.customStatement('DELETE FROM study_sessions WHERE id = ?', [sessionId]);
    _notify();
  }

  // ---------- NOTES ----------
  Future<List<NoteItem>> getNotes(String profileId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM notes WHERE profile_id = ? ORDER BY updated_at DESC',
      variables: [Variable.withString(profileId)],
    ).get();

    return rows.map((row) {
      final d = row.data;
      return NoteItem(
        id: d['id'] as String,
        profileId: d['profile_id'] as String,
        subjectId: d['subject_id'] as String?,
        taskId: d['task_id'] as String?,
        title: d['title'] as String,
        body: (d['body'] as String?) ?? '',
        createdAt: DateTime.parse(d['created_at'] as String),
        updatedAt: DateTime.parse(d['updated_at'] as String),
      );
    }).toList();
  }

  Future<void> upsertNote(NoteItem note) async {
    await _db.customStatement(
      '''
      INSERT INTO notes (
        id, profile_id, subject_id, task_id, title, body, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        subject_id = excluded.subject_id,
        task_id = excluded.task_id,
        title = excluded.title,
        body = excluded.body,
        updated_at = excluded.updated_at
      ''',
      [
        note.id,
        note.profileId,
        note.subjectId,
        note.taskId,
        note.title,
        note.body,
        note.createdAt.toUtc().toIso8601String(),
        note.updatedAt.toUtc().toIso8601String(),
      ],
    );
    _notify();
  }

  Future<void> deleteNote(String noteId) async {
    await _db.customStatement('DELETE FROM notes WHERE id = ?', [noteId]);
    _notify();
  }

  // ---------- RESTORE & SAMPLE SEED ----------
  Future<void> restoreBackup({
    required String profileId,
    required BackupBundle bundle,
    required bool replaceExisting,
  }) async {
    await _db.transaction(() async {
      if (replaceExisting) {
        await _db.customStatement('DELETE FROM subjects WHERE profile_id = ?', [profileId]);
        await _db.customStatement('DELETE FROM tasks WHERE profile_id = ?', [profileId]);
        await _db.customStatement('DELETE FROM academic_events WHERE profile_id = ?', [profileId]);
        await _db.customStatement('DELETE FROM timetable_entries WHERE profile_id = ?', [profileId]);
        await _db.customStatement('DELETE FROM study_sessions WHERE profile_id = ?', [profileId]);
        await _db.customStatement('DELETE FROM notes WHERE profile_id = ?', [profileId]);
      }
      for (final s in bundle.subjects) {
        await upsertSubject(Subject(
          id: s.id,
          profileId: profileId,
          name: s.name,
          courseCode: s.courseCode,
          semester: s.semester,
          colorHex: s.colorHex,
          instructor: s.instructor,
          notes: s.notes,
          isArchived: s.isArchived,
          createdAt: s.createdAt,
          updatedAt: s.updatedAt,
        ));
      }
      for (final t in bundle.tasks) {
        await upsertTask(TaskItem(
          id: t.id,
          profileId: profileId,
          subjectId: t.subjectId,
          title: t.title,
          description: t.description,
          status: t.status,
          priority: t.priority,
          dueAt: t.dueAt,
          tags: t.tags,
          subtasks: t.subtasks,
          reminderAt: t.reminderAt,
          completedAt: t.completedAt,
          createdAt: t.createdAt,
          updatedAt: t.updatedAt,
        ));
      }
      for (final e in bundle.events) {
        await upsertEvent(AcademicEvent(
          id: e.id,
          profileId: profileId,
          subjectId: e.subjectId,
          type: e.type,
          title: e.title,
          startsAt: e.startsAt,
          endsAt: e.endsAt,
          location: e.location,
          gradeWeight: e.gradeWeight,
          syllabusTopics: e.syllabusTopics,
          status: e.status,
          notes: e.notes,
          createdAt: e.createdAt,
          updatedAt: e.updatedAt,
        ));
      }
      for (final tt in bundle.timetable) {
        await upsertTimetableEntry(TimetableEntry(
          id: tt.id,
          profileId: profileId,
          subjectId: tt.subjectId,
          weekday: tt.weekday,
          startMinutes: tt.startMinutes,
          endMinutes: tt.endMinutes,
          location: tt.location,
          createdAt: tt.createdAt,
          updatedAt: tt.updatedAt,
        ));
      }
      for (final ss in bundle.sessions) {
        await insertStudySession(StudySession(
          id: ss.id,
          profileId: profileId,
          subjectId: ss.subjectId,
          taskId: ss.taskId,
          mode: ss.mode,
          plannedMinutes: ss.plannedMinutes,
          actualMinutes: ss.actualMinutes,
          status: ss.status,
          startedAt: ss.startedAt,
          completedAt: ss.completedAt,
          createdAt: ss.createdAt,
        ));
      }
      for (final n in bundle.notes) {
        await upsertNote(NoteItem(
          id: n.id,
          profileId: profileId,
          subjectId: n.subjectId,
          taskId: n.taskId,
          title: n.title,
          body: n.body,
          createdAt: n.createdAt,
          updatedAt: n.updatedAt,
        ));
      }
      if (bundle.preferences != null) {
        await savePreferences(UserPreferences(
          profileId: profileId,
          themeMode: bundle.preferences!.themeMode,
          dailyGoalMinutes: bundle.preferences!.dailyGoalMinutes,
          weekStartDay: bundle.preferences!.weekStartDay,
          notificationsEnabled: bundle.preferences!.notificationsEnabled,
          aiConsentGiven: bundle.preferences!.aiConsentGiven,
          displayName: bundle.preferences!.displayName,
          accountEmail: bundle.preferences!.accountEmail,
        ));
      }
      if (bundle.gpaState != null) {
        await saveProfileBlob(profileId, 'gpa_state', jsonEncode(bundle.gpaState));
      }
    });
    _notify();
  }

  /// Optional helper so the user can populate realistic demo data from Profile -> Load Sample Semester.
  Future<void> seedSampleSemester(String profileId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final csId = 'sub_cs201_$profileId';
    final mathId = 'sub_math201_$profileId';
    final engId = 'sub_eng102_$profileId';

    await upsertSubject(Subject(
      id: csId,
      profileId: profileId,
      name: 'Data Structures',
      courseCode: 'CS 201',
      semester: 'Fall 2026',
      colorHex: 0xFF175642,
      instructor: 'Dr. Kamran',
      createdAt: now,
      updatedAt: now,
    ));
    await upsertSubject(Subject(
      id: mathId,
      profileId: profileId,
      name: 'Linear Algebra',
      courseCode: 'MATH 201',
      semester: 'Fall 2026',
      colorHex: 0xFF2563EB,
      instructor: 'Prof. Nadia',
      createdAt: now,
      updatedAt: now,
    ));
    await upsertSubject(Subject(
      id: engId,
      profileId: profileId,
      name: 'Academic Writing',
      courseCode: 'ENG 102',
      semester: 'Fall 2026',
      colorHex: 0xFFB45309,
      instructor: 'Ms. Hina',
      createdAt: now,
      updatedAt: now,
    ));

    await upsertTask(TaskItem(
      id: 'task_1_$profileId',
      profileId: profileId,
      subjectId: csId,
      title: 'Trace binary search tree insertions',
      description: 'Complete dry-run diagrams for balanced and skewed trees.',
      priority: TaskPriority.high,
      dueAt: today.add(const Duration(hours: 16)),
      subtasks: const [
        SubtaskItem(id: 'st_1', title: 'Review lecture slides', isCompleted: true),
        SubtaskItem(id: 'st_2', title: 'Trace 6 insertion cases', isCompleted: true),
        SubtaskItem(id: 'st_3', title: 'Analyze worst-case complexity', isCompleted: false),
        SubtaskItem(id: 'st_4', title: 'Upload PDF to portal', isCompleted: false),
      ],
      createdAt: now,
      updatedAt: now,
    ));
    await upsertTask(TaskItem(
      id: 'task_2_$profileId',
      profileId: profileId,
      subjectId: mathId,
      title: 'Review vector spaces & eigenvalues',
      priority: TaskPriority.medium,
      dueAt: today.add(const Duration(hours: 19)),
      createdAt: now,
      updatedAt: now,
    ));
    await upsertTask(TaskItem(
      id: 'task_3_$profileId',
      profileId: profileId,
      subjectId: engId,
      title: 'Finalize literature review citations',
      priority: TaskPriority.urgent,
      dueAt: today.subtract(const Duration(hours: 5)),
      createdAt: now,
      updatedAt: now,
    ));

    await upsertEvent(AcademicEvent(
      id: 'ev_1_$profileId',
      profileId: profileId,
      subjectId: csId,
      type: AcademicEventType.assignment,
      title: 'Submit Lab 3 Report',
      startsAt: today.add(const Duration(days: 1, hours: 17)),
      gradeWeight: '10% of Lab Grade',
      createdAt: now,
      updatedAt: now,
    ));
    await upsertEvent(AcademicEvent(
      id: 'ev_2_$profileId',
      profileId: profileId,
      subjectId: mathId,
      type: AcademicEventType.exam,
      title: 'Linear Algebra Midterm',
      startsAt: today.add(const Duration(days: 5, hours: 9)),
      endsAt: today.add(const Duration(days: 5, hours: 11)),
      location: 'Hall C · Seat B-14',
      gradeWeight: '25% of Final Grade',
      syllabusTopics: const [
        SyllabusTopic(title: 'Gaussian elimination & rank', covered: true),
        SyllabusTopic(title: 'Eigenvalues & diagonalization', covered: false),
        SyllabusTopic(title: 'Orthogonality & projections', covered: false),
      ],
      createdAt: now,
      updatedAt: now,
    ));

    await upsertTimetableEntry(TimetableEntry(
      id: 'tt_1_$profileId',
      profileId: profileId,
      subjectId: csId,
      weekday: now.weekday,
      startMinutes: 10 * 60,
      endMinutes: 11 * 60,
      location: 'Lab B',
      createdAt: now,
      updatedAt: now,
    ));
    await upsertTimetableEntry(TimetableEntry(
      id: 'tt_2_$profileId',
      profileId: profileId,
      subjectId: mathId,
      weekday: now.weekday,
      startMinutes: 12 * 60 + 30,
      endMinutes: 13 * 60 + 30,
      location: 'Room 204',
      createdAt: now,
      updatedAt: now,
    ));

    await insertStudySession(StudySession(
      id: 'ss_1_$profileId',
      profileId: profileId,
      subjectId: csId,
      taskId: 'task_1_$profileId',
      mode: FocusProtocolMode.classic,
      plannedMinutes: 25,
      actualMinutes: 25,
      status: StudySessionStatus.completed,
      startedAt: now.subtract(const Duration(hours: 2)),
      completedAt: now.subtract(const Duration(hours: 1, minutes: 35)),
      createdAt: now,
    ));

    await upsertNote(NoteItem(
      id: 'note_1_$profileId',
      profileId: profileId,
      subjectId: mathId,
      title: 'Eigenvalue derivation',
      body: '# Characteristic Equation\n\n1. Start from A * v = lambda * v\n2. Factor out v: (A - lambda * I) * v = 0\n3. Require determinant zero: det(A - lambda * I) = 0',
      createdAt: now,
      updatedAt: now,
    ));
  }

  // ---------- PROFILE BLOBS (AVATAR & GPA PERSISTENCE) ----------
  Future<String?> getProfileBlob(String profileId, String key) async {
    final rows = await _db.customSelect(
      'SELECT blob_value FROM profile_blobs WHERE profile_id = ? AND blob_key = ?',
      variables: [
        Variable.withString(profileId),
        Variable.withString(key),
      ],
    ).get();
    if (rows.isEmpty) return null;
    return rows.first.data['blob_value'] as String?;
  }

  Future<void> saveProfileBlob(String profileId, String key, String value) async {
    await _db.customStatement(
      '''
      INSERT INTO profile_blobs (profile_id, blob_key, blob_value, updated_at)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(profile_id, blob_key) DO UPDATE SET
        blob_value = excluded.blob_value,
        updated_at = excluded.updated_at
      ''',
      [
        profileId,
        key,
        value,
        DateTime.now().toUtc().toIso8601String(),
      ],
    );
  }

  Future<void> deleteProfileBlob(String profileId, String key) async {
    await _db.customStatement(
      'DELETE FROM profile_blobs WHERE profile_id = ? AND blob_key = ?',
      [profileId, key],
    );
  }

  Future<Uint8List?> getProfileAvatar(String profileId) async {
    if (_avatarLoaded.contains(profileId)) {
      return _avatarCache[profileId];
    }
    final b64 = await getProfileBlob(profileId, 'profile_avatar');
    Uint8List? bytes;
    if (b64 != null && b64.isNotEmpty) {
      try {
        bytes = base64Decode(b64);
      } catch (_) {
        bytes = null;
      }
    }
    _avatarCache[profileId] = bytes;
    _avatarLoaded.add(profileId);
    return bytes;
  }

  Future<void> saveProfileAvatar(String profileId, Uint8List? bytes) async {
    if (bytes == null || bytes.isEmpty) {
      await deleteProfileBlob(profileId, 'profile_avatar');
      _avatarCache[profileId] = null;
    } else {
      await saveProfileBlob(profileId, 'profile_avatar', base64Encode(bytes));
      _avatarCache[profileId] = bytes;
    }
    _avatarLoaded.add(profileId);
    if (!_avatarChanges.isClosed) _avatarChanges.add(null);
  }
}