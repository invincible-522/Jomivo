import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities.dart';
import '../../domain/ledger.dart';
import '../../domain/period.dart';
import 'transaction_tile.dart';

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<TransactionHistoryScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  TransactionFilter _filter = const TransactionFilter();

  /// Kept on screen while a new filter loads, so the list does not flash.
  List<TransactionEntry>? _last;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _set({TxType? type, String? search}) => setState(() {
    _filter = TransactionFilter(
      type: search != null ? _filter.type : type,
      categoryId: search != null ? _filter.categoryId : null,
      method: _filter.method,
      range: _filter.range,
      search: search ?? _filter.search,
    );
  });

  void _clear() {
    _debounce?.cancel();
    _search.clear();
    setState(() => _filter = const TransactionFilter());
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<TransactionFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FilterSheet(initial: _filter),
    );
    if (result != null) setState(() => _filter = result);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, p = context.colors;
    final value = ref.watch(transactionsProvider(_filter));
    if (value.hasValue) _last = value.requireValue;
    return Scaffold(
      appBar: AppBar(title: Text(s.history)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.page,
                Gap.sm,
                Gap.page,
                Gap.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('search'),
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: s.searchHint,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: p.textMuted,
                        ),
                        suffixIcon: _filter.search.isEmpty
                            ? null
                            : IconButton(
                                tooltip: s.clear,
                                icon: const Icon(Icons.close_rounded, size: 20),
                                onPressed: () {
                                  _search.clear();
                                  _set(search: '');
                                },
                              ),
                      ),
                      onChanged: (v) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 250),
                          () => _set(search: v),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  Badge(
                    isLabelVisible: _filter.activeCount > 0,
                    backgroundColor: p.accent,
                    textColor: p.background,
                    label: Text(context.f.number(_filter.activeCount)),
                    child: IconButton.filled(
                      tooltip: s.filters,
                      style: IconButton.styleFrom(
                        backgroundColor: p.surface,
                        foregroundColor: p.text,
                        fixedSize: const Size.square(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Corner.sm),
                          side: BorderSide(color: p.outline),
                        ),
                      ),
                      onPressed: _openFilters,
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: SegmentedTabs<TxType?>(
                values: const [null, TxType.income, TxType.expense],
                selected: _filter.type,
                label: (t) => t == null ? s.all : s.type(t),
                onChanged: (t) => _set(type: t),
              ),
            ),
            const SizedBox(height: Gap.sm),
            Expanded(
              child: value.hasError
                  ? EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: s.loadFailed,
                      action: OutlinedButton(
                        onPressed: () =>
                            ref.invalidate(transactionsProvider(_filter)),
                        child: Text(s.retry),
                      ),
                    )
                  : _last == null
                  ? const Padding(
                      padding: EdgeInsets.all(Gap.page),
                      child: Skeleton(height: 260),
                    )
                  : _last!.isEmpty
                  ? EmptyState(
                      icon: _filter.isEmpty
                          ? Icons.receipt_long_outlined
                          : Icons.search_off_rounded,
                      title: _filter.isEmpty ? s.noTransactions : s.noMatches,
                      message: _filter.isEmpty
                          ? s.noTransactionsHint
                          : s.noMatchesHint,
                      action: _filter.isEmpty
                          ? null
                          : OutlinedButton(
                              onPressed: _clear,
                              child: Text(s.clearFilters),
                            ),
                    )
                  : _GroupedList(_last!),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupedList extends ConsumerWidget {
  const _GroupedList(this.entries);
  final List<TransactionEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = <DateTime, List<TransactionEntry>>{};
    for (final e in entries) {
      final t = e.occurredAt;
      (days[DateTime(t.year, t.month, t.day)] ??= []).add(e);
    }
    final groups = days.entries.toList();
    final now = ref.watch(clockProvider)();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl),
      itemCount: groups.length,
      itemBuilder: (context, i) {
        final MapEntry(key: day, value: items) = groups[i];
        final net = Totals.of(items).net;
        final age = DateTime(
          now.year,
          now.month,
          now.day,
        ).difference(day).inHours;
        final name = age < 12
            ? context.s.today
            : age < 36
            ? context.s.yesterday
            : context.f.weekday(day);
        return Padding(
          padding: const EdgeInsets.only(bottom: Gap.lg),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, Gap.xs, 4, Gap.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: name,
                          style: context.texts.titleSmall,
                          children: [
                            TextSpan(
                              text: '  ${context.f.date(day)}',
                              style: context.texts.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      context.f.money(net, signed: true),
                      style: context.texts.labelMedium!.copyWith(
                        color: context.colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (j, e) in items.indexed) ...[
                      if (j > 0) const Divider(indent: 70),
                      SwipeableTransactionTile(e),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.initial});
  final TransactionFilter initial;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late String? _category = widget.initial.categoryId;
  late PaymentMethod? _method = widget.initial.method;
  late DateRange? _range = widget.initial.range;

  Future<void> _pickRange() async {
    final now = ref.read(clockProvider)();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: _range == null
          ? null
          : DateTimeRange(
              start: _range!.start,
              end: DateTime(
                _range!.end.year,
                _range!.end.month,
                _range!.end.day - 1,
              ),
            ),
    );
    if (r != null) setState(() => _range = Period.custom(r.start, r.end).range);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final categories = [
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (widget.initial.type == null || c.type == widget.initial.type) c,
    ];
    Widget label(String t) => Padding(
      padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.sm),
      child: Text(t, style: context.texts.titleSmall),
    );
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              children: [
                Text(s.filters, style: context.texts.titleLarge),
                label(s.dateRange),
                Row(
                  children: [
                    ChoicePill(
                      icon: Icons.date_range_rounded,
                      label: _range == null
                          ? s.chooseDates
                          : '${f.dayMonth(_range!.start)} – ${f.dayMonth(DateTime(_range!.end.year, _range!.end.month, _range!.end.day - 1))}',
                      selected: _range != null,
                      onTap: _pickRange,
                    ),
                    if (_range != null)
                      IconButton(
                        tooltip: s.clear,
                        onPressed: () => setState(() => _range = null),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                  ],
                ),
                label(s.category),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  children: [
                    for (final c in categories)
                      ChoicePill(
                        label: s.categoryName(c),
                        selected: c.id == _category,
                        onTap: () => setState(
                          () => _category = c.id == _category ? null : c.id,
                        ),
                      ),
                  ],
                ),
                label(s.paymentMethod),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  children: [
                    for (final m in PaymentMethod.values)
                      ChoicePill(
                        label: s.method(m),
                        selected: m == _method,
                        onTap: () =>
                            setState(() => _method = m == _method ? null : m),
                      ),
                  ],
                ),
                const SizedBox(height: Gap.lg),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.lg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _category = null;
                      _method = null;
                      _range = null;
                    }),
                    child: Text(s.clear),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  flex: 2,
                  child: PrimaryButton(
                    label: s.apply,
                    onPressed: () => Navigator.pop(
                      context,
                      TransactionFilter(
                        type: widget.initial.type,
                        search: widget.initial.search,
                        categoryId: _category,
                        method: _method,
                        range: _range,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
