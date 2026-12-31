enum TxType { income, expense, transfer }

enum PaymentMethod { cash, mobile, card, bank }

enum AccountType {
  cash(PaymentMethod.cash),
  bank(PaymentMethod.bank),
  mobile(PaymentMethod.mobile);

  const AccountType(this.defaultMethod);
  final PaymentMethod defaultMethod;
}

class Account {
  const Account({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.type,
    required this.openingBalance,
  });

  final String id;
  final String nameBn;
  final String nameEn;
  final AccountType type;
  final int openingBalance;
}

class Category {
  const Category({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.type,
    required this.iconKey,
    required this.colorValue,
  });

  final String id;
  final String nameBn;
  final String nameEn;
  final TxType type;
  final String iconKey;
  final int colorValue;
}

/// What the user is trying to save. Validated before it reaches the database.
class TransactionDraft {
  const TransactionDraft({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.method,
    required this.occurredAt,
    this.categoryId,
    this.toAccountId,
    this.description = '',
    this.notes = '',
  });

  final String id;
  final TxType type;
  final int amount;
  final String? categoryId;
  final String accountId;

  /// Destination account; transfers only.
  final String? toAccountId;
  final PaymentMethod method;
  final DateTime occurredAt;
  final String description;
  final String notes;
}

/// A saved transaction with its category and accounts resolved.
class TransactionEntry {
  const TransactionEntry({
    required this.id,
    required this.type,
    required this.amount,
    required this.account,
    required this.method,
    required this.occurredAt,
    this.category,
    this.toAccount,
    this.description = '',
    this.notes = '',
  });

  final String id;
  final TxType type;
  final int amount;
  final Category? category;
  final Account account;
  final Account? toAccount;
  final PaymentMethod method;
  final DateTime occurredAt;
  final String description;
  final String notes;
}

/// Half-open interval: [start] inclusive, [end] exclusive.
class DateRange {
  const DateRange(this.start, this.end);
  final DateTime start;
  final DateTime end;

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.start == start && other.end == end;
  @override
  int get hashCode => Object.hash(start, end);
}

class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.categoryId,
    this.method,
    this.range,
    this.search = '',
    this.limit,
  });

  final TxType? type;
  final String? categoryId;
  final PaymentMethod? method;
  final DateRange? range;
  final String search;
  final int? limit;

  int get activeCount =>
      [categoryId, method, range].where((e) => e != null).length;

  bool get isEmpty => type == null && activeCount == 0 && search.trim().isEmpty;

  @override
  bool operator ==(Object other) =>
      other is TransactionFilter &&
      other.type == type &&
      other.categoryId == categoryId &&
      other.method == method &&
      other.range == range &&
      other.search == search &&
      other.limit == limit;
  @override
  int get hashCode =>
      Object.hash(type, categoryId, method, range, search, limit);
}
