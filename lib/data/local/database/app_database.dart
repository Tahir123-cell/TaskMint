import 'package:drift/drift.dart';

import 'database_connection.dart';
import 'tables/app_install_states.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [AppInstallStates])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? openPlannerConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await transaction(() async {
            await migrator.createAll();
            await into(appInstallStates).insert(
              const AppInstallStatesCompanion(id: Value(1)),
            );
            await _createPlannerTables();
          });
        },
        onUpgrade: (migrator, from, to) async {
          await transaction(() async {
            if (from < 2) {
              await _createPlannerTables();
            }
            if (from < 3) {
              await _createProfileBlobsTable();
            }
          });
        },
      );

  Future<void> _createPlannerTables() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS subjects (
        id TEXT PRIMARY KEY,
        profile_id TEXT NOT NULL,
        name TEXT NOT NULL,
        course_code TEXT NOT NULL DEFAULT '',
        semester TEXT NOT NULL DEFAULT 'Fall 2026',
        color_hex INTEGER NOT NULL DEFAULT 4279719490,
        instructor TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS tasks (
        id TEXT PRIMARY KEY,
        profile_id TEXT NOT NULL,
        subject_id TEXT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'open',
        priority TEXT NOT NULL DEFAULT 'medium',
        due_at TEXT,
        tags_json TEXT NOT NULL DEFAULT '[]',
        subtasks_json TEXT NOT NULL DEFAULT '[]',
        reminder_at TEXT,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS academic_events (
        id TEXT PRIMARY KEY,
        profile_id TEXT NOT NULL,
        subject_id TEXT,
        type TEXT NOT NULL DEFAULT 'assignment',
        title TEXT NOT NULL,
        starts_at TEXT NOT NULL,
        ends_at TEXT,
        location TEXT NOT NULL DEFAULT '',
        grade_weight TEXT NOT NULL DEFAULT '',
        syllabus_json TEXT NOT NULL DEFAULT '[]',
        status TEXT NOT NULL DEFAULT 'notStarted',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS timetable_entries (
        id TEXT PRIMARY KEY,
        profile_id TEXT NOT NULL,
        subject_id TEXT NOT NULL,
        weekday INTEGER NOT NULL,
        start_minutes INTEGER NOT NULL,
        end_minutes INTEGER NOT NULL,
        location TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS study_sessions (
        id TEXT PRIMARY KEY,
        profile_id TEXT NOT NULL,
        subject_id TEXT,
        task_id TEXT,
        mode TEXT NOT NULL DEFAULT 'classic',
        planned_minutes INTEGER NOT NULL DEFAULT 25,
        actual_minutes INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'completed',
        started_at TEXT NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS notes (
        id TEXT PRIMARY KEY,
        profile_id TEXT NOT NULL,
        subject_id TEXT,
        task_id TEXT,
        title TEXT NOT NULL,
        body TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await customStatement('''
      CREATE TABLE IF NOT EXISTS user_preferences (
        profile_id TEXT PRIMARY KEY,
        theme_mode TEXT NOT NULL DEFAULT 'system',
        daily_goal_minutes INTEGER NOT NULL DEFAULT 50,
        week_start_day INTEGER NOT NULL DEFAULT 1,
        notifications_enabled INTEGER NOT NULL DEFAULT 1,
        ai_consent_given INTEGER NOT NULL DEFAULT 0,
        display_name TEXT NOT NULL DEFAULT '',
        account_email TEXT,
        updated_at TEXT NOT NULL
      );
    ''');

    await _createProfileBlobsTable();

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tasks_profile_due ON tasks(profile_id, due_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_events_profile_start ON academic_events(profile_id, starts_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_timetable_profile_day ON timetable_entries(profile_id, weekday);',
    );
  }

  Future<void> _createProfileBlobsTable() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS profile_blobs (
        profile_id TEXT NOT NULL,
        blob_key TEXT NOT NULL,
        blob_value TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (profile_id, blob_key)
      );
    ''');
  }
}