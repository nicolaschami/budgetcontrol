// PREMIUM (mockup v2 screen 6): what the paid version will bring, €2.99 / month or €24.99 / year, 7 days free.
// STATIC for now: the payment (Google Play / App Store subscriptions) comes in a later version.
import 'package:flutter/material.dart';

import '../l10n/strings.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumState();
}

class _PremiumState extends State<PremiumScreen> {
  bool _year = true;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('premium'))),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          const Icon(Icons.workspace_premium, size: 56, color: Color(0xFFEAB308)),
          const SizedBox(height: 6),
          Text(tr('pSub'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(children: [
            for (final f in ['f1', 'f2', 'f3', 'f4', 'f5', 'f6'])
              ListTile(dense: true, leading: const Icon(Icons.check_circle, color: Color(0xFF16A34A)), title: Text(tr(f), style: const TextStyle(fontSize: 14.5))),
          ]))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _plan(tr('pm'), '2,99 €', false)),
            const SizedBox(width: 10),
            Expanded(child: _plan(tr('py'), '24,99 €', true)),
          ]),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('soon')))),
            child: Text(tr('trial'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 10),
          Text(tr('freeKeep'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7487), fontSize: 13)),
        ]),
      );

  Widget _plan(String name, String price, bool year) {
    final on = _year == year;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _year = year),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: on ? const Color(0xFF3B5BDB) : const Color(0xFFDDE2EC), width: on ? 2 : 1),
        ),
        child: Column(children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(price, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          if (year) const Text('-30 %', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      ),
    );
  }
}
