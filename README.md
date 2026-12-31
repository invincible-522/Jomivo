# Jomivo

Offline-first personal finance manager for Android and iOS. Bengali first, English second. Flutter, Riverpod, Drift (SQLite), fl_chart, go_router.

## Run

```bash
flutter pub get
dart run build_runner build      # after changing lib/data/db/database.dart
flutter test
flutter run
```

Android release build: `flutter build apk --release`. It is signed with the key named in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Neither that file nor the key is in the source; keep both backed up, because updates need the same key. Without them the build is unsigned. iOS builds need a Mac with Xcode.

## Structure

```
lib/
  app/       startup, routes, providers, settings, Google sign-in
  core/      theme, strings (bn/en), number and date formatting, shared widgets, charts
  domain/    pure Dart: money, balances, periods, reports, budgets, validation, CSV
  data/      Drift tables, seed and sample data, repository (the only database access)
  features/  one folder per screen group
test/        domain rules, repository on an in-memory database, full-app widget tests
tool/        icon artwork and make_icons.py
```

## Google sign-in

Optional for the user. It identifies the user on the phone; nothing is uploaded.

The Google Cloud project has an **Android** client (package `com.jomivo.app` plus the SHA-1 of the release key) and a **Web application** client, whose id is in `lib/app/app_config.dart`. Builds signed with another key, such as `flutter run` with a debug key or an app re-signed by Google Play, need an extra Android client with that key's SHA-1. To use another project, pass `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. iOS also needs an iOS client id and its URL scheme in `Info.plist`.

## Rules the code keeps

- Amounts are integer paisa. No doubles in a calculation; no calculations in a widget.
- Balance = opening + income − expense. Transfers between own accounts are neither.
- A debt or repayment linked to an account changes that account's balance, but is never income or expense. Without an account it changes neither.
- Savings goals only earmark money. They never change a balance, income or expense.
- Repayments cannot exceed what is owed, nor withdrawals what is saved; both are checked inside the database transaction.
- Watch several tables with `AppDatabase.watchTables`. Drift shares streams by SQL text, so a bare `SELECT 1` would be mixed up with another.
- A transaction's id is created with its form, so saving twice cannot store it twice.
- Deletes are soft (`deletedAt`), and every change sets `dirty`. Cloud sync will use both.
- Sample rows are flagged (`isSample`) and must never be uploaded.
- A budget applies from its month onward until changed. Warning at 80%, exceeded above 100%.
- Income and expense always differ by sign, icon or line style as well as colour.
- A success message appears only after the database write has finished.

## Changing the database

1. Edit the tables, raise `schemaVersion`, and add an `onUpgrade` step in `database.dart`.
2. Run `dart run build_runner build`.
3. Save the new schema: `dart run drift_dev schema dump lib/data/db/database.dart drift_schemas/`.
4. Generate the step and test helpers: `dart run drift_dev schema steps drift_schemas/ lib/data/db/database.steps.dart` and `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`. `test/data/migration_test.dart` must pass before a release.

`web/` exists for quick previews. `sqlite3.wasm` and `drift_worker.js` there must match the `sqlite3` and `drift` versions in `pubspec.lock`.

## Status

| Phase | State |
|---|---|
| 1 Design system, structure | Done |
| 2 Splash, first-run setup | Done. Google sign-in on Android; iOS needs its own client id |
| 3 Dashboard | Done |
| 4 Transactions: add, edit, delete, search, filter, details | Done |
| 5 Reports, CSV export | Done. PDF and Excel to come |
| 6 Budgets | Monthly and category limits, in-app alerts. Phone notifications to come |
| 7 Savings goals | Done. In-app only; phone notifications to come |
| 8 Lending and borrowing | Done. Due and overdue debts show under the bell; phone notifications to come |
| 9 Recurring transactions, reminders | Not started |
| 10 Profile and settings | Name, language, digits, opening balances. PIN, biometrics, light theme, category editing to come |
| 11 Local database, migrations | Done |
| 12 Cloud sync | Columns ready. Not started |
| 13–14 Device testing, store release | Not started |
