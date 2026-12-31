import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/debt.dart';
import '../../domain/entities.dart';
import '../../domain/period.dart';
import 'database.dart';

const _income = [
  ('salary', 'বেতন', 'Salary', 'salary', 0xFF4DB88C),
  ('business', 'ব্যবসা', 'Business', 'business', 0xFF5FA8D3),
  ('freelance', 'ফ্রিল্যান্সিং', 'Freelancing', 'freelance', 0xFF9A8FE0),
  (
    'investment',
    'বিনিয়োগের আয়',
    'Investment Returns',
    'investment',
    0xFFD6AD62,
  ),
  ('gift', 'উপহার', 'Gift', 'gift', 0xFFE08DB0),
  ('other_income', 'অন্যান্য আয়', 'Other Income', 'other', 0xFF9BA8A1),
];

const _expense = [
  ('food', 'খাবার', 'Food', 'food', 0xFFE8955A),
  ('shopping', 'কেনাকাটা', 'Shopping', 'shopping', 0xFFE08DB0),
  ('rent', 'বাড়ি ভাড়া', 'House Rent', 'home', 0xFF5FA8D3),
  ('transport', 'যাতায়াত', 'Transportation', 'transport', 0xFFD6AD62),
  ('electricity', 'বিদ্যুৎ', 'Electricity', 'electricity', 0xFFE3CC5B),
  ('internet', 'ইন্টারনেট', 'Internet', 'internet', 0xFF62BFC1),
  ('medical', 'চিকিৎসা', 'Medical', 'medical', 0xFFF06464),
  ('education', 'শিক্ষা', 'Education', 'education', 0xFF9A8FE0),
  ('entertainment', 'বিনোদন', 'Entertainment', 'entertainment', 0xFFC48AD6),
  ('other_expense', 'অন্যান্য ব্যয়', 'Other Expenses', 'other', 0xFF9BA8A1),
];

const _accounts = [
  ('cash', 'নগদ', 'Cash', AccountType.cash),
  ('bank', 'ব্যাংক', 'Bank', AccountType.bank),
  ('mobile', 'মোবাইল ব্যাংকিং', 'Mobile Banking', AccountType.mobile),
];

/// Default accounts and categories. Their ids are fixed so that two devices of
/// the same user agree on them when they first synchronise.
Future<void> seedDefaults(AppDatabase db) async {
  final now = DateTime.now();
  await db.batch((b) {
    b.insertAll(db.accounts, [
      for (final (i, (id, bn, en, type)) in _accounts.indexed)
        AccountsCompanion.insert(
          id: id,
          nameBn: bn,
          nameEn: en,
          type: type,
          sortOrder: i,
          updatedAt: now,
        ),
    ]);
    for (final (type, list) in [
      (TxType.income, _income),
      (TxType.expense, _expense),
    ]) {
      b.insertAll(db.categories, [
        for (final (i, (id, bn, en, icon, color)) in list.indexed)
          CategoriesCompanion.insert(
            id: id,
            nameBn: bn,
            nameEn: en,
            type: type,
            iconKey: icon,
            colorValue: color,
            sortOrder: i,
            updatedAt: now,
          ),
      ]);
    }
  });
}

/// Six months of believable activity ending at [now]. Every row is flagged so
/// it can be removed without touching anything the user entered.
Future<void> insertSampleData(AppDatabase db, DateTime now) async {
  final rnd = Random(7);
  final rows = <TransactionsCompanion>[];

  void add(
    DateTime at,
    TxType type,
    int taka,
    String account,
    PaymentMethod method,
    String description, {
    String? category,
    String? to,
  }) {
    if (at.isAfter(now)) return;
    rows.add(
      TransactionsCompanion.insert(
        id: 'sample-${rows.length}',
        type: type,
        amount: taka * 100,
        categoryId: Value(category),
        accountId: account,
        toAccountId: Value(to),
        method: method,
        occurredAt: at,
        description: Value(description),
        isSample: const Value(true),
        updatedAt: now,
      ),
    );
  }

  int about(int base) =>
      ((base * (0.8 + rnd.nextDouble() * 0.4)) / 10).round() * 10;

  for (var back = 5; back >= 0; back--) {
    DateTime on(int day, int hour, [int minute = 0]) =>
        DateTime(now.year, now.month - back, day, hour, minute);
    void spend(
      int day,
      int h,
      int m,
      String cat,
      int taka,
      String note, [
      String acc = 'cash',
      PaymentMethod how = PaymentMethod.cash,
    ]) {
      add(on(day, h, m), TxType.expense, taka, acc, how, note, category: cat);
    }

    add(
      on(1, 10, 5),
      TxType.income,
      65000,
      'bank',
      PaymentMethod.bank,
      'মাসিক বেতন',
      category: 'salary',
    );
    if (back != 3) {
      add(
        on(12, 16, 20),
        TxType.income,
        about(16000),
        'mobile',
        PaymentMethod.mobile,
        'ওয়েবসাইট প্রজেক্ট',
        category: 'freelance',
      );
    }
    add(
      on(2, 11),
      TxType.transfer,
      15000,
      'bank',
      PaymentMethod.bank,
      'এটিএম থেকে উত্তোলন',
      to: 'cash',
    );

    spend(2, 9, 30, 'rent', 18000, 'বাসা ভাড়া', 'bank', PaymentMethod.bank);
    spend(
      5,
      20,
      10,
      'internet',
      1000,
      'ব্রডব্যান্ড বিল',
      'mobile',
      PaymentMethod.mobile,
    );
    spend(
      8,
      13,
      45,
      'electricity',
      about(1850),
      'বিদ্যুৎ বিল',
      'mobile',
      PaymentMethod.mobile,
    );
    spend(
      10,
      18,
      30,
      'shopping',
      about(4200),
      'পোশাক',
      'bank',
      PaymentMethod.card,
    );
    spend(15, 11, 15, 'medical', about(1400), 'ওষুধ');
    spend(
      18,
      10,
      40,
      'education',
      about(2500),
      'অনলাইন কোর্স',
      'bank',
      PaymentMethod.card,
    );
    spend(
      21,
      19,
      0,
      'entertainment',
      about(1200),
      'সিনেমা',
      'mobile',
      PaymentMethod.mobile,
    );
    if (back.isOdd) {
      spend(
        24,
        17,
        25,
        'shopping',
        about(6500),
        'ঘরের জিনিস',
        'bank',
        PaymentMethod.card,
      );
    }
    for (var day = 1; day <= 28; day += 3) {
      spend(day, 9, 10, 'food', about(950), 'বাজার');
      spend(day + 1, 8, 35, 'transport', about(220), 'রিকশা ও বাস');
      if (day % 2 == 0) {
        spend(
          day,
          20,
          45,
          'food',
          about(780),
          'রেস্তোরাঁ',
          'mobile',
          PaymentMethod.mobile,
        );
      }
    }
  }

  // Limits start with the first sample month and carry forward.
  final month = monthKey(DateTime(now.year, now.month - 5));
  await db.batch((b) {
    b.insertAll(db.transactions, rows);
    for (final (cat, taka) in [
      (null, 50000),
      ('food', 12000),
      ('shopping', 5000),
      ('transport', 3000),
    ]) {
      b.insert(
        db.budgets,
        BudgetsCompanion.insert(
          id: budgetId(month, cat),
          month: month,
          categoryId: Value(cat),
          amount: taka * 100,
          isSample: const Value(true),
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
    _sampleDebts(db, b, now);
    _sampleGoals(db, b, now);
  });
}

void _sampleDebts(AppDatabase db, Batch b, DateTime now) {
  DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
  for (final (i, (kind, person, taka, start, due, repaid)) in const [
    (DebtKind.lent, 'রফিকুল ইসলাম', 8000, -40, 2, 3000),
    (DebtKind.lent, 'সাইফুল ভাই', 5000, -20, 25, 0),
    (DebtKind.lent, 'জাহিদ হাসান', 2000, -90, -45, 2000),
    (DebtKind.borrowed, 'আব্দুল করিম', 15000, -60, 30, 5000),
  ].indexed) {
    final id = 'sample-debt-$i';
    b.insert(
      db.debts,
      DebtsCompanion.insert(
        id: id,
        kind: kind,
        person: person,
        amount: taka * 100,
        startedOn: day(start),
        dueOn: Value(day(due)),
        accountId: const Value('bank'),
        isSample: const Value(true),
        updatedAt: now,
      ),
    );
    if (repaid > 0) {
      b.insert(
        db.debtRepayments,
        DebtRepaymentsCompanion.insert(
          id: '$id-1',
          debtId: id,
          amount: repaid * 100,
          paidOn: day(start ~/ 2),
          accountId: const Value('bank'),
          updatedAt: now,
        ),
      );
    }
  }
}

void _sampleGoals(AppDatabase db, Batch b, DateTime now) {
  for (final (i, (icon, name, target, monthly, months)) in const [
    ('laptop', 'নতুন ল্যাপটপ', 80000, 9000, 5),
    ('emergency', 'জরুরি তহবিল', 100000, 5000, 14),
    ('travel', 'কক্সবাজার ভ্রমণ', 20000, 5000, 1),
  ].indexed) {
    final id = 'sample-goal-$i';
    b.insert(
      db.goals,
      GoalsCompanion.insert(
        id: id,
        name: name,
        iconKey: icon,
        target: target * 100,
        targetDate: Value(DateTime(now.year, now.month + months, 28)),
        isSample: const Value(true),
        updatedAt: now,
      ),
    );
    for (var back = 4; back >= 1; back--) {
      b.insert(
        db.goalEntries,
        GoalEntriesCompanion.insert(
          id: '$id-$back',
          goalId: id,
          amount: monthly * 100,
          at: DateTime(now.year, now.month - back, 3, 11),
          updatedAt: now,
        ),
      );
    }
  }
}

String budgetId(int month, String? categoryId) =>
    '$month:${categoryId ?? 'all'}';
