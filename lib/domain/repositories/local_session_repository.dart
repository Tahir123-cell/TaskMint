import '../models/local_session.dart';

abstract interface class LocalSessionRepository {
  /// Emits the saved session first, then emits each change.
  Stream<LocalSession> watchSession();

  /// Records that the user finished or skipped onboarding.
  Future<void> completeOnboarding();

  /// Reopens the saved guest planner, or creates one on the first visit.
  Future<void> enterGuestMode();

  /// Ends guest mode and keeps the guest profile and its planner data.
  Future<void> leaveGuestMode();
}
