import 'package:drift/drift.dart';

class AppInstallStates extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();

  TextColumn get guestProfileId => text().nullable()();

  BoolColumn get guestModeActive =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
        'CHECK (id = 1)',
        'CHECK (guest_mode_active = 0 OR guest_profile_id IS NOT NULL)',
      ];
}