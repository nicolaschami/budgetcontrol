// SETTINGS (mockup v2 screen 8): language, categories (the user adds his own: name + icon + colour), receipt photos
// (keep N months, space used), backup to a file / restore, "Everything is stored only on this phone".
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/db.dart';
import '../l10n/strings.dart';
import '../services/backup.dart';
import '../services/photos.dart';
import 'premium.dart';
import 'widgets.dart';

const _icons = ['🍔', '☕', '🍷', '🐶', '👶', '🎓', '✈️', '🏋️', '🎁', '💇', '🚗', '📱', '🧾', '🏦', '🎮', '🌱'];
const _colors = [0xFF3B5BDB, 0xFF16A34A, 0xFFEA8A00, 0xFF7C3AED, 0xFFDC2626, 0xFFDB2777, 0xFF0891B2, 0xFF6B7487];

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  final s = AppState.i;
  int? _bytes;

  @override
  void initState() {
    super.initState();
    Photos.bytes().then((b) => mounted ? setState(() => _bytes = b) : null);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: Text(tr('settings'))),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            Section(title: tr('language'), child: DropdownButton<String>(
              isExpanded: true,
              value: s.language,
              items: [
                DropdownMenuItem(value: '', child: Text(tr('phoneLang'))),
                for (final l in languages) DropdownMenuItem(value: l, child: Text(languageNames[l]!)),
              ],
              onChanged: (v) => s.setLanguage(v ?? ''),
            )),
            const SizedBox(height: 12),
            Section(
              title: tr('categories'),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(children: [
                for (final c in s.categories) ListTile(
                  contentPadding: EdgeInsets.zero, dense: true,
                  leading: CatIcon(c, size: 34),
                  title: Text(s.catName(c), style: const TextStyle(fontSize: 15)),
                  trailing: c.builtin ? null : IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteCat(c)),
                ),
                TextButton.icon(onPressed: _newCat, icon: const Icon(Icons.add), label: Text(tr('newCat'))),
              ]),
            ),
            const SizedBox(height: 12),
            Section(title: tr('photos'), child: Column(children: [
              Row(children: [
                Expanded(child: Text(tr('keepPhotos'))),
                DropdownButton<int>(
                  value: s.keepPhotosMonths,
                  items: [
                    DropdownMenuItem(value: 0, child: Text(tr('never'))),
                    for (final m in [3, 6, 12, 24]) DropdownMenuItem(value: m, child: Text(tr('months', {'n': m}))),
                    DropdownMenuItem(value: -1, child: Text(tr('always'))),
                  ],
                  onChanged: (v) async {
                    await s.setKeepPhotos(v!);
                    await Photos.clean();
                    final b = await Photos.bytes();
                    if (mounted) setState(() => _bytes = b);
                  },
                ),
              ]),
              Row(children: [
                Expanded(child: Text(tr('space'))),
                Text(_bytes == null ? '…' : '${(_bytes! / 1048576).toStringAsFixed(1)} MB', style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ])),
            const SizedBox(height: 12),
            Card(child: Column(children: [
              ListTile(leading: const Icon(Icons.upload_file_outlined), title: Text(tr('backup')), onTap: Backup.export),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.restore_outlined), title: Text(tr('restore')), onTap: _restore),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.workspace_premium_outlined), title: Text(tr('premium')),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumScreen()))),
            ])),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_outline, size: 16, color: Color(0xFF16A34A)),
              const SizedBox(width: 6),
              Flexible(child: Text(tr('where'), style: const TextStyle(color: Color(0xFF15803D), fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
          ]),
        ),
      );

  Future<void> _deleteCat(Category c) async {
    if (!await confirmBox(context, tr('deleteCatQ'), tr('delete'))) return;
    await Db.deleteCategory(c.id);
    await s.reload();
  }

  /// New category: name + icon + colour
  Future<void> _newCat() async {
    final name = TextEditingController();
    var icon = _icons.first;
    var color = _colors.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
        title: Text(tr('newCat')),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, maxLength: 20, decoration: InputDecoration(labelText: tr('catName'))),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final i in _icons) InkWell(
              onTap: () => set(() => icon = i),
              child: Container(
                width: 40, height: 40, alignment: Alignment.center,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: icon == i ? Color(color) : const Color(0xFFDDE2EC), width: icon == i ? 2 : 1)),
                child: Text(i, style: const TextStyle(fontSize: 20)),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final col in _colors) InkWell(
              onTap: () => set(() => color = col),
              child: CircleAvatar(radius: 14, backgroundColor: Color(col),
                  child: color == col ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
            ),
          ]),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel'))),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
              onPressed: () => Navigator.pop(c, name.text.trim().isNotEmpty), child: Text(tr('addCat'))),
        ],
      )),
    );
    if (ok == true) {
      await Db.addCategory(name.text.trim(), icon, color);
      await s.reload();
    }
    name.dispose();
  }

  Future<void> _restore() async {
    final msg = ScaffoldMessenger.of(context);
    final r = await Backup.pickAndRestore(() => confirmBox(context, tr('restoreQ'), tr('restore')));
    if (r == null) return;
    if (r) await s.reload();
    msg.showSnackBar(SnackBar(content: Text(r ? tr('restored') : tr('badBackup'))));
  }
}
