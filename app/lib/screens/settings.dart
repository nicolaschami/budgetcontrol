// SETTINGS (mockup v2 screen 8): language, categories (own screen: categories.dart, mockup v3), receipt photos
// (keep N months, space used), backup to a file / restore, "Everything is stored only on this phone".
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../services/backup.dart';
import '../services/photos.dart';
import 'categories.dart';
import 'premium.dart';
import 'widgets.dart';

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
            Card(child: ListTile(
              leading: const Icon(Icons.category_outlined),
              title: Text(tr('categories')),
              subtitle: Text(tr('nCats', {'n': s.categories.length})),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            )),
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

  Future<void> _restore() async {
    final msg = ScaffoldMessenger.of(context);
    final r = await Backup.pickAndRestore(() => confirmBox(context, tr('restoreQ'), tr('restore')));
    if (r == null) return;
    if (r) await s.reload();
    msg.showSnackBar(SnackBar(content: Text(r ? tr('restored') : tr('badBackup'))));
  }
}
