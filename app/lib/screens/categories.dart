// SETTINGS > CATEGORIES (mockup v3 screen 3): hold ≡ and drag to change the order (the same order on New expense),
// tap a category to rename it / change its icon and colour (built-in ones too), 🗑 removes it (built-in ones too,
// owner 2026-12-15: "remove some like Home"); its expenses move to "Other", with Undo. "Other" is always kept.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/db.dart';
import '../l10n/strings.dart';
import 'widgets.dart';

const _icons = ['🛒', '⛽', '🏠', '🎬', '💊', '👕', '💡', '🍔', '☕', '🍷', '🐶', '👶', '🎓', '✈️', '🏋️', '🎁', '💇', '🚗', '📱', '🧾', '🏦', '🎮', '🌱', '•••'];
const _colors = [0xFF3B5BDB, 0xFF16A34A, 0xFFEA8A00, 0xFF7C3AED, 0xFFDC2626, 0xFFDB2777, 0xFF0891B2, 0xFF6B7487];

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.i;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(tr('categories'))),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => editCategory(context, null),
          icon: const Icon(Icons.add),
          label: Text(tr('newCat')),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
            child: Text(tr('dragHint'), style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7487))),
          ),
          Expanded(child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
            buildDefaultDragHandles: false,
            itemCount: s.categories.length,
            onReorderItem: (from, to) {
              final list = [...s.categories];
              list.insert(to, list.removeAt(from));
              s.setCategoryOrder(list);
            },
            itemBuilder: (context, i) {
              final c = s.categories[i];
              return Padding(
                key: ValueKey(c.id),
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.only(left: 4, right: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onTap: () => editCategory(context, c),
                    leading: Row(mainAxisSize: MainAxisSize.min, children: [
                      ReorderableDragStartListener(
                        index: i,
                        child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle, color: Color(0xFFA3ABBB))),
                      ),
                      CatIcon(c, size: 32),
                    ]),
                    title: Text(s.catName(c), style: const TextStyle(fontSize: 15)),
                    trailing: c.isOther
                        ? Padding(padding: const EdgeInsets.only(right: 12), child: Text(tr('alwaysKept'), style: const TextStyle(fontSize: 11, color: Color(0xFF6B7487))))
                        : IconButton(icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)), onPressed: () => _delete(context, c)),
                  ),
                ),
              );
            },
          )),
        ]),
      ),
    );
  }

  /// removes at once, with UNDO in the message at the bottom (no "are you sure" box)
  Future<void> _delete(BuildContext context, Category c) async {
    final s = AppState.i;
    final name = s.catName(c);
    final msg = ScaffoldMessenger.of(context);
    final (row, moved) = await Db.deleteCategory(c.id);
    await s.reload();
    msg.hideCurrentSnackBar();
    msg.showSnackBar(SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(tr('catRemoved', {'c': name, 'n': moved.length})),
      action: SnackBarAction(label: tr('undo'), onPressed: () async {
        await Db.undoDeleteCategory(row, moved);
        await s.reload();
      }),
    ));
  }
}

/// New category (c == null) or edit one: name + icon + colour. A built-in category with its name emptied gets its
/// translated name back.
Future<void> editCategory(BuildContext context, Category? c) async {
  final s = AppState.i;
  final name = TextEditingController(text: c == null ? '' : s.catName(c));
  var icon = c?.icon ?? _icons[7];
  var color = c?.color ?? _colors.first;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => StatefulBuilder(builder: (d, set) => AlertDialog(
      title: Text(c == null ? tr('newCat') : tr('editCat')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, autofocus: c == null, maxLength: 20, decoration: InputDecoration(labelText: tr('catName'))),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final i in [if (!_icons.contains(icon)) icon, ..._icons]) InkWell(
            onTap: () => set(() => icon = i),
            child: Container(
              width: 38, height: 38, alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                  color: icon == i ? Color(color).withValues(alpha: .12) : null,
                  border: Border.all(color: icon == i ? Color(color) : const Color(0xFFDDE2EC), width: icon == i ? 2 : 1)),
              child: Text(i, style: const TextStyle(fontSize: 18)),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final col in [if (!_colors.contains(color)) color, ..._colors]) InkWell(
            onTap: () => set(() => color = col),
            child: CircleAvatar(radius: 14, backgroundColor: Color(col),
                child: color == col ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
          ),
        ]),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text(tr('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: () => Navigator.pop(d, name.text.trim().isNotEmpty || (c?.builtin ?? false)),
          child: Text(c == null ? tr('addCat') : tr('saveCat')),
        ),
      ],
    )),
  );
  if (ok == true) {
    final n = name.text.trim();
    if (c == null) {
      await Db.addCategory(n, icon, color);
    } else {
      // a built-in category keeps '' while its name is the translated one (it then follows the app language)
      final keep = c.builtin && (n.isEmpty || n == tr(c.code!)) ? '' : n;
      await Db.updateCategory(c.id, keep, icon, color);
    }
    await s.reload();
  }
  name.dispose();
}
