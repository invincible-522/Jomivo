import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/debt.dart';
import '../../domain/entities.dart';
import 'database.steps.dart';
import 'seed.dart';

part 'database.g.dart';

/// Columns every synchronised table carries. Rows are soft-deleted so a delete
/// can reach other devices; [dirty] marks changes not yet uploaded.
mixin SyncColumns on Table {
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
}

@DataClassName('AccountRow')
class Accounts extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get nameBn => text()();
  TextColumn get nameEn => text()();
  TextColumn get type => textEnum<AccountType>()();
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get nameBn => text()();
  TextColumn get nameEn => text()();
  TextColumn get type => textEnum<TxType>()();
  TextColumn get iconKey => text()();
  IntColumn get colorValue => integer()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TransactionRow')
@TableIndex(name: 'tx_occurred_at', columns: {#occurredAt})
class Transactions extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get type => textEnum<TxType>()();

  /// Minor units (paisa), always positive; [type] gives the direction.
  IntColumn get amount => integer()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  @ReferenceName('outgoing')
  TextColumn get accountId => text().references(Accounts, #id)();
  @ReferenceName('incoming')
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  TextColumn get method => textEnum<PaymentMethod>()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isSample => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (amount > 0)',
    "CHECK ((type = 'transfer' AND category_id IS NULL AND to_account_id IS NOT NULL "
        "AND to_account_id <> account_id) OR "
        "(type <> 'transfer' AND category_id IS NOT NULL AND to_account_id IS NULL))",
  ];
}

@DataClassName('BudgetRow')
class Budgets extends Table with SyncColumns {
  /// "yyyymm:categoryId" or "yyyymm:all" — one row per month and category.
  TextColumn get id => text()();
  IntColumn get month => integer()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  IntColumn get amount => integer()();
  BoolColumn get isSample => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DebtRow')
class Debts extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get kind => textEnum<DebtKind>()();
  TextColumn get person => text()();
  IntColumn get amount => integer()();
  DateTimeColumn get startedOn => dateTime()();
  DateTimeColumn get dueOn => dateTime().nullable()();

  /// Null when the debt should not change any balance.
  TextColumn get accountId => text().nullable().references(Accounts, #id)();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isSample => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (amount > 0)'];
}

@DataClassName('DebtRepaymentRow')
@TableIndex(name: 'repayment_debt', columns: {#debtId})
class DebtRepayments extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get debtId => text().references(Debts, #id)();
  IntColumn get amount => integer()();
  DateTimeColumn get paidOn => dateTime()();
  TextColumn get accountId => text().nullable().references(Accounts, #id)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (amount > 0)'];
}

@DataClassName('GoalRow')
class Goals extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get iconKey => text()();
  IntColumn get target => integer()();
  DateTimeColumn get targetDate => dateTime().nullable()();
  BoolColumn get isSample => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (target > 0)'];
}

/// Savings history: positive in, negative out.
@DataClassName('GoalEntryRow')
@TableIndex(name: 'goal_entry_goal', columns: {#goalId})
class GoalEntries extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get goalId => text().references(Goals, #id)();
  IntColumn get amount => integer()();
  DateTimeColumn get at => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (amount <> 0)'];
}

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    Budgets,
    Debts,
    DebtRepayments,
    Goals,
    GoalEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.open()
    : super(
        driftDatabase(
          name: 'aay_byay',
          web: DriftWebOptions(
            sqlite3Wasm: Uri.parse('sqlite3.wasm'),
            driftWorker: Uri.parse('drift_worker.js'),
          ),
        ),
      );

  /// Bump this with every table change and add the step to [migration].
  /// drift_schemas/ holds a snapshot of each released version; see README.
  /// Runs [load] now and again whenever one of [tables] changes.
  ///
  /// Drift shares one stream between queries with the same SQL text, whatever
  /// tables they read, so the table names must be part of the text.
  Stream<T> watchTables<T>(
    Set<TableInfo<Table, Object?>> tables,
    Future<T> Function() load,
  ) {
    final names = [for (final t in tables) t.actualTableName].join(' ');
    return customSelect(
      'SELECT 1 /* $names */',
      readsFrom: tables,
    ).watch().asyncMap((_) => load());
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedDefaults(this);
    },
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.debts);
        await m.createTable(schema.debtRepayments);
        await m.createTable(schema.goals);
        await m.createTable(schema.goalEntries);
        await m.createIndex(schema.repaymentDebt);
        await m.createIndex(schema.goalEntryGoal);
      },
    ),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
