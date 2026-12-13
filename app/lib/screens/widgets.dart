// Small pieces used by several screens (= user controls).
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/db.dart';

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
