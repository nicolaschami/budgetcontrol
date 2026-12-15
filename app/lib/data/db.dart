// The app's own database ON THE PHONE (owner 2026-12-13: "I prefer on his phone"): one SQLite file in the app's
// private folder, nobody else can read it. 2 tables:
//   categories (id, code, name, icon, color, sort)  built-in ones have a code (c_food...) translated on screen unless the
//                                                   user renamed them (name not empty); sort = the user's order (v3)
//   expenses   (id, amount, store, date, category_id, photo, note, created)
// Amounts are stored in CENTS (integer): no rounding problems (1240.50 -> 124050).
// C# comparison: SQLite = a small local .mdf; this class = the DAL with parameterized commands (the ? marks).
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class Category {
  final int id;
  final String? code; // c_food... for the 8 built-in categories, null for the user's own
  final String name; // the user's name (own categories, or a renamed built-in one); '' = the translated built-in name
  final String icon; // an emoji
  final int color; // ARGB
  const Category({required this.id, this.code, required this.name, required this.icon, required this.color});
  bool get builtin => code != null;
  bool get isOther => code == 'c_other'; // "Other" is always kept: removed categories' expenses go there
  static Category fromMap(Map<String, Object?> m) => Category(
      id: m['id'] as int, code: m['code'] as String?, name: (m['name'] as String?) ?? '', icon: m['icon'] as String, color: m['color'] as int);
}

class Expense {
  final int? id;
  final int cents;
  final String store;
  final DateTime date;
  final int categoryId;
  final String? photo; // file name in the receipts folder (null = no photo / removed)
  final String note;
  const Expense({this.id, required this.cents, required this.store, required this.date, required this.categoryId, this.photo, this.note = ''});
  double get amount => cents / 100;
  Map<String, Object?> toMap() => {
        if (id != null) 'id': id, 'amount': cents, 'store': store, 'date': date.millisecondsSinceEpoch,
        'category_id': categoryId, 'photo': photo, 'note': note,
      };
  static Expense fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as int, cents: m['amount'] as int, store: (m['store'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int), categoryId: m['category_id'] as int,
        photo: m['photo'] as String?, note: (m['note'] as String?) ?? '',
      );
}

// the 8 categories of the mockup (owner OK 2026-12-13); the user can add his own in Settings
const builtinCategories = [
  ('c_food', '🛒', 0xFF16A34A), ('c_trans', '⛽', 0xFF3B5BDB), ('c_home', '🏠', 0xFFEA8A00), ('c_fun', '🎬', 0xFF7C3AED),
  ('c_health', '💊', 0xFFDC2626), ('c_shop', '👕', 0xFFDB2777), ('c_bills', '💡', 0xFF0891B2), ('c_other', '•••', 0xFF6B7487),
];

class Db {
  static Database? _db;

  static Future<Database> get _conn async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'budgetcontrole.db'),
        version: 2,
        // version 2 (mockup v3): column sort = the user's order of the categories
        onUpgrade: (db, from, to) async {
          if (from < 2) await db.execute('ALTER TABLE categories ADD COLUMN sort INTEGER');
        },
        onCreate: (db, v) async {
          await db.execute('CREATE TABLE categories (id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT, name TEXT, icon TEXT NOT NULL, color INTEGER NOT NULL, sort INTEGER)');
          await db.execute('CREATE TABLE expenses (id INTEGER PRIMARY KEY AUTOINCREMENT, amount INTEGER NOT NULL, store TEXT, '
              'date INTEGER NOT NULL, category_id INTEGER NOT NULL, photo TEXT, note TEXT, created INTEGER)');
          await db.execute('CREATE INDEX ix_expenses_date ON expenses(date)');
          for (final (code, icon, color) in builtinCategories) {
            await db.insert('categories', {'code': code, 'name': '', 'icon': icon, 'color': color});
          }
        },
      );

  /// in the user's order (a category without sort yet keeps its creation place)
  static Future<List<Category>> categories() async =>
      (await (await _conn).query('categories', orderBy: 'COALESCE(sort, id), id')).map(Category.fromMap).toList();

  /// a new category goes at the end of the list
  static Future<int> addCategory(String name, String icon, int color) async {
    final db = await _conn;
    final last = (await db.rawQuery('SELECT MAX(COALESCE(sort, id)) AS m FROM categories')).first['m'] as int? ?? 0;
    return db.insert('categories', {'code': null, 'name': name, 'icon': icon, 'color': color, 'sort': last + 1});
  }

  /// rename / new icon / new colour (built-in ones too: a name '' = back to the translated name)
  static Future<void> updateCategory(int id, String name, String icon, int color) async =>
      (await _conn).update('categories', {'name': name, 'icon': icon, 'color': color}, where: 'id = ?', whereArgs: [id]);

  /// the new order after a drag (ids in the order seen on screen), one transaction
  static Future<void> reorderCategories(List<int> ids) async {
    final db = await _conn;
    await db.transaction((tx) async {
      for (var i = 0; i < ids.length; i++) {
        await tx.update('categories', {'sort': i + 1}, where: 'id = ?', whereArgs: [ids[i]]);
      }
    });
  }

  /// removes a category (built-in ones too, never "Other"); its expenses move to "Other" (one transaction).
  /// Returns what Undo needs: the category row + the ids of the moved expenses.
  static Future<(Map<String, Object?>, List<int>)> deleteCategory(int id) async {
    final db = await _conn;
    return db.transaction((tx) async {
      final row = (await tx.query('categories', where: 'id = ?', whereArgs: [id])).first;
      if (row['code'] == 'c_other') throw StateError('"Other" is always kept');
      final other = (await tx.query('categories', columns: ['id'], where: 'code = ?', whereArgs: ['c_other'])).first['id'];
      final moved = [for (final e in await tx.query('expenses', columns: ['id'], where: 'category_id = ?', whereArgs: [id])) e['id'] as int];
      await tx.update('expenses', {'category_id': other}, where: 'category_id = ?', whereArgs: [id]);
      await tx.delete('categories', where: 'id = ?', whereArgs: [id]);
      return (row, moved);
    });
  }

  /// Undo of deleteCategory: the category comes back with the same id and its expenses go back to it
  static Future<void> undoDeleteCategory(Map<String, Object?> row, List<int> moved) async {
    final db = await _conn;
    await db.transaction((tx) async {
      await tx.insert('categories', row);
      for (final e in moved) {
        await tx.update('expenses', {'category_id': row['id']}, where: 'id = ?', whereArgs: [e]);
      }
    });
  }

  /// the expenses between [from] (included) and [to] (excluded), newest first
  static Future<List<Expense>> expenses(DateTime from, DateTime to) async => (await (await _conn).query('expenses',
          where: 'date >= ? AND date < ?', whereArgs: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch], orderBy: 'date DESC, id DESC'))
      .map(Expense.fromMap)
      .toList();

  /// the date + the amount of EVERY expense (2 small columns only): the Report uses it to list the months
  /// that have purchases, with their total. C# comparison: SELECT date, amount FROM expenses ORDER BY date DESC.
  static Future<List<(DateTime, int)>> datesAndAmounts() async =>
      (await (await _conn).query('expenses', columns: ['date', 'amount'], orderBy: 'date DESC'))
          .map((m) => (DateTime.fromMillisecondsSinceEpoch(m['date'] as int), m['amount'] as int))
          .toList();

  static Future<int> saveExpense(Expense e) async {
    final db = await _conn;
    if (e.id == null) return db.insert('expenses', {...e.toMap(), 'created': DateTime.now().millisecondsSinceEpoch});
    await db.update('expenses', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
    return e.id!;
  }

  static Future<void> deleteExpense(int id) async => (await _conn).delete('expenses', where: 'id = ?', whereArgs: [id]);

  /// expenses older than [before] that still have a photo (to clean the photos the user does not want to keep)
  static Future<List<Expense>> withPhotoBefore(DateTime before) async => (await (await _conn).query('expenses',
          where: 'photo IS NOT NULL AND date < ?', whereArgs: [before.millisecondsSinceEpoch]))
      .map(Expense.fromMap)
      .toList();

  static Future<void> clearPhoto(int id) async => (await _conn).update('expenses', {'photo': null}, where: 'id = ?', whereArgs: [id]);

  // ---- backup / restore (a JSON file the user keeps himself: Drive, iCloud, email)
  static Future<Map<String, Object?>> exportAll() async {
    final db = await _conn;
    return {
      'app': 'BudgetControle', 'version': 1, 'exported': DateTime.now().toIso8601String(),
      'categories': await db.query('categories'), 'expenses': await db.query('expenses'),
    };
  }

  /// replaces ALL the data with the backup (one transaction: all or nothing). Photos are not in the backup.
  static Future<void> importAll(Map<String, Object?> data) async {
    final db = await _conn;
    await db.transaction((tx) async {
      await tx.delete('expenses');
      await tx.delete('categories');
      for (final c in (data['categories'] as List)) {
        await tx.insert('categories', Map<String, Object?>.from(c as Map));
      }
      for (final e in (data['expenses'] as List)) {
        await tx.insert('expenses', {...Map<String, Object?>.from(e as Map), 'photo': null});
      }
    });
  }
}
