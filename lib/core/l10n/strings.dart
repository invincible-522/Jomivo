import 'package:flutter/widgets.dart';

import '../../domain/budget.dart';
import '../../domain/debt.dart';
import '../../domain/entities.dart';
import '../../domain/period.dart';
import '../../domain/validation.dart';
import '../format/formatter.dart';

/// Every user-visible string, both languages side by side. A missing
/// translation is a compile error.
class Strings {
  const Strings(this.bn);
  final bool bn;
  String _(String b, String e) => bn ? b : e;

  String get tagline =>
      _('হিসেব রাখুন, থাকুন পরিকল্পনায়।', 'Keep account. Stay on plan.');
  String get appName => _('আয় ব্যয়', 'AAY BYAY');

  // Navigation
  String get home => _('হোম', 'Home');
  String get reports => _('রিপোর্ট', 'Reports');
  String get budget => _('বাজেট', 'Budget');
  String get profile => _('প্রোফাইল', 'Profile');
  String get addTransaction => _('নতুন লেনদেন', 'New transaction');

  // Common
  String get save => _('সংরক্ষণ করুন', 'Save');
  String get cancel => _('বাতিল', 'Cancel');
  String get delete => _('মুছুন', 'Delete');
  String get edit => _('সম্পাদনা', 'Edit');
  String get undo => _('ফিরিয়ে আনুন', 'Undo');
  String get retry => _('আবার চেষ্টা করুন', 'Try again');
  String get seeAll => _('সব দেখুন', 'See all');
  String get all => _('সব', 'All');
  String get today => _('আজ', 'Today');
  String get yesterday => _('গতকাল', 'Yesterday');
  String get clear => _('মুছে দিন', 'Clear');
  String get remove => _('সরান', 'Remove');
  String get loadFailed => _('তথ্য লোড করা যায়নি', 'Could not load your data');
  String get saveFailed => _(
    'সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।',
    'Could not save. Please try again.',
  );
  String get deleteFailed => _(
    'মোছা যায়নি। আবার চেষ্টা করুন।',
    'Could not delete. Please try again.',
  );

  // Setup
  String get setupTitle => _('শুরু করা যাক', 'Let’s get started');
  String get setupHint => _(
    'সব তথ্য আপনার ফোনেই থাকবে। পরে প্রোফাইল থেকে বদলানো যাবে।',
    'Everything stays on your phone. You can change it later in Profile.',
  );
  String get language => _('ভাষা', 'Language');
  String get yourName => _('আপনার নাম', 'Your name');
  String get nameRequired => _('নাম লিখুন', 'Enter your name');
  String get cashNow =>
      _('হাতে এখন কত টাকা আছে?', 'How much cash do you have now?');
  String get monthlyBudgetOptional =>
      _('মাসিক বাজেট (ঐচ্ছিক)', 'Monthly budget (optional)');
  String get begin => _('শুরু করুন', 'Start');
  String get trySample =>
      _('নমুনা তথ্য দিয়ে দেখুন', 'Explore with sample data');
  String get invalidAmount =>
      _('সঠিক টাকার পরিমাণ লিখুন', 'Enter a valid amount');

  // Dashboard
  String greeting(int hour) => switch (hour) {
    >= 4 && < 12 => _('শুভ সকাল', 'Good morning'),
    >= 12 && < 15 => _('শুভ দুপুর', 'Good afternoon'),
    >= 15 && < 18 => _('শুভ বিকাল', 'Good afternoon'),
    >= 18 && < 20 => _('শুভ সন্ধ্যা', 'Good evening'),
    _ => _('শুভ রাত্রি', 'Good evening'),
  };
  String get totalBalance => _('মোট ব্যালেন্স', 'Total balance');
  String get showBalance => _('ব্যালেন্স দেখান', 'Show balance');
  String get hideBalance => _('ব্যালেন্স লুকান', 'Hide balance');
  String get thisMonth => _('এই মাসে', 'this month');
  String get totalIncome => _('মোট আয়', 'Total income');
  String get totalExpense => _('মোট ব্যয়', 'Total expense');
  String get cashflow => _('মাসিক আয় ও ব্যয়', 'Monthly income and expense');
  String get lastSixMonths => _('গত ৬ মাস', 'Last 6 months');
  String get recent => _('সাম্প্রতিক লেনদেন', 'Recent transactions');
  String get notifications => _('বিজ্ঞপ্তি', 'Notifications');
  String get noAlerts =>
      _('নতুন কোনো বিজ্ঞপ্তি নেই', 'Nothing needs your attention');
  String get noAlertsHint => _(
    'বাজেট শেষের দিকে এলে বা ধার ফেরতের সময় হলে এখানে জানানো হবে।',
    'Budget warnings and debts coming due appear here.',
  );

  // Transactions
  String get history => _('সব লেনদেন', 'Transactions');
  String get details => _('লেনদেনের বিবরণ', 'Transaction details');
  String get editTransaction => _('লেনদেন সম্পাদনা', 'Edit transaction');
  String type(TxType t) => switch (t) {
    TxType.income => _('আয়', 'Income'),
    TxType.expense => _('ব্যয়', 'Expense'),
    TxType.transfer => _('স্থানান্তর', 'Transfer'),
  };
  String get typeLabel => _('ধরন', 'Type');
  String get amount => _('টাকার পরিমাণ', 'Amount');
  String get category => _('ক্যাটাগরি', 'Category');
  String get date => _('তারিখ', 'Date');
  String get time => _('সময়', 'Time');
  String get dateTime => _('তারিখ ও সময়', 'Date and time');
  String get account => _('অ্যাকাউন্ট', 'Account');
  String get fromAccount => _('যেখান থেকে', 'From');
  String get toAccount => _('যেখানে', 'To');
  String get paymentMethod => _('পেমেন্ট মাধ্যম', 'Payment method');
  String method(PaymentMethod m) => switch (m) {
    PaymentMethod.cash => _('নগদ', 'Cash'),
    PaymentMethod.mobile => _('মোবাইল ব্যাংকিং', 'Mobile banking'),
    PaymentMethod.card => _('কার্ড', 'Card'),
    PaymentMethod.bank => _('ব্যাংক ট্রান্সফার', 'Bank transfer'),
  };
  String get description => _('বিবরণ', 'Description');
  String get descriptionHint =>
      _('যেমন: সাপ্তাহিক বাজার', 'e.g. Weekly groceries');
  String get notes => _('নোট (ঐচ্ছিক)', 'Notes (optional)');
  String get notesLabel => _('নোট', 'Notes');
  String saveType(TxType t) =>
      _('${type(t)} সংরক্ষণ করুন', 'Save ${type(t).toLowerCase()}');
  String get saved => _('লেনদেন সংরক্ষিত হয়েছে', 'Transaction saved');
  String get deleted => _('লেনদেন মুছে ফেলা হয়েছে', 'Transaction deleted');
  String get deleteTitle => _('লেনদেনটি মুছবেন?', 'Delete this transaction?');
  String get deleteBody => _(
    'এতে আপনার ব্যালেন্স ও রিপোর্ট বদলে যাবে।',
    'Your balance and reports will change.',
  );
  String get duplicateTitle => _('একই লেনদেন আবার?', 'Entered twice?');
  String get duplicateBody => _(
    'একই সময়ে একই পরিমাণের একটি লেনদেন আগেই আছে।',
    'There is already a matching transaction for this amount and time.',
  );
  String get saveAnyway => _('তবুও সংরক্ষণ', 'Save anyway');
  String get searchHint =>
      _('বিবরণ, ক্যাটাগরি বা পরিমাণ', 'Description, category or amount');
  String get filters => _('ফিল্টার', 'Filters');
  String get dateRange => _('সময়কাল', 'Date range');
  String get chooseDates => _('তারিখ বাছুন', 'Choose dates');
  String get apply => _('প্রয়োগ করুন', 'Apply');
  String get clearFilters => _('ফিল্টার মুছুন', 'Clear filters');
  String get noTransactions => _('এখনো কোনো লেনদেন নেই', 'No transactions yet');
  String get noTransactionsHint => _(
    'সবুজ + বাটনে চাপ দিয়ে প্রথম লেনদেন যোগ করুন।',
    'Tap the green + button to add your first one.',
  );
  String get noMatches => _('কিছু পাওয়া যায়নি', 'No matches');
  String get noMatchesHint => _(
    'অন্য শব্দ বা ফিল্টার দিয়ে দেখুন।',
    'Try a different search or filter.',
  );
  String get notFound =>
      _('লেনদেনটি আর নেই', 'This transaction no longer exists');

  String issue(ValidationIssue i) => switch (i) {
    ValidationIssue.amountRequired => _(
      'টাকার পরিমাণ লিখুন',
      'Enter an amount',
    ),
    ValidationIssue.amountTooLarge => _(
      'পরিমাণটি অনেক বেশি',
      'This amount is too large',
    ),
    ValidationIssue.categoryRequired => _(
      'একটি ক্যাটাগরি বাছুন',
      'Choose a category',
    ),
    ValidationIssue.destinationRequired => _(
      'কোন অ্যাকাউন্টে যাবে বাছুন',
      'Choose the destination account',
    ),
    ValidationIssue.sameAccount => _(
      'দুটি আলাদা অ্যাকাউন্ট বাছুন',
      'Choose two different accounts',
    ),
    ValidationIssue.futureDate => _(
      'ভবিষ্যতের সময় দেওয়া যাবে না',
      'The time cannot be in the future',
    ),
    ValidationIssue.textTooLong => _('লেখাটি অনেক বড়', 'The text is too long'),
    ValidationIssue.nameRequired => _('নাম লিখুন', 'Enter a name'),
    ValidationIssue.dueBeforeStart => _(
      'ফেরতের তারিখ শুরুর তারিখের পরে হতে হবে',
      'The due date must be after the start date',
    ),
    ValidationIssue.repaidBeforeStart => _(
      'পরিশোধের তারিখ ধারের তারিখের আগে হতে পারে না',
      'A repayment cannot be dated before the debt',
    ),
    ValidationIssue.repaymentTooLarge => _(
      'বাকি টাকার চেয়ে বেশি দেওয়া যাবে না',
      'This is more than what is left to repay',
    ),
    ValidationIssue.amountBelowRepaid => _(
      'এর চেয়ে বেশি টাকা আগেই পরিশোধ হয়েছে',
      'More than this has already been repaid',
    ),
    ValidationIssue.withdrawTooLarge => _(
      'জমার চেয়ে বেশি তোলা যাবে না',
      'This is more than you have saved',
    ),
  };

  // Reports
  String periodKind(PeriodKind k) => switch (k) {
    PeriodKind.day => _('দিন', 'Day'),
    PeriodKind.week => _('সপ্তাহ', 'Week'),
    PeriodKind.month => _('মাস', 'Month'),
    PeriodKind.year => _('বছর', 'Year'),
    PeriodKind.custom => _('নিজস্ব', 'Custom'),
  };
  String get previousPeriod => _('আগের সময়কাল', 'Previous period');
  String get nextPeriod => _('পরের সময়কাল', 'Next period');
  String get incomeVsExpense => _('আয় বনাম ব্যয়', 'Income vs expense');
  String get savings => _('সঞ্চয়', 'Savings');
  String get netSavings => _('নিট সঞ্চয়', 'Net savings');
  String savingsRate(String p) =>
      _('আয়ের $p সঞ্চয় হয়েছে', '$p of income saved');
  String overspent(String m) =>
      _('আয়ের চেয়ে $m বেশি খরচ হয়েছে', 'Spent $m more than earned');
  String get noIncomeYet =>
      _('এই সময়ে কোনো আয় নেই', 'No income in this period');
  String get spendingByCategory =>
      _('ক্যাটাগরি অনুযায়ী ব্যয়', 'Spending by category');
  String get incomeByCategory =>
      _('ক্যাটাগরি অনুযায়ী আয়', 'Income by category');
  String get spendingTrend => _('মাসিক ব্যয়ের ধারা', 'Monthly spending');
  String get comparison => _('আগের সময়ের সঙ্গে তুলনা', 'Compared with before');
  String comparisonHint(PeriodKind k, bool partial) => switch ((k, partial)) {
    (PeriodKind.month, true) => _(
      'গত মাসের একই কয় দিনের সঙ্গে',
      'Against the same days last month',
    ),
    (PeriodKind.week, true) => _(
      'গত সপ্তাহের একই কয় দিনের সঙ্গে',
      'Against the same days last week',
    ),
    (PeriodKind.year, true) => _(
      'গত বছরের একই কয় দিনের সঙ্গে',
      'Against the same days last year',
    ),
    _ => _('ঠিক আগের সময়কালের সঙ্গে', 'Against the period just before'),
  };
  String get now => _('এখন', 'Now');
  String get before => _('আগে', 'Before');
  String get noComparison => _('তুলনার তথ্য নেই', 'Nothing to compare');
  String get noReportData =>
      _('এই সময়ে কোনো লেনদেন নেই', 'No transactions in this period');
  String get exportCsv => _('CSV এক্সপোর্ট', 'Export CSV');
  String get exportFailed =>
      _('এক্সপোর্ট করা যায়নি', 'Could not export the report');
  List<String> get csvHeader => bn
      ? [
          'তারিখ',
          'ধরন',
          'ক্যাটাগরি',
          'পরিমাণ (BDT)',
          'অ্যাকাউন্ট',
          'গন্তব্য অ্যাকাউন্ট',
          'মাধ্যম',
          'বিবরণ',
          'নোট',
        ]
      : [
          'Date',
          'Type',
          'Category',
          'Amount (BDT)',
          'Account',
          'To account',
          'Method',
          'Description',
          'Notes',
        ];

  // Budget
  String get monthlyBudget => _('মাসিক বাজেট', 'Monthly budget');
  String get categoryBudgets => _('ক্যাটাগরি বাজেট', 'Category budgets');
  String get spent => _('খরচ হয়েছে', 'Spent');
  String get remaining => _('বাকি আছে', 'Remaining');
  String get overBy => _('বেশি খরচ', 'Over by');
  String ofLimit(String m) => _('$m-এর মধ্যে', 'of $m');
  String get setBudget => _('বাজেট ঠিক করুন', 'Set a budget');
  String get noBudget =>
      _('মাসিক বাজেট ঠিক করা হয়নি', 'No monthly budget set');
  String get noBudgetHint => _(
    'সীমা ঠিক করলে খরচ কতটা এগোল দেখতে পাবেন।',
    'Set a limit to see how your spending tracks against it.',
  );
  String get addCategoryBudget =>
      _('ক্যাটাগরি বাজেট যোগ করুন', 'Add a category budget');
  String budgetFrom(String m) =>
      _('$m থেকে প্রতি মাসে প্রযোজ্য', 'Applies every month from $m');
  String get removeBudget => _('বাজেট সরান', 'Remove budget');
  String budgetLevel(BudgetLevel l) => switch (l) {
    BudgetLevel.healthy => _('ঠিক আছে', 'On track'),
    BudgetLevel.warning => _('সীমার কাছাকাছি', 'Near limit'),
    BudgetLevel.exceeded => _('সীমা ছাড়িয়েছে', 'Over budget'),
  };
  String budgetAlert(String name, BudgetLevel l, String percent) =>
      l == BudgetLevel.exceeded
      ? _(
          '$name: বাজেট ছাড়িয়ে গেছে ($percent)',
          '$name: over budget ($percent)',
        )
      : _(
          '$name: বাজেটের $percent খরচ হয়েছে',
          '$name: $percent of budget used',
        );

  // Lending and borrowing
  String get debts => _('ধার-দেনা', 'Lending & borrowing');
  String debtKind(DebtKind k) => k == DebtKind.lent
      ? _('ধার দিয়েছি', 'Lent')
      : _('ধার নিয়েছি', 'Borrowed');
  String debtTotal(DebtKind k) => k == DebtKind.lent
      ? _('মোট পাওনা', 'Owed to me')
      : _('মোট দেনা', 'I owe');
  String get receivable => _('পাওনা', 'To get');
  String get payable => _('দেনা', 'To pay');
  String addDebt(DebtKind k) => k == DebtKind.lent
      ? _('ধার দেওয়া যোগ করুন', 'Add money lent')
      : _('ধার নেওয়া যোগ করুন', 'Add money borrowed');
  String get editDebt => _('ধার-দেনা সম্পাদনা', 'Edit debt');
  String person(DebtKind k) => k == DebtKind.lent
      ? _('কাকে দিয়েছেন', 'Lent to')
      : _('কার কাছ থেকে নিয়েছেন', 'Borrowed from');
  String startDate(DebtKind k) => k == DebtKind.lent
      ? _('ধার দেওয়ার তারিখ', 'Date lent')
      : _('ধার নেওয়ার তারিখ', 'Date borrowed');
  String get dueDate => _('ফেরতের তারিখ', 'Due date');
  String get noDueDate => _('তারিখ ঠিক হয়নি', 'No due date');
  String debtAccount(DebtKind k) => k == DebtKind.lent
      ? _('কোথা থেকে টাকা গেছে', 'Paid from')
      : _('কোথায় টাকা এসেছে', 'Received in');
  String repaymentAccount(DebtKind k) => k == DebtKind.lent
      ? _('কোথায় টাকা এসেছে', 'Received in')
      : _('কোথা থেকে টাকা গেছে', 'Paid from');
  String get notInBalance =>
      _('ব্যালেন্সে ধরবেন না', 'Leave balance unchanged');
  String get debtBalanceHint => _(
    'ধার-দেনা আয় বা ব্যয় হিসেবে গণনা হয় না, শুধু অ্যাকাউন্টের ব্যালেন্স বদলায়।',
    'Debts never count as income or expense. They only change the account balance.',
  );
  String debtStatus(DebtStatus st) => switch (st) {
    DebtStatus.unpaid => _('অপরিশোধিত', 'Unpaid'),
    DebtStatus.partial => _('আংশিক পরিশোধিত', 'Partly repaid'),
    DebtStatus.paid => _('পরিশোধিত', 'Repaid'),
  };
  String dueIn(int days, String n) => days < 0
      ? _('$n দিন পেরিয়ে গেছে', '$n ${n == '1' ? 'day' : 'days'} overdue')
      : days == 0
      ? _('আজ ফেরতের দিন', 'Due today')
      : _('$n দিন বাকি', '$n ${n == '1' ? 'day' : 'days'} left');
  String debtAlert(DebtKind k, String person, String amount) =>
      k == DebtKind.lent
      ? _('$person-এর কাছে $amount পাওনা', '$person owes you $amount')
      : _('$person-কে $amount দিতে হবে', 'You owe $person $amount');
  String get repaid => _('পরিশোধ হয়েছে', 'Repaid');
  String addRepayment(DebtKind k) => k == DebtKind.lent
      ? _('ফেরত পেয়েছি', 'Record money received')
      : _('পরিশোধ করেছি', 'Record repayment');
  String get repayments => _('পরিশোধের তালিকা', 'Repayments');
  String get noRepayments => _('এখনো কোনো পরিশোধ নেই', 'No repayments yet');
  String get fullAmount => _('পুরোটা', 'Full amount');
  String get settled => _('পরিশোধিত', 'Settled');
  String get noDebts => _('কোনো ধার-দেনা নেই', 'Nothing here yet');
  String noDebtsHint(DebtKind k) => k == DebtKind.lent
      ? _(
          'কাউকে টাকা ধার দিলে এখানে লিখে রাখুন।',
          'Keep track of money you lend here.',
        )
      : _(
          'কারও কাছ থেকে ধার নিলে এখানে লিখে রাখুন।',
          'Keep track of money you borrow here.',
        );
  String get deleteDebtTitle => _('এই হিসাবটি মুছবেন?', 'Delete this record?');
  String get deleteDebtBody => _(
    'এর পরিশোধগুলোও বাদ যাবে এবং ব্যালেন্স বদলে যাবে।',
    'Its repayments go too, and your balance will change.',
  );
  String get deleteRepaymentTitle =>
      _('পরিশোধটি মুছবেন?', 'Delete this repayment?');
  String get debtDeleted => _('হিসাব মুছে ফেলা হয়েছে', 'Record deleted');
  String get recordMissing =>
      _('হিসাবটি আর নেই', 'This record no longer exists');
  String get savedShort => _('সংরক্ষিত হয়েছে', 'Saved');

  // Savings goals
  String get goals => _('সঞ্চয় লক্ষ্য', 'Savings goals');
  String get goalKindCount => _('লক্ষ্য', 'Goals');
  String get newGoal => _('নতুন লক্ষ্য', 'New goal');
  String get editGoal => _('লক্ষ্য সম্পাদনা', 'Edit goal');
  String get goalName => _('লক্ষ্যের নাম', 'Goal name');
  String get goalNameHint => _('যেমন: নতুন ল্যাপটপ', 'e.g. New laptop');
  String get goalKind => _('ধরন', 'Type');
  String goalIcon(String key) => switch (key) {
    'travel' => _('ভ্রমণ', 'Travel'),
    'laptop' => _('ল্যাপটপ', 'Laptop'),
    'car' => _('গাড়ি', 'Car'),
    'emergency' => _('জরুরি তহবিল', 'Emergency'),
    'education' => _('শিক্ষা', 'Education'),
    _ => _('ব্যক্তিগত', 'Personal'),
  };
  String get targetAmount => _('লক্ষ্যের পরিমাণ', 'Target amount');
  String get alreadySaved =>
      _('এখন পর্যন্ত জমা (ঐচ্ছিক)', 'Saved so far (optional)');
  String get targetDate => _('লক্ষ্যের তারিখ', 'Target date');
  String get noTargetDate => _('তারিখ নেই', 'No date');
  String get totalSaved => _('মোট জমা', 'Total saved');
  String get goalBalanceHint => _(
    'এই টাকা আপনার ব্যালেন্সের ভেতরেই আছে, শুধু লক্ষ্যের জন্য আলাদা করে রাখা।',
    'This money is still part of your balance. It is only set aside for your goals.',
  );
  String get addMoney => _('টাকা জমান', 'Add money');
  String get withdraw => _('টাকা তুলুন', 'Take out');
  String get savedIn => _('জমা', 'Added');
  String get takenOut => _('তোলা', 'Taken out');
  String get goalComplete => _('লক্ষ্য পূরণ হয়েছে', 'Goal reached');
  String goalReached(String name) => _(
    'অভিনন্দন! "$name" লক্ষ্য পূরণ হয়েছে',
    'Congratulations! You reached “$name”',
  );
  String monthlyNeeded(String m) =>
      _('সময়মতো পৌঁছাতে মাসে $m জমান', 'Save $m a month to arrive on time');
  String goalDaysLeft(int days, String n) => days < 0
      ? _('সময় পেরিয়ে গেছে', 'Date has passed')
      : days == 0
      ? _('আজ শেষ দিন', 'Ends today')
      : _('$n দিন বাকি', '$n ${n == '1' ? 'day' : 'days'} left');
  String get savingsHistory => _('সঞ্চয়ের ইতিহাস', 'Savings history');
  String get noSavingsYet => _('এখনো কিছু জমানো হয়নি', 'Nothing saved yet');
  String get noGoals => _('কোনো সঞ্চয় লক্ষ্য নেই', 'No savings goals yet');
  String get noGoalsHint => _(
    'ভ্রমণ, ল্যাপটপ বা জরুরি তহবিলের জন্য একটি লক্ষ্য ঠিক করুন।',
    'Set one for a trip, a laptop or an emergency fund.',
  );
  String get deleteGoalTitle => _('লক্ষ্যটি মুছবেন?', 'Delete this goal?');
  String get deleteGoalBody => _(
    'সঞ্চয়ের ইতিহাসও মুছে যাবে। আপনার ব্যালেন্স বদলাবে না।',
    'Its history goes too. Your balance does not change.',
  );
  String get goalDeleted => _('লক্ষ্য মুছে ফেলা হয়েছে', 'Goal deleted');
  String ofTarget(String m) => _('$m-এর মধ্যে', 'of $m');

  // Profile
  String get bengaliDigits => _('বাংলা সংখ্যা (১২৩)', 'Bengali digits');
  String get accounts => _('অ্যাকাউন্ট', 'Accounts');
  String opening(String m) => _('শুরুর ব্যালেন্স $m', 'Opening balance $m');
  String get openingBalance => _('শুরুর ব্যালেন্স', 'Opening balance');
  String get institutionOptional => _(
    'প্রতিষ্ঠান বা ব্যবসার নাম (ঐচ্ছিক)',
    'Organisation or business (optional)',
  );
  String get signInSection => _('লগইন', 'Sign-in');
  String get signInWithGmail =>
      _('Gmail দিয়ে লগইন করুন', 'Sign in with Gmail');
  String get signInOptional => _(
    'লগইন ছাড়াও অ্যাপ ব্যবহার করা যাবে।',
    'You can also use the app without signing in.',
  );
  String signedInAs(String email) =>
      _('$email দিয়ে লগইন করা আছে', 'Signed in as $email');
  String get signOut => _('লগআউট', 'Sign out');
  String get signInUnavailable => _(
    'এই সংস্করণে Gmail লগইন এখনো চালু হয়নি',
    'Gmail sign-in is not switched on in this version yet',
  );
  String get signInCancelled =>
      _('লগইন সম্পন্ন হয়নি', 'Sign-in was not completed');
  String get signInFailed => _(
    'লগইন করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।',
    'Could not sign in. Check your internet and try again.',
  );
  String get signOutFailed => _('লগআউট করা যায়নি', 'Could not sign out');
  String get preferences => _('পছন্দ', 'Preferences');
  String get data => _('তথ্য', 'Data');
  String get sampleActive => _('নমুনা তথ্য চালু আছে', 'Sample data is loaded');
  String get removeSample => _('নমুনা তথ্য মুছুন', 'Remove sample data');
  String get removeSampleBody => _(
    'আপনার নিজের যোগ করা লেনদেন থেকে যাবে।',
    'Transactions you added yourself are kept.',
  );
  String get sampleRemoved =>
      _('নমুনা তথ্য মোছা হয়েছে', 'Sample data removed');
  String get storedLocally =>
      _('তথ্য শুধু এই ফোনে আছে', 'Data is only on this phone');
  String get storedLocallyBody => _(
    'ক্লাউড ব্যাকআপ এখনো যুক্ত হয়নি। অ্যাপ মুছলে তথ্যও মুছে যাবে।',
    'Cloud backup is not available yet. Uninstalling the app deletes your data.',
  );

  String categoryName(Category c) => _(c.nameBn, c.nameEn);
  String accountName(Account a) => _(a.nameBn, a.nameEn);

  String entryTitle(TransactionEntry e) =>
      e.category == null ? type(TxType.transfer) : categoryName(e.category!);
}

class LocaleScope extends InheritedWidget {
  const LocaleScope({
    super.key,
    required this.strings,
    required this.formatter,
    required super.child,
  });

  final Strings strings;
  final Formatter formatter;

  static LocaleScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()!;

  @override
  bool updateShouldNotify(LocaleScope old) =>
      old.strings.bn != strings.bn ||
      old.formatter.bengaliDigits != formatter.bengaliDigits;
}

extension LocaleContext on BuildContext {
  Strings get s => LocaleScope.of(this).strings;
  Formatter get f => LocaleScope.of(this).formatter;
}
