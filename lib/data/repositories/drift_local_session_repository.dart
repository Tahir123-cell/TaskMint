import 'package:drift/drift.dart';

import '../../domain/models/local_session.dart';
import '../../domain/repositories/local_session_repository.dart';
import '../local/database/app_database.dart';

class DriftLocalSessionRepository implements LocalSessionRepository {
  DriftLocalSessionRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<LocalSession> watchSession() {
    final query = _db.select(_db.appInstallStates)
      ..where((table) => table.id.equals(1));

    return query.watchSingle().map((row) {
      if (row.guestModeActive) {
        return LocalSession.guest(
          onboardingCompleted: row.onboardingCompleted,
          guestProfileId: row.guestProfileId!,
        );
      }

      return LocalSession.inactive(
        onboardingCompleted: row.onboardingCompleted,
        guestProfileId: row.guestProfileId,
      );
    });
  }

  @override
  Future<void> completeOnboarding() {
    return _writeState(
      const AppInstallStatesCompanion(onboardingCompleted: Value(true)),
    );
  }

  @override
  Future<void> enterGuestMode() {
    return _writeState(
      AppInstallStatesCompanion.custom(
        guestModeActive: const Constant(true),
        guestProfileId: coalesce<String>([
          _db.appInstallStates.guestProfileId,
          const CustomExpression<String>('lower(hex(randomblob(16)))'),
        ]),
      ),
    );
  }

  @override
  Future<void> leaveGuestMode() {
    return _writeState(
      const AppInstallStatesCompanion(guestModeActive: Value(false)),
    );
  }

  Future<void> _writeState(Insertable<AppInstallState> changes) async {
    final query = _db.update(_db.appInstallStates)
      ..where((table) => table.id.equals(1));

    if (await query.write(changes) != 1) {
      throw StateError('Local session settings are missing.');
    }
  }
}
