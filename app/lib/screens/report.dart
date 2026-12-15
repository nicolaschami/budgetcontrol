// REPORT (mockup v5, owner 2026-12-16: "the data on the different screen, keep the last 4 on the home").
// ONE month at a time: the same header card as the home (budget, already spent, remaining), the spending by
// category, and EVERY purchase of that month. ‹ › move month by month, the month name opens the list of months.
// C# comparison: a details page that re-runs its query (Db.expenses between two dates) each time you change month.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/db.dart';
import '../l10n/strings.dart';
import 'expense_detail.dart';
import 'widgets.dart';

class ReportScreen extends StatefulWidget {
  /// any date inside the month to show (null = the month running now)
  final DateTime? month;
  const ReportScreen({super.key, this.month});

  @override
  State<ReportScreen> createState() => _ReportState();
}

class _ReportState extends State<ReportScreen> {
  late DateTime _anchor = widget.month ?? DateTime.now();
  List<Expense>? _list; // null = still reading the database
  List<(DateTime, int, int)> _months = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = AppState.i;
    final (from, to) = s.period(_anchor);
    final rows = await Db.expenses(from, to);
    final months = await s.monthsWithPurchases();
    if (mounted) setState(() { _list = rows; _months = months; });
  }

  /// -1 = the month before, +1 = the month after (the start day of the budget month is kept)
  void _move(int step) {
    final start = AppState.i.period(_anchor).$1;
    setState(() {
      _anchor = DateTime(start.year, start.month + step, start.day);
      _list = null;
    });
    _load();
  }

  void _goTo(DateTime start) {
    setState(() { _anchor = start; _list = null; });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final (from, to) = s.period(_anchor);
    final list = _list ?? const <Expense>[];
    final spent = list.fold(0, (sum, e) => sum + e.cents);
    final isCurrentMonth = !to.isBefore(s.period().$2); // no month after the one running now
    final title = s.monthName(from);

    return Scaffold(
      appBar: AppBar(title: Text(tr('report'), style: const TextStyle(fontWeight: FontWeight.w800))),
      body: Column(children: [
        // ‹ November 2026 ▾ ›  (the name opens the list of months)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(children: [
            _arrow(Icons.chevron_left, () => _move(-1)),
            Expanded(child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickMonth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(child: Text(title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                  const Icon(Icons.arrow_drop_down, size: 22),
                ]),
              ),
            )),
            _arrow(Icons.chevron_right, isCurrentMonth ? null : () => _move(1)),
          ]),
        ),
        Expanded(child: _list == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  BudgetHeaderCard(
                    spentCents: spent,
                    budgetCents: s.budgetCents,
                    // the budget is written here too (the owner's remark of 2026-12-16)
                    title: s.budgetCents > 0
                        ? '${tr('budgetOfM', {'m': title})} · ${s.money(s.budgetCents, decimals: false)}'
                        : tr('budgetOfM', {'m': title}),
                    subtitle: '${s.dayRange(from, to)} · ${nPurchases(list.length)}',
                  ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(tr('noneMonth'), textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF6B7487), height: 1.5)),
                    )
                  else ...[
                    const SizedBox(height: 14),
                    Section(
                      title: s.budgetCents > 0 ? tr('byCatPct') : tr('byCatPctSpent'),
                      child: CategoryBars(rows: s.byCategory(list), base: s.budgetCents > 0 ? s.budgetCents : spent),
                    ),
                    const SizedBox(height: 14),
                    // every purchase of the month (the home only keeps the last 4)
                    Section(
                      title: list.length == 1 ? tr('purchasesOf1', {'m': title}) : tr('purchasesOfM', {'n': list.length, 'm': title}),
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 6),
                      child: Column(children: [
                        for (final e in list)
                          ExpenseTile(e, onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseDetailScreen(expense: e)));
                            await _load(); // it may have been edited or deleted
                          }),
                      ]),
                    ),
                  ],
                ],
              )),
      ]),
    );
  }

  Widget _arrow(IconData icon, VoidCallback? onTap) => IconButton(
        onPressed: onTap,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          disabledForegroundColor: const Color(0xFFC3CBDA),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE3E7EF))),
        ),
      );

  /// the months that have purchases, with their total and their % of the budget
  void _pickMonth() {
    final s = AppState.i;
    final current = s.period().$1;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('chooseMonth'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          Flexible(child: ListView(shrinkWrap: true, children: [
            for (final (start, cents, n) in _months)
              ListTile(
                selected: start == s.period(_anchor).$1,
                selectedTileColor: const Color(0xFFE8EDFF),
                title: Text(s.monthName(start) + (start == current ? ' · ${tr('nowM')}' : ''),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text(nPurchases(n), style: const TextStyle(fontSize: 12)),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(s.money(cents), style: TextStyle(fontWeight: FontWeight.w800,
                      color: s.budgetCents > 0 && cents > s.budgetCents ? const Color(0xFFDC2626) : null)),
                  if (s.budgetCents > 0)
                    Text('${(cents * 100 / s.budgetCents).round()}%', style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7487))),
                ]),
                onTap: () { Navigator.pop(sheet); _goTo(start); },
              ),
          ])),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}
