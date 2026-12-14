// NEW / EDIT EXPENSE (mockup v2 screen 3): the total read from the receipt (editable, "check the amount" when the
// reader was not sure), store, date, note, and the category grid. The user only has to tap a category + Save.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../data/db.dart';
import '../l10n/strings.dart';
import '../logic/receipt_parser.dart';
import '../services/photos.dart';
import 'widgets.dart';

class ExpenseFormScreen extends StatefulWidget {
  final Expense? existing; // edit
  final ReceiptResult? scan; // new from a receipt
  final String? photo; // the receipt photo just taken
  final String? readError; // the reader failed (shown in "What the phone read")
  const ExpenseFormScreen({super.key, this.existing, this.scan, this.photo, this.readError});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseFormScreen> {
  final _amount = TextEditingController();
  final _store = TextEditingController();
  final _note = TextEditingController();
  late DateTime _date;
  int? _cat;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing, r = widget.scan;
    final f = NumberFormat('0.00', localeOf[lang]);
    if (e != null) {
      _amount.text = f.format(e.amount);
      _store.text = e.store;
      _note.text = e.note;
      _date = e.date;
      _cat = e.categoryId;
    } else {
      if (r?.total != null) _amount.text = f.format(r!.total);
      _store.text = r?.store ?? '';
      _date = r?.date ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    // a NEW photo whose expense was not saved (user went back) is removed at once
    if (!_saved && widget.existing == null) Photos.remove(widget.photo);
    _amount.dispose();
    _store.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final r = widget.scan;
    final fromScan = widget.existing == null && widget.photo != null;
    final unsure = fromScan && (r?.total == null || !r!.sure);
    final hint = !fromScan ? null : widget.readError != null ? tr('readError') : r?.total == null ? tr('noTotal') : r!.sure ? tr('totalFound') : tr('totalCheck');
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? tr('newExpense') : tr('edit'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Section(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (hint != null) Row(children: [
            Icon(unsure ? Icons.warning_amber_rounded : Icons.check_circle, size: 18, color: unsure ? const Color(0xFFEA8A00) : const Color(0xFF16A34A)),
            const SizedBox(width: 6),
            Expanded(child: Text(hint, style: TextStyle(fontSize: 13, color: unsure ? const Color(0xFFB45309) : const Color(0xFF15803D), fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            autofocus: widget.existing == null && (r?.total == null),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              suffixText: s.currency, hintText: '0,00',
              helperText: tr('tapFix'), helperStyle: const TextStyle(fontSize: 11.5),
              enabledBorder: unsure ? OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFEA8A00), width: 2)) : null,
            ),
          ),
          if (fromScan) Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(onPressed: _showRead, icon: const Icon(Icons.text_snippet_outlined, size: 18), label: Text(tr('seeRead'))),
          ),
        ])),
        const SizedBox(height: 12),
        Section(child: Column(children: [
          TextField(controller: _store, decoration: InputDecoration(labelText: tr('store'), prefixIcon: const Icon(Icons.storefront_outlined))),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: InputDecoration(labelText: tr('date'), prefixIcon: const Icon(Icons.event_outlined)),
              child: Text(DateFormat.yMMMd(localeOf[lang]).format(_date)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(controller: _note, decoration: InputDecoration(labelText: tr('note'), prefixIcon: const Icon(Icons.notes_outlined))),
        ])),
        const SizedBox(height: 12),
        Section(
          title: tr('chooseCat'),
          child: GridView.count(
            crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: .9,
            children: [for (final c in s.categories) _catTile(s, c)],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: Text(tr('save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
      ]),
    );
  }

  Widget _catTile(AppState s, Category c) {
    final on = _cat == c.id;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _cat = c.id),
      child: Container(
        decoration: BoxDecoration(
          color: on ? Color(c.color).withValues(alpha: .12) : const Color(0xFFF7F8FB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? Color(c.color) : Colors.transparent, width: 2),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CatIcon(c, size: 34),
          const SizedBox(height: 4),
          Text(s.catName(c), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }

  /// the exact text the phone found on the photo, row by row (to understand a wrong total) + Copy to send it
  void _showRead() {
    final rows = widget.scan?.rows ?? const <String>[];
    final text = widget.readError ?? (rows.isEmpty ? tr('nothingRead') : rows.join('\n'));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(child: SizedBox(
        height: MediaQuery.of(sheet).size.height * .7,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(tr('seeRead'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.4)),
          )),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              icon: const Icon(Icons.copy),
              label: Text(tr('copyText')),
              onPressed: () async {
                final msg = ScaffoldMessenger.of(context);
                final nav = Navigator.of(sheet);
                await Clipboard.setData(ClipboardData(text: text));
                nav.pop();
                msg.showSnackBar(SnackBar(content: Text(tr('copied'))));
              },
            ),
          ),
        ]),
      )),
    );
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime.now());
    if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
  }

  Future<void> _save() async {
    final cents = parseCents(_amount.text);
    final msg = ScaffoldMessenger.of(context);
    if (cents == null || cents <= 0) {
      msg.showSnackBar(SnackBar(content: Text(tr('needAmount'))));
      return;
    }
    if (_cat == null) {
      msg.showSnackBar(SnackBar(content: Text(tr('needCat'))));
      return;
    }
    final old = widget.existing;
    await AppState.i.saveExpense(Expense(
      id: old?.id, cents: cents, store: _store.text.trim(), date: _date, categoryId: _cat!,
      photo: old?.photo ?? widget.photo, note: _note.text.trim(),
    ));
    _saved = true;
    if (!mounted) return;
    msg.showSnackBar(SnackBar(content: Text(tr('saved')), duration: const Duration(seconds: 2)));
    Navigator.pop(context, true);
  }
}
