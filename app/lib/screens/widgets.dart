// Small pieces used by several screens (= user controls).
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/db.dart';
import '../l10n/strings.dart';

/// the round coloured category icon (emoji on a soft background of the category colour)
class CatIcon extends StatelessWidget {
  final Category cat;
  final double size;
  const CatIcon(this.cat, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(color: Color(cat.color).withValues(alpha: .14), borderRadius: BorderRadius.circular(size * .3)),
        child: Text(cat.icon, style: TextStyle(fontSize: size * .45, color: Color(cat.color), fontWeight: FontWeight.w800)),
      );
}

/// one expense row (icon, store, category · date, amount)
class ExpenseTile extends StatelessWidget {
  final Expense e;
  final VoidCallback onTap;
  const ExpenseTile(this.e, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final c = s.categoryOf(e.categoryId);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      leading: CatIcon(c),
      title: Text(e.store.isEmpty ? s.catName(c) : e.store, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${s.catName(c)} · ${s.dateText(e.date)}${e.photo != null ? '  🧾' : ''}', style: const TextStyle(fontSize: 12.5)),
      trailing: Text('-${s.money(e.cents)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    );
  }
}

/// a white rounded box with a small grey title
class Section extends StatelessWidget {
  final String? title;
  final Widget child;
  final EdgeInsets padding;
  const Section({super.key, this.title, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (title != null) Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(title!.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF6B7487), letterSpacing: .6)),
            ),
            child,
          ]),
        ),
      );
}

/// the colour of the budget: blue (fine), amber (near), red (over)
Color levelColor(double pct, int warn) => pct >= 100 ? const Color(0xFFDC2626) : pct >= warn ? const Color(0xFFEA8A00) : const Color(0xFF3B5BDB);

/// "12,50" / "12.50" / "1 240,5" typed by the user -> cents (null = not a number)
int? parseCents(String text) {
  var t = text.replaceAll(RegExp(r'[^\d.,]'), '');
  if (t.isEmpty) return null;
  final lastSep = t.lastIndexOf(RegExp(r'[.,]'));
  if (lastSep >= 0 && t.length - lastSep - 1 <= 2) {
    t = '${t.substring(0, lastSep).replaceAll(RegExp(r'[.,]'), '')}.${t.substring(lastSep + 1)}';
  } else {
    t = t.replaceAll(RegExp(r'[.,]'), '');
  }
  final v = double.tryParse(t);
  return v == null ? null : (v * 100).round();
}

Future<bool> confirmBox(BuildContext context, String question, String yes) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(MaterialLocalizations.of(c).cancelButtonLabel)),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40), backgroundColor: const Color(0xFFDC2626)),
              onPressed: () => Navigator.pop(c, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;

/// THE HEADER CARD of the home and of the Report (mockup v5, the owner chose 1A on 2026-12-16).
/// It always SAYS the budget, and under the bar "Already spent" / "Remaining" (red "Over budget by" when passed).
/// C# comparison: a UserControl with a few properties, used by two pages.
class BudgetHeaderCard extends StatelessWidget {
  final int spentCents;
  final int budgetCents; // 0 = no budget set: no ring, no bar, no Already spent / Remaining
  final String title; // "Budget of December · €2,000.00"
  final String subtitle; // "Spent from Dec 1 to today" / "Nov 1 – Nov 30 · 34 purchases"
  final String? footer; // "12 days to go" (the Report does not show it)
  final bool warning; // the amber / red box (home only)
  final Widget? extra; // the "Set your monthly budget" button when there is no budget
  const BudgetHeaderCard({
    super.key, required this.spentCents, required this.budgetCents, required this.title,
    required this.subtitle, this.footer, this.warning = false, this.extra,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final pct = budgetCents == 0 ? 0.0 : spentCents * 100 / budgetCents;
    final color = levelColor(pct, s.warnPct);
    final left = budgetCents - spentCents;
    const grey = TextStyle(color: Color(0xFF6B7487), fontSize: 13);
    return Section(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: grey, maxLines: 2), // the budget is written here
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(s.money(spentCents), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: pct >= 100 ? color : null))),
          Text(subtitle, style: grey.copyWith(fontSize: 12.5), maxLines: 2),
        ])),
        if (budgetCents > 0) ...[
          const SizedBox(width: 12),
          SizedBox(width: 76, height: 76, child: Stack(alignment: Alignment.center, children: [
            SizedBox(width: 76, height: 76, child: CircularProgressIndicator(
                value: (pct / 100).clamp(0, 1), strokeWidth: 8, color: color,
                backgroundColor: const Color(0xFFE8ECF4), strokeCap: StrokeCap.round)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${pct.floor()}%', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
              Text(tr('ofBudget'), style: const TextStyle(fontSize: 9, color: Color(0xFF6B7487))),
            ]),
          ])),
        ],
      ]),
      if (budgetCents > 0) ...[
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: (pct / 100).clamp(0, 1), minHeight: 8, color: color, backgroundColor: const Color(0xFFE8ECF4)),
        ),
        const SizedBox(height: 10),
        // the two labels the owner asked for; both shrink instead of overflowing (long amounts, es / fr)
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: _stat(tr('alreadySpent'), s.money(spentCents), null, Alignment.centerLeft)),
          const SizedBox(width: 10),
          Expanded(child: _stat(left >= 0 ? tr('remaining') : tr('overBudgetBy'), s.money(left.abs()),
              left >= 0 ? const Color(0xFF16A34A) : color, Alignment.centerRight)),
        ]),
      ],
      if (extra != null) ...[const SizedBox(height: 10), extra!],
      if (footer != null) Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Align(alignment: Alignment.centerRight,
            child: Text(footer!, style: const TextStyle(color: Color(0xFF6B7487), fontSize: 12.5))),
      ),
      if (warning && budgetCents > 0 && pct >= s.warnPct) Container(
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

  Widget _stat(String label, String amount, Color? color, Alignment side) => Column(
        crossAxisAlignment: side == Alignment.centerLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF6B7487), fontSize: 12)),
          FittedBox(fit: BoxFit.scaleDown, alignment: side,
              child: Text(amount, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color))),
        ],
      );
}

/// "By category": one line per category with its amount, its bar and its % of the budget (mockup v3).
/// [base] = the budget, or what was spent that month when there is no budget.
class CategoryBars extends StatelessWidget {
  final List<(Category, int)> rows;
  final int base;
  const CategoryBars({super.key, required this.rows, required this.base});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    return Column(children: [
      for (final (c, cents) in rows)
        Padding(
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
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                    value: base == 0 ? 0 : (cents / base).clamp(0, 1), minHeight: 6,
                    color: Color(c.color), backgroundColor: const Color(0xFFEEF1F6)),
              ),
            ])),
            SizedBox(width: 46, child: Text('${base == 0 ? 0 : (cents * 100 / base).round()}%', textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF3B5BDB)))),
          ]),
        ),
    ]);
  }
}
