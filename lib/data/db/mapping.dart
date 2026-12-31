import '../../domain/entities.dart';
import 'database.dart';

Account accountFromRow(AccountRow r) => Account(
  id: r.id,
  nameBn: r.nameBn,
  nameEn: r.nameEn,
  type: r.type,
  openingBalance: r.openingBalance,
);
