import 'entities.dart';
import 'money.dart';

enum ValidationIssue {
  amountRequired,
  amountTooLarge,
  categoryRequired,
  destinationRequired,
  sameAccount,
  futureDate,
  textTooLong,
  nameRequired,
  dueBeforeStart,
  repaidBeforeStart,
  repaymentTooLarge,
  amountBelowRepaid,
  withdrawTooLarge,
}

class ValidationException implements Exception {
  const ValidationException(this.issue);
  final ValidationIssue issue;
  @override
  String toString() => 'ValidationException(${issue.name})';
}

const maxNameLength = 60;
const maxDescriptionLength = 100;
const maxNotesLength = 500;

ValidationIssue? amountIssue(int amount) => amount <= 0
    ? ValidationIssue.amountRequired
    : amount > Money.maxMinor
    ? ValidationIssue.amountTooLarge
    : null;

/// Returns the first problem with [d], or null when it can be saved.
ValidationIssue? validateDraft(TransactionDraft d, {required DateTime now}) {
  if (amountIssue(d.amount) case final i?) return i;
  if (d.type == TxType.transfer) {
    if (d.toAccountId == null) return ValidationIssue.destinationRequired;
    if (d.toAccountId == d.accountId) return ValidationIssue.sameAccount;
  } else if (d.categoryId == null) {
    return ValidationIssue.categoryRequired;
  }
  // One minute of slack: pickers have minute precision.
  if (d.occurredAt.isAfter(now.add(const Duration(minutes: 1)))) {
    return ValidationIssue.futureDate;
  }
  if (d.description.length > maxDescriptionLength ||
      d.notes.length > maxNotesLength) {
    return ValidationIssue.textTooLong;
  }
  return null;
}
