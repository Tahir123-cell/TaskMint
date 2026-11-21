class LocalSession {
  const LocalSession.inactive({
    required this.onboardingCompleted,
    this.guestProfileId,
  }) : guestModeActive = false;

  const LocalSession.guest({
    required this.onboardingCompleted,
    required String guestProfileId,
  })  : guestProfileId = guestProfileId,
        guestModeActive = true;

  final bool onboardingCompleted;
  final String? guestProfileId;
  final bool guestModeActive;

  String? get activeGuestProfileId => guestModeActive ? guestProfileId : null;
}