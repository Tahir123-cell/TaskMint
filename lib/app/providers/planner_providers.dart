import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/drift_planner_repository.dart';
import '../../domain/models/academic_event.dart';
import '../../domain/models/note_item.dart';
import '../../domain/models/study_session.dart';
import '../../domain/models/subject.dart';
import '../../domain/models/task_item.dart';
import '../../domain/models/timetable_entry.dart';
import '../../domain/models/user_preferences.dart';
import '../../domain/services/firebase_auth_service.dart';
import '../../domain/services/notification_service.dart';
import 'local_session_providers.dart';

final firebaseUserProvider = StreamProvider<User?>((ref) async* {
  yield FirebaseAuthService.currentUser;
  await for (final user in FirebaseAuthService.authStateChanges()) {
    yield user;
  }
});

final plannerRepositoryProvider = Provider<DriftPlannerRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = DriftPlannerRepository(db);
  ref.onDispose(repo.dispose);
  return repo;
});

final plannerTickProvider = StreamProvider<int>((ref) async* {
  final repo = ref.watch(plannerRepositoryProvider);
  var tick = 0;
  yield tick;
  await for (final _ in repo.onChanged) {
    tick++;
    yield tick;
  }
});

final activeProfileIdProvider = Provider<String>((ref) {
  final session = ref.watch(localSessionProvider).asData?.value;
  return session?.activeGuestProfileId ?? session?.guestProfileId ?? 'guest_local';
});

final userPreferencesProvider = FutureProvider<UserPreferences>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getPreferences(profileId);
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(userPreferencesProvider).asData?.value.themeMode ?? ThemeMode.system;
});

final subjectsProvider = FutureProvider<List<Subject>>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getSubjects(profileId);
});

final tasksProvider = FutureProvider<List<TaskItem>>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getTasks(profileId);
});

final academicEventsProvider = FutureProvider<List<AcademicEvent>>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getEvents(profileId);
});

final timetableProvider = FutureProvider<List<TimetableEntry>>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getTimetable(profileId);
});

final studySessionsProvider = FutureProvider<List<StudySession>>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getStudySessions(profileId);
});

final notesProvider = FutureProvider<List<NoteItem>>((ref) async {
  ref.watch(plannerTickProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  return ref.watch(plannerRepositoryProvider).getNotes(profileId);
});

final notificationSyncProvider = Provider<void>((ref) {
  final prefs = ref.watch(userPreferencesProvider).asData?.value;
  final subjects = ref.watch(subjectsProvider).asData?.value;
  final timetable = ref.watch(timetableProvider).asData?.value;
  final events = ref.watch(academicEventsProvider).asData?.value;
  final tasks = ref.watch(tasksProvider).asData?.value;

  if (prefs == null ||
      subjects == null ||
      timetable == null ||
      events == null ||
      tasks == null) {
    return;
  }

  NotificationService.scheduleSync(
    enabled: prefs.notificationsEnabled,
    subjects: subjects,
    timetable: timetable,
    events: events,
    tasks: tasks,
  );
});