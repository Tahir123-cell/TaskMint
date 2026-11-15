// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AppInstallStatesTable extends AppInstallStates
    with TableInfo<$AppInstallStatesTable, AppInstallState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppInstallStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _onboardingCompletedMeta =
      const VerificationMeta('onboardingCompleted');
  @override
  late final GeneratedColumn<bool> onboardingCompleted = GeneratedColumn<bool>(
    'onboarding_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _guestProfileIdMeta = const VerificationMeta(
    'guestProfileId',
  );
  @override
  late final GeneratedColumn<String> guestProfileId = GeneratedColumn<String>(
    'guest_profile_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _guestModeActiveMeta = const VerificationMeta(
    'guestModeActive',
  );
  @override
  late final GeneratedColumn<bool> guestModeActive = GeneratedColumn<bool>(
    'guest_mode_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("guest_mode_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    onboardingCompleted,
    guestProfileId,
    guestModeActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_install_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppInstallState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('onboarding_completed')) {
      context.handle(
        _onboardingCompletedMeta,
        onboardingCompleted.isAcceptableOrUnknown(
          data['onboarding_completed']!,
          _onboardingCompletedMeta,
        ),
      );
    }
    if (data.containsKey('guest_profile_id')) {
      context.handle(
        _guestProfileIdMeta,
        guestProfileId.isAcceptableOrUnknown(
          data['guest_profile_id']!,
          _guestProfileIdMeta,
        ),
      );
    }
    if (data.containsKey('guest_mode_active')) {
      context.handle(
        _guestModeActiveMeta,
        guestModeActive.isAcceptableOrUnknown(
          data['guest_mode_active']!,
          _guestModeActiveMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppInstallState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppInstallState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      onboardingCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_completed'],
      )!,
      guestProfileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guest_profile_id'],
      ),
      guestModeActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}guest_mode_active'],
      )!,
    );
  }

  @override
  $AppInstallStatesTable createAlias(String alias) {
    return $AppInstallStatesTable(attachedDatabase, alias);
  }
}

class AppInstallState extends DataClass implements Insertable<AppInstallState> {
  final int id;
  final bool onboardingCompleted;
  final String? guestProfileId;
  final bool guestModeActive;
  const AppInstallState({
    required this.id,
    required this.onboardingCompleted,
    this.guestProfileId,
    required this.guestModeActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['onboarding_completed'] = Variable<bool>(onboardingCompleted);
    if (!nullToAbsent || guestProfileId != null) {
      map['guest_profile_id'] = Variable<String>(guestProfileId);
    }
    map['guest_mode_active'] = Variable<bool>(guestModeActive);
    return map;
  }

  AppInstallStatesCompanion toCompanion(bool nullToAbsent) {
    return AppInstallStatesCompanion(
      id: Value(id),
      onboardingCompleted: Value(onboardingCompleted),
      guestProfileId: guestProfileId == null && nullToAbsent
          ? const Value.absent()
          : Value(guestProfileId),
      guestModeActive: Value(guestModeActive),
    );
  }

  factory AppInstallState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppInstallState(
      id: serializer.fromJson<int>(json['id']),
      onboardingCompleted: serializer.fromJson<bool>(
        json['onboardingCompleted'],
      ),
      guestProfileId: serializer.fromJson<String?>(json['guestProfileId']),
      guestModeActive: serializer.fromJson<bool>(json['guestModeActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'onboardingCompleted': serializer.toJson<bool>(onboardingCompleted),
      'guestProfileId': serializer.toJson<String?>(guestProfileId),
      'guestModeActive': serializer.toJson<bool>(guestModeActive),
    };
  }

  AppInstallState copyWith({
    int? id,
    bool? onboardingCompleted,
    Value<String?> guestProfileId = const Value.absent(),
    bool? guestModeActive,
  }) => AppInstallState(
    id: id ?? this.id,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    guestProfileId: guestProfileId.present
        ? guestProfileId.value
        : this.guestProfileId,
    guestModeActive: guestModeActive ?? this.guestModeActive,
  );
  AppInstallState copyWithCompanion(AppInstallStatesCompanion data) {
    return AppInstallState(
      id: data.id.present ? data.id.value : this.id,
      onboardingCompleted: data.onboardingCompleted.present
          ? data.onboardingCompleted.value
          : this.onboardingCompleted,
      guestProfileId: data.guestProfileId.present
          ? data.guestProfileId.value
          : this.guestProfileId,
      guestModeActive: data.guestModeActive.present
          ? data.guestModeActive.value
          : this.guestModeActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppInstallState(')
          ..write('id: $id, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('guestProfileId: $guestProfileId, ')
          ..write('guestModeActive: $guestModeActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, onboardingCompleted, guestProfileId, guestModeActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppInstallState &&
          other.id == this.id &&
          other.onboardingCompleted == this.onboardingCompleted &&
          other.guestProfileId == this.guestProfileId &&
          other.guestModeActive == this.guestModeActive);
}

class AppInstallStatesCompanion extends UpdateCompanion<AppInstallState> {
  final Value<int> id;
  final Value<bool> onboardingCompleted;
  final Value<String?> guestProfileId;
  final Value<bool> guestModeActive;
  const AppInstallStatesCompanion({
    this.id = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.guestProfileId = const Value.absent(),
    this.guestModeActive = const Value.absent(),
  });
  AppInstallStatesCompanion.insert({
    this.id = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.guestProfileId = const Value.absent(),
    this.guestModeActive = const Value.absent(),
  });
  static Insertable<AppInstallState> custom({
    Expression<int>? id,
    Expression<bool>? onboardingCompleted,
    Expression<String>? guestProfileId,
    Expression<bool>? guestModeActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (onboardingCompleted != null)
        'onboarding_completed': onboardingCompleted,
      if (guestProfileId != null) 'guest_profile_id': guestProfileId,
      if (guestModeActive != null) 'guest_mode_active': guestModeActive,
    });
  }

  AppInstallStatesCompanion copyWith({
    Value<int>? id,
    Value<bool>? onboardingCompleted,
    Value<String?>? guestProfileId,
    Value<bool>? guestModeActive,
  }) {
    return AppInstallStatesCompanion(
      id: id ?? this.id,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      guestProfileId: guestProfileId ?? this.guestProfileId,
      guestModeActive: guestModeActive ?? this.guestModeActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (onboardingCompleted.present) {
      map['onboarding_completed'] = Variable<bool>(onboardingCompleted.value);
    }
    if (guestProfileId.present) {
      map['guest_profile_id'] = Variable<String>(guestProfileId.value);
    }
    if (guestModeActive.present) {
      map['guest_mode_active'] = Variable<bool>(guestModeActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppInstallStatesCompanion(')
          ..write('id: $id, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('guestProfileId: $guestProfileId, ')
          ..write('guestModeActive: $guestModeActive')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppInstallStatesTable appInstallStates = $AppInstallStatesTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [appInstallStates];
}

typedef $$AppInstallStatesTableCreateCompanionBuilder =
    AppInstallStatesCompanion Function({
      Value<int> id,
      Value<bool> onboardingCompleted,
      Value<String?> guestProfileId,
      Value<bool> guestModeActive,
    });
typedef $$AppInstallStatesTableUpdateCompanionBuilder =
    AppInstallStatesCompanion Function({
      Value<int> id,
      Value<bool> onboardingCompleted,
      Value<String?> guestProfileId,
      Value<bool> guestModeActive,
    });

class $$AppInstallStatesTableFilterComposer
    extends Composer<_$AppDatabase, $AppInstallStatesTable> {
  $$AppInstallStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guestProfileId => $composableBuilder(
    column: $table.guestProfileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get guestModeActive => $composableBuilder(
    column: $table.guestModeActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppInstallStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $AppInstallStatesTable> {
  $$AppInstallStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guestProfileId => $composableBuilder(
    column: $table.guestProfileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get guestModeActive => $composableBuilder(
    column: $table.guestModeActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppInstallStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppInstallStatesTable> {
  $$AppInstallStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get guestProfileId => $composableBuilder(
    column: $table.guestProfileId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get guestModeActive => $composableBuilder(
    column: $table.guestModeActive,
    builder: (column) => column,
  );
}

class $$AppInstallStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppInstallStatesTable,
          AppInstallState,
          $$AppInstallStatesTableFilterComposer,
          $$AppInstallStatesTableOrderingComposer,
          $$AppInstallStatesTableAnnotationComposer,
          $$AppInstallStatesTableCreateCompanionBuilder,
          $$AppInstallStatesTableUpdateCompanionBuilder,
          (
            AppInstallState,
            BaseReferences<
              _$AppDatabase,
              $AppInstallStatesTable,
              AppInstallState
            >,
          ),
          AppInstallState,
          PrefetchHooks Function()
        > {
  $$AppInstallStatesTableTableManager(
    _$AppDatabase db,
    $AppInstallStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppInstallStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppInstallStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppInstallStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<String?> guestProfileId = const Value.absent(),
                Value<bool> guestModeActive = const Value.absent(),
              }) => AppInstallStatesCompanion(
                id: id,
                onboardingCompleted: onboardingCompleted,
                guestProfileId: guestProfileId,
                guestModeActive: guestModeActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<String?> guestProfileId = const Value.absent(),
                Value<bool> guestModeActive = const Value.absent(),
              }) => AppInstallStatesCompanion.insert(
                id: id,
                onboardingCompleted: onboardingCompleted,
                guestProfileId: guestProfileId,
                guestModeActive: guestModeActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppInstallStatesTable, AppInstallState>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppInstallStatesTable,
                    AppInstallState
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppInstallStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppInstallStatesTable,
      AppInstallState,
      $$AppInstallStatesTableFilterComposer,
      $$AppInstallStatesTableOrderingComposer,
      $$AppInstallStatesTableAnnotationComposer,
      $$AppInstallStatesTableCreateCompanionBuilder,
      $$AppInstallStatesTableUpdateCompanionBuilder,
      (
        AppInstallState,
        BaseReferences<_$AppDatabase, $AppInstallStatesTable, AppInstallState>,
      ),
      AppInstallState,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppInstallStatesTableTableManager get appInstallStates =>
      $$AppInstallStatesTableTableManager(_db, _db.appInstallStates);
}
