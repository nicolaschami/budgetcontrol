// MY BUDGET (mockup v2 screen 5): monthly amount, currency, warn me at N %, notifications, day the month starts.
// "Budget per category" is shown locked (premium, later).
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import 'premium.dart';
import 'widgets.dart';

const currencies = ['€', r'$', '£', 'CHF', 'MAD', 'DZD', 'TND', 'XOF', 'CAD', 'MXN', 'COP', 'ARS', 'QAR', 'AED', 'SAR'];

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetState();
}

class _BudgetState extends State<BudgetScreen> {
  final s = AppState.i;
  late final _amount = TextEditingController(text: s.budgetCents == 0 ? '' : NumberFormat('0.##', localeOf[lang]).format(s.budgetCents / 100));
  late int _warn = s.warnPct;
  late int _day = s.monthStartDay;
  late String _cur = s.currency;
  late bool _notif = s.notifications;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cents = parseCents(_amount.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(tr('myBudget'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Section(title: tr('monthly'), child: Row(children: [
          Expanded(child: TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(hintText: '1500'),
            onChanged: (_) => setState(() {}),
          )),
          const SizedBox(width: 10),
          DropdownButton<String>(
            value: currencies.contains(_cur) ? _cur : null,
            hint: Text(_cur),
            items: [for (final c in currencies) DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 18)))],
            onChanged: (v) => setState(() => _cur = v!),
          ),
        ])),
        const SizedBox(height: 12),
        Section(title: tr('warnAt'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Slider(value: _warn.toDouble(), min: 50, max: 95, divisions: 9, label: '$_warn %',
                onChanged: (v) => setState(() => _warn = v.round()))),
            Text('$_warn %', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          if (cents > 0) Text('${tr('warnEx')} ${s.money(cents * _warn ~/ 100)}', style: const TextStyle(color: Color(0xFF6B7487), fontSize: 13)),
          const Divider(height: 24),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(tr('notifs')), value: _notif, onChanged: (v) => setState(() => _notif = v)),
          Row(children: [
            Expanded(child: Text(tr('startDay'))),
            DropdownButton<int>(
              value: _day,
              items: [for (var d = 1; d <= 28; d++) DropdownMenuItem(value: d, child: Text('$d'))],
              onChanged: (v) => setState(() => _day = v!),
            ),
          ]),
        ])),
        const SizedBox(height: 12),
        Card(child: ListTile(
          leading: const Icon(Icons.lock_outline),
          title: Text(tr('catBudget')),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(8)),
            child: const Text('PREMIUM', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFB45309))),
          ),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumScreen())),
        )),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () async {
            await s.setBudget(cents: cents, warn: _warn, startDay: _day, cur: _cur, notif: _notif);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(tr('saveBudget'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}
