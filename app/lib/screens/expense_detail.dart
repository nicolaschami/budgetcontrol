// ONE EXPENSE (mockup v2 screen 7): the receipt photo kept on the phone (tap = full screen with zoom), the details,
// Edit and Delete (Delete also removes the photo).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../data/db.dart';
import '../l10n/strings.dart';
import '../services/photos.dart';
import 'expense_form.dart';
import 'widgets.dart';

class ExpenseDetailScreen extends StatefulWidget {
  final Expense expense;
  const ExpenseDetailScreen({super.key, required this.expense});

  @override
  State<ExpenseDetailScreen> createState() => _ExpenseDetailState();
}

class _ExpenseDetailState extends State<ExpenseDetailScreen> {
  late Expense e = widget.expense;
  File? _photo;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final f = e.photo == null ? null : await Photos.file(e.photo!);
    if (mounted) setState(() => _photo = (f != null && f.existsSync()) ? f : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    final c = s.categoryOf(e.categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(tr('expense')), actions: [
        IconButton(tooltip: tr('edit'), icon: const Icon(Icons.edit_outlined), onPressed: _edit),
        IconButton(tooltip: tr('delete'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Section(child: Column(children: [
          CatIcon(c, size: 52),
          const SizedBox(height: 8),
          Text('-${s.money(e.cents)}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          if (e.store.isNotEmpty) Text(e.store, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('${s.catName(c)} · ${DateFormat.yMMMd(localeOf[lang]).format(e.date)}', style: const TextStyle(color: Color(0xFF6B7487))),
          if (e.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(e.note, textAlign: TextAlign.center)),
        ])),
        const SizedBox(height: 12),
        Section(
          title: tr('receipt'),
          child: _photo == null
              ? Padding(padding: const EdgeInsets.all(20), child: Text(tr('noPhoto'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6B7487))))
              : GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FullPhoto(_photo!))),
                  child: Column(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(_photo!, height: 320, fit: BoxFit.contain)),
                    const SizedBox(height: 6),
                    Text(tr('zoom'), style: const TextStyle(fontSize: 12, color: Color(0xFF6B7487))),
                  ]),
                ),
        ),
      ]),
    );
  }

  Future<void> _edit() async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ExpenseFormScreen(existing: e)));
    if (ok == true && mounted) {
      // read the saved version again from the month list (or close if it moved to another month)
      final again = AppState.i.month.where((x) => x.id == e.id);
      if (again.isEmpty) {
        Navigator.pop(context);
      } else {
        setState(() => e = again.first);
      }
    }
  }

  Future<void> _delete() async {
    if (!await confirmBox(context, tr('deleteQ'), tr('delete'))) return;
    await Photos.remove(e.photo);
    await AppState.i.deleteExpense(e);
    if (mounted) Navigator.pop(context);
  }
}

class _FullPhoto extends StatelessWidget {
  final File file;
  const _FullPhoto(this.file);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(file))),
      );
}
