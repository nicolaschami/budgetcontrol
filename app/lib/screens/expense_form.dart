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
    // mockup v3: compact (amount on one line, store + date side by side, small category tiles) and the Save button
    // FIXED at the bottom (owner: "the save need a scroll"). C# comparison: a docked panel under a scrolling panel.
    final dense = InputDecoration(isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)));
    final orange = OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: Color(0xFFEA8A00), width: 2));
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? tr('newExpense') : tr('edit')), toolbarHeight: 48),
      bottomNavigationBar: SafeArea(child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x14141B2D), blurRadius: 14, offset: Offset(0, -4))]),
        child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check),
            label: Text(tr('save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
      )),
      body: ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), children: [
        // 1. the amount, one line: hint + "What the phone read" above, the big amount box under
        if (hint != null) Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            Icon(unsure ? Icons.warning_amber_rounded : Icons.check_circle, size: 16, color: unsure ? const Color(0xFFEA8A00) : const Color(0xFF16A34A)),
            const SizedBox(width: 5),
            Expanded(child: Text(hint, maxLines: 2, style: TextStyle(fontSize: 12.5, color: unsure ? const Color(0xFFB45309) : const Color(0xFF15803D), fontWeight: FontWeight.w600))),
            if (fromScan) TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
              onPressed: _showRead, child: Text(tr('seeRead'), style: const TextStyle(fontSize: 12)),
            ),
          ]),
        ),
        TextField(
          controller: _amount,
          autofocus: widget.existing == null && (r?.total == null),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          decoration: dense.copyWith(
            suffixText: s.currency, hintText: '0,00',
            enabledBorder: unsure ? orange : null,
          ),
        ),
        const SizedBox(height: 8),
        // 2. store + date side by side, note under
        Row(children: [
          Expanded(flex: 3, child: TextField(controller: _store, decoration: dense.copyWith(labelText: tr('store')))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: dense.copyWith(labelText: tr('date')),
              child: Text(DateFormat.yMMMd(localeOf[lang]).format(_date), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          )),
        ]),
        const SizedBox(height: 8),
        TextField(controller: _note, decoration: dense.copyWith(labelText: tr('note'))),
        // 3. the categories in the user's order, small tiles
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 2, 6),
          child: Text(tr('chooseCat').toUpperCase(), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF6B7487), letterSpacing: .6)),
        ),
        GridView.count(
          crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 1.15,
          children: [for (final c in s.categories) _catTile(s, c)],
        ),
      ]),
    );
  }

  Widget _catTile(AppState s, Category c) {
    final on = _cat == c.id;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => setState(() => _cat = c.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: on ? Color(c.color).withValues(alpha: .12) : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: on ? Color(c.color) : Colors.transparent, width: 2),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(c.icon, style: TextStyle(fontSize: 19, color: Color(c.color), fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(s.catName(c), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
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
