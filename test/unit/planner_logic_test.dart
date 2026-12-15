import 'package:flutter_test/flutter_test.dart';
import 'package:task_mint/domain/models/study_session.dart';
import 'package:task_mint/domain/models/subject.dart';
import 'package:task_mint/domain/models/task_item.dart';
import 'package:task_mint/domain/models/timetable_entry.dart';
import 'package:task_mint/domain/models/user_preferences.dart';
import 'package:task_mint/domain/services/planner_services.dart';

void main() {
  test('detectFreeGaps finds study gap between lectures', () {
    final now = DateTime.now();
    final entries = [
      TimetableEntry(
        id: '1',
        profileId: 'p',
        subjectId: 's1',
        weekday: 1,
        startMinutes: 10 * 60,
        endMinutes: 11 * 60,
        createdAt: now,
        updatedAt: now,
      ),
      TimetableEntry(
        id: '2',
        profileId: 'p',
        subjectId: 's2',
        weekday: 1,
        startMinutes: 12 * 60 + 30,
        endMinutes: 13 * 60 + 30,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final gaps = PlannerServices.detectFreeGaps(entries, weekday: 1);
    expect(gaps.length, 1);
    expect(gaps.first.durationMinutes, 90);
  });

  test('export and parse JSON backup round-trip preserves tasks and subjects', () {
    final now = DateTime.now().toUtc();
    final subject = Subject(
      id: 'sub1',
      profileId: 'p1',
      name: 'Data Structures',
      courseCode: 'CS 201',
      createdAt: now,
      updatedAt: now,
    );
    final task = TaskItem(
      id: 't1',
      profileId: 'p1',
      subjectId: 'sub1',
      title: 'Trace binary search',
      priority: TaskPriority.high,
      createdAt: now,
      updatedAt: now,
    );

    final jsonStr = PlannerServices.exportBackupJson(
      profileId: 'p1',
      preferences: const UserPreferences(profileId: 'p1'),
      subjects: [subject],
      tasks: [task],
      events: const [],
      timetable: const [],
      sessions: const [],
      notes: const [],
    );

    final parsed = PlannerServices.parseBackupJson(jsonStr, targetProfileId: 'p1');
    expect(parsed.subjects.length, 1);
    expect(parsed.tasks.length, 1);
    expect(parsed.tasks.first.title, 'Trace binary search');
  });

  test('calculateFocusStreak counts consecutive days with >= 25 min', () {
    final now = DateTime(2026, 10, 20, 14, 0);
    final sessions = [
      StudySession(
        id: '1',
        profileId: 'p',
        mode: FocusProtocolMode.classic,
        plannedMinutes: 25,
        actualMinutes: 25,
        status: StudySessionStatus.completed,
        startedAt: now,
        completedAt: now,
        createdAt: now,
      ),
      StudySession(
        id: '2',
        profileId: 'p',
        mode: FocusProtocolMode.classic,
        plannedMinutes: 25,
        actualMinutes: 30,
        status: StudySessionStatus.completed,
        startedAt: now.subtract(const Duration(days: 1)),
        completedAt: now.subtract(const Duration(days: 1)),
        createdAt: now,
      ),
    ];

    expect(PlannerServices.calculateFocusStreak(sessions, now: now), 2);
  });
}
