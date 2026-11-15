import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database/app_database.dart';
import '../../data/repositories/drift_local_session_repository.dart';
import '../../domain/models/local_session.dart';
import '../../domain/repositories/local_session_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final localSessionRepositoryProvider = Provider<LocalSessionRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return DriftLocalSessionRepository(database);
});

final localSessionProvider = StreamProvider<LocalSession>((ref) {
  final repository = ref.watch(localSessionRepositoryProvider);
  return repository.watchSession();
});
