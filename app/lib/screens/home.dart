// HOME (mockup v2 screen 1 / 4): the budget of the month (spent / budget, bar, left, days to go), the warning when
// near or over, the spending by category, the recent expenses, and the big "Scan receipt" button.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../logic/receipt_parser.dart';
import '../services/ocr.dart';
import '../services/photos.dart';
import 'budget.dart';
import 'expense_detail.dart';
import 'expense_form.dart';
import 'premium.dart';
import 'settings.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('BudgetControle', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(tooltip: tr('premium'), icon: const Icon(Icons.workspace_premium_outlined),
                onPressed: () => _open(context, const PremiumScreen())),
            IconButton(tooltip: tr('myBudget'), icon: const Icon(Icons.account_balance_wallet_outlined),
                onPressed: () => _open(context, const BudgetScreen())),
            IconButton(tooltip: tr('settings'), icon: const Icon(Icons.settings_outlined),
                onPressed: () => _open(context, const SettingsScreen())),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110), // bottom room: the Scan button never hides a row
          children: [
            _budgetCard(context, s),
            const SizedBox(height: 14),
            if (s.month.isNotEmpty) ...[
              _byCategory(s),
              const SizedBox(height: 14),
              Section(
                title: tr('recent'),
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 6),
                child: Column(children: [
                  for (final e in s.month.take(30))
                    ExpenseTile(e, onTap: () => _open(context, ExpenseDetailScreen(expense: e))),
                ]),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(tr('noExpenses'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7487), height: 1.5)),
              ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _scanMenu(context),
          icon: const Icon(Icons.document_scanner_outlined),
          label: Text(tr('scan'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _budgetCard(BuildContext context, AppState s) {
    if (s.budgetCents == 0) {
      return Section(child: Column(children: [
        Text(tr('spent'), style: const TextStyle(color: Color(0xFF6B7487))),
        const SizedBox(height: 4),
        Text(s.money(s.spentCents), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        FilledButton.tonal(onPressed: () => _open(context, const BudgetScreen()), child: Text(tr('setBudgetFirst'))),
      ]));
    }
    final pct = s.usedPct;
    final color = levelColor(pct, s.warnPct);
    final left = s.budgetCents - s.spentCents;
    final from = DateFormat.MMMd(localeOf[lang]).format(s.period().$1);
    return Section(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // mockup v3: spent from the start of the budget month to today + the % of the budget in a ring
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('spentFrom', {'d': from}), style: const TextStyle(color: Color(0xFF6B7487), fontSize: 13)),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(s.money(s.spentCents), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: pct >= 100 ? color : null))),
          Text(tr('budgetOf', {'b': s.money(s.budgetCents, decimals: false)}), style: const TextStyle(color: Color(0xFF6B7487), fontSize: 13)),
        ])),
        const SizedBox(width: 12),
        SizedBox(width: 76, height: 76, child: Stack(alignment: Alignment.center, children: [
          SizedBox(width: 76, height: 76, child: CircularProgressIndicator(
            value: (pct / 100).clamp(0, 1), strokeWidth: 8, color: color, backgroundColor: const Color(0xFFE8ECF4), strokeCap: StrokeCap.round)),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${pct.floor()}%', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            Text(tr('ofBudget'), style: const TextStyle(fontSize: 9, color: Color(0xFF6B7487))),
          ]),
        ])),
      ]),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(value: (pct / 100).clamp(0, 1), minHeight: 8, color: color, backgroundColor: const Color(0xFFE8ECF4)),
      ),
      const SizedBox(height: 8),
      // both texts may shrink (long amounts, Spanish / French) instead of overflowing
      Row(children: [
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(
            left >= 0 ? '${tr('left')} ${s.money(left)}' : '${tr('overBy')} ${s.money(-left)}',
            style: TextStyle(fontWeight: FontWeight.w600, color: left >= 0 ? null : color)))),
        const SizedBox(width: 10),
        Flexible(child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: Text(
            tr('daysLeft', {'n': s.daysLeft}), style: const TextStyle(color: Color(0xFF6B7487), fontSize: 13))))),
      ]),
      if (pct >= s.warnPct) Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(pct >= 100 ? Icons.error_outline : Icons.warning_amber_rounded, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(pct >= 100 ? tr('exceeded') : tr('near', {'p': pct.floor()}),
              style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13))),
        ]),
      ),
    ]));
  }

  // each category: amount + its % of the BUDGET (owner 2026-12-15), the bar = the same %
  Widget _byCategory(AppState s) {
    final rows = s.byCategory();
    return Section(
      title: s.budgetCents > 0 ? tr('byCatPct') : tr('byCatPctSpent'),
      child: Column(children: [
        for (final (c, cents) in rows) Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            CatIcon(c, size: 30),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(s.catName(c), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
                Text(s.money(cents), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 4),
              ClipRRect(borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: (s.pctOf(cents) / 100).clamp(0, 1), minHeight: 6, color: Color(c.color), backgroundColor: const Color(0xFFEEF1F6))),
            ])),
            SizedBox(width: 46, child: Text('${s.pctOf(cents)}%', textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF3B5BDB)))),
          ]),
        ),
      ]),
    );
  }

  void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  /// Scan button: camera / gallery / without receipt
  void _scanMenu(BuildContext context) => showModalBottomSheet(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(tr('camera')),
              onTap: () { Navigator.pop(sheet); _scan(context, camera: true); }),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(tr('gallery')),
              onTap: () { Navigator.pop(sheet); _scan(context, camera: false); }),
          ListTile(leading: const Icon(Icons.edit_outlined), title: Text(tr('manual')),
              onTap: () { Navigator.pop(sheet); _open(context, const ExpenseFormScreen()); }),
          const SizedBox(height: 8),
        ])),
      );

  /// photo -> "Reading the receipt…" -> the New expense screen with the total already filled
  Future<void> _scan(BuildContext context, {required bool camera}) async {
    final photo = await Photos.take(camera: camera);
    if (photo == null || !context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(content: Row(children: [
        const CircularProgressIndicator(), const SizedBox(width: 18), Expanded(child: Text(tr('reading'))),
      ])),
    );
    ReceiptResult? result;
    String? error;
    try {
      result = await readReceipt((await Photos.file(photo)).path);
    } catch (e) {
      error = '$e'; // reading failed: the user types the amount (the error is shown in "What the phone read")
    }
    if (!context.mounted) return;
    Navigator.pop(context); // the "Reading" box
    _open(context, ExpenseFormScreen(scan: result ?? const ReceiptResult(), photo: photo, readError: error));
  }
}
