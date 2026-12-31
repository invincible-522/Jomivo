import 'package:aay_byay/data/db/database.dart';
import 'package:aay_byay/data/repositories/debt_repository.dart';
import 'package:aay_byay/data/repositories/ledger_repository.dart';
import 'package:aay_byay/domain/debt.dart';
import 'package:aay_byay/domain/entities.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../generated_migrations/schema.dart';

void main() {
  final verifier = SchemaVerifier(GeneratedHelper());

  test('upgrading version 1 gives exactly the version 2 schema', () async {
    final db = AppDatabase(await verifier.startAt(1));
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });

  test('a version 1 database keeps its data and can record debts', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase
      ..execute(
        'INSERT INTO accounts (id, name_bn, name_en, type, opening_balance, sort_order, updated_at) '
        "VALUES ('cash', 'নগদ', 'Cash', 'cash', 500000, 0, 0)",
      )
      ..execute(
        'INSERT INTO categories (id, name_bn, name_en, type, icon_key, color_value, sort_order, updated_at) '
        "VALUES ('food', 'খাবার', 'Food', 'expense', 'food', 0, 0, 0)",
      )
      ..execute(
        'INSERT INTO transactions (id, type, amount, category_id, account_id, method, occurred_at, updated_at) '
        "VALUES ('t1', 'expense', 120000, 'food', 'cash', 'cash', 1767000000, 0)",
      );
    final db = AppDatabase(schema.newConnection());
    final ledger = LedgerRepository(db);
    expect((await ledger.watchBalances().first).total, 380000);
    expect(
      await ledger.getTransactions(const TransactionFilter()),
      hasLength(1),
    );
    await DebtRepository(db).saveDebt(
      DebtDraft(
        id: 'd',
        kind: DebtKind.lent,
        person: 'ক',
        amount: 80000,
        startedOn: DateTime(2026),
        accountId: 'cash',
      ),
    );
    expect((await ledger.watchBalances().first).total, 300000);
    await db.close();
  });
}
