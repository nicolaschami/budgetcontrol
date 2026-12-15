// HOME (mockup v5, the owner chose 1A on 2026-12-16): the budget of the month WRITTEN in the header with
// "Already spent" / "Remaining", the "Add a purchase" card (scan, gallery, without receipt), the spending by
// category, and only the LAST 4 purchases - everything else is on the Report screen (one month at a time).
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
import 'report.dart';
import 'settings.dart';
import 'widgets.dart';

/// how many purchases the home keeps (owner 2026-12-16: "keep the last 4, the rest in the report")
const int homePurchases = 4;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: const Text('BudgetControle', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
          actions: [
            IconButton(tooltip: tr('report'), icon: const Icon(Icons.bar_chart_rounded), visualDensity: VisualDensity.compact,
                onPressed: () => _openReport(context)),
            IconButton(tooltip: tr('premium'), icon: const Icon(Icons.workspace_premium_outlined), visualDensity: VisualDensity.compact,
                onPressed: () => _open(context, const PremiumScreen())),
            IconButton(tooltip: tr('myBudget'), icon: const Icon(Icons.account_balance_wallet_outlined), visualDensity: VisualDensity.compact,
                onPressed: () => _open(context, const BudgetScreen())),
            IconButton(tooltip: tr('settings'), icon: const Icon(Icons.settings_outlined), visualDensity: VisualDensity.compact,
                onPressed: () => _open(context, const SettingsScreen())),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _budgetCard(context, s),
            const SizedBox(height: 14),
            _scanCard(context, s),
            const SizedBox(height: 14),
            if (s.month.isNotEmpty) ...[
              Section(
                title: s.budgetCents > 0 ? tr('byCatPct') : tr('byCatPctSpent'),
                child: CategoryBars(rows: s.byCategory(), base: s.budgetCents > 0 ? s.budgetCents : s.spentCents),
              ),
              const SizedBox(height: 14),
              _lastPurchases(context, s),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Text(tr('noExpenses'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7487), height: 1.5)),
              ),
          ],
        ),
      ),
    );
  }

  /// the header: the budget written, the % ring, the bar, Already spent / Remaining, days to go
  Widget _budgetCard(BuildContext context, AppState s) {
    final from = DateFormat.MMMd(localeOf[lang]).format(s.period().$1);
    final month = s.monthName(s.period().$1);
    if (s.budgetCents == 0) {
      // no budget yet: the month total, and the button to set the budget
      return BudgetHeaderCard(
        spentCents: s.spentCents,
        budgetCents: 0,
        title: tr('spentFrom', {'d': from}),
        subtitle: tr('budgetWhy'),
        extra: FilledButton.tonalIcon(
          onPressed: () => _open(context, const BudgetScreen()),
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: Text(tr('setBudgetFirst')),
        ),
      );
    }
    return BudgetHeaderCard(
      spentCents: s.spentCents,
      budgetCents: s.budgetCents,
      title: '${tr('budgetOfM', {'m': month})} · ${s.money(s.budgetCents, decimals: false)}',
      subtitle: tr('spentFrom', {'d': from}),
      footer: tr('daysLeft', {'n': s.daysLeft}),
      warning: true,
    );
  }

  /// "Add a purchase": the scan box (camera), then the gallery and the manual entry.
  /// It also says where the purchase goes: the month + what is left of the budget.
  Widget _scanCard(BuildContext context, AppState s) {
    final month = s.monthName(s.period().$1);
    final left = s.budgetCents - s.spentCents;
    return Section(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(tr('addPurchase'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: const Color(0xFFE6F8EE), borderRadius: BorderRadius.circular(999)),
            child: Text(tr('quickScan'), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF15803D))),
          ),
        ]),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _scan(context, camera: true),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FD),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFB9C3D6), width: 1.5),
            ),
            child: Column(children: [
              const Icon(Icons.crop_free, size: 26, color: Color(0xFF3B5BDB)),
              const SizedBox(height: 6),
              Text(tr('scanTitle'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(tr('scanHelp'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7487))),
              if (s.budgetCents > 0) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFE8EDFF), borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    left >= 0
                        ? tr('goesTo', {'m': month, 'a': s.money(left)})
                        : tr('goesToOver', {'m': month, 'a': s.money(-left)}),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                        color: left >= 0 ? const Color(0xFF3B5BDB) : const Color(0xFFDC2626)),
                  ),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _scan(context, camera: false),
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: Text(tr('gallery'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
            style: _smallButton,
          )),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _open(context, const ExpenseFormScreen()),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(tr('manual'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
            style: _smallButton,
          )),
        ]),
      ]),
    );
  }

  static final ButtonStyle _smallButton = OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(40),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    side: const BorderSide(color: Color(0xFFE3E7EF)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
  );

  /// the last 4 purchases + the line that opens the Report with every purchase of the month
  Widget _lastPurchases(BuildContext context, AppState s) {
    final month = s.monthName(s.period().$1);
    return Section(
      title: tr('last4'),
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
      child: Column(children: [
        for (final e in s.month.take(homePurchases))
          ExpenseTile(e, onTap: () => _open(context, ExpenseDetailScreen(expense: e))),
        InkWell(
          onTap: () => _openReport(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Text(
              s.month.length == 1 ? tr('seeAllOf1', {'m': month}) : tr('seeAllOf', {'n': s.month.length, 'm': month}),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF3B5BDB), fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ),
      ]),
    );
  }

  void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  /// the Report; back from it the home is read again (an expense may have been edited or deleted there)
  Future<void> _openReport(BuildContext context) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportScreen()));
    await AppState.i.reload();
  }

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
