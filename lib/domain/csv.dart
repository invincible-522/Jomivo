import 'entities.dart';
import 'money.dart';

/// Transactions as RFC 4180 CSV. Starts with a BOM so Excel reads the Bengali
/// text as UTF-8.
String transactionsToCsv(
  Iterable<TransactionEntry> entries, {
  required List<String> header,
  required String Function(TxType) typeName,
  required String Function(PaymentMethod) methodName,
  required String Function(Category) categoryName,
  required String Function(Account) accountName,
}) {
  final rows = [
    header,
    for (final e in entries)
      [
        _stamp(e.occurredAt),
        typeName(e.type),
        e.category == null ? '' : categoryName(e.category!),
        Money.toPlain(e.amount, alwaysFraction: true),
        accountName(e.account),
        e.toAccount == null ? '' : accountName(e.toAccount!),
        methodName(e.method),
        e.description,
        e.notes,
      ],
  ];
  return '\uFEFF${rows.map((r) => r.map(_cell).join(',')).join('\r\n')}\r\n';
}

String _stamp(DateTime t) {
  String p(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${p(t.month)}-${p(t.day)} ${p(t.hour)}:${p(t.minute)}';
}

String _cell(String v) {
  // A leading formula character would be executed by spreadsheet apps.
  final s = RegExp(r'^[=+\-@\t\r]').hasMatch(v) ? "'$v" : v;
  return RegExp('[",\r\n]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
}
