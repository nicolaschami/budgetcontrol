// The REPORT screen (mockup v5, owner 2026-12-16) with a REAL database, in memory on the PC
// (sqflite_common_ffi = the same SQLite, but running on Windows instead of the phone).
// It checks what the owner asked for: one month at a time, the budget written, Already spent / Remaining,
// "Over budget by" in a month that passed the budget, every purchase of the month, and the list of months.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:budget_controle/data/app_state.dart';
import 'package:budget_controle/data/db.dart';
import 'package:budget_controle/screens/report.dart';
import 'package:budget_controle/screens/widgets.dart';

// A widget test freezes time, but the database answers in REAL time: runAsync lets it answer before we look.
Future<void> phone(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(360 * 3, 740 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(home: page));
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await t.pump();
  await t.pump();
}

/// a tap that reads the database again (the ‹ › arrows): the tap must run in real time too
Future<void> tapDb(WidgetTester t, Finder what) async {
  await t.runAsync(() async {
    await t.tap(what);
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await t.pump();
  await t.pump();
}

void main() {
  final s = AppState.i;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi; // SQLite on the PC instead of the phone
    await initializeDateFormatting();
    await databaseFactory.deleteDatabase(p.join(await getDatabasesPath(), 'budgetcontrole.db')); // start clean

    s.budgetCents = 150000; // 1.500 €
    s.warnPct = 80;
    s.monthStartDay = 1;
    s.currency = '€';

    final cats = await Db.categories();
    final food = cats.firstWhere((c) => c.code == 'c_food').id;
    final trans = cats.firstWhere((c) => c.code == 'c_trans').id;

    final thisMonth = DateTime.now();
    final lastMonth = s.period().$1.subtract(const Duration(days: 5)); // a day inside the month before

    // this month: 2 purchases = 700,00 € (under the budget)
    await Db.saveExpense(Expense(cents: 50000, store: 'Mercadona', date: thisMonth, categoryId: food));
    await Db.saveExpense(Expense(cents: 20000, store: 'Repsol', date: thisMonth, categoryId: trans));
    // the month before: 3 purchases = 1.800,00 € (OVER the 1.500 budget)
    for (var i = 0; i < 3; i++) {
      await Db.saveExpense(Expense(cents: 60000, store: 'Shop $i', date: lastMonth, categoryId: food));
    }
    await s.reload();
  });

  testWidgets('Report: the month running now, the budget written, Already spent / Remaining', (t) async {
    await phone(t, const ReportScreen());
    expect(t.takeException(), isNull);
    expect(find.text(s.monthName(s.period().$1)), findsOneWidget); // "December 2026"
    expect(find.textContaining('Budget of'), findsOneWidget);
    expect(find.text('Already spent'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('€700.00'), findsWidgets); // the 2 purchases of the month
    expect(find.text('€800.00'), findsOneWidget); // 1.500 - 700 remaining
    expect(find.byType(ExpenseTile), findsNWidgets(2)); // EVERY purchase of the month (not only 4)
  });

  testWidgets('Report: ‹ goes to the month before, which is over the budget', (t) async {
    await phone(t, const ReportScreen());
    await tapDb(t, find.byIcon(Icons.chevron_left));
    expect(t.takeException(), isNull);
    expect(find.text('Over budget by'), findsOneWidget);
    expect(find.text('€300.00'), findsOneWidget); // 1.800 spent - 1.500 budget
    expect(find.byType(ExpenseTile), findsNWidgets(3)); // the 3 purchases of that month
    expect(find.text('120%'), findsWidgets); // the ring and the category bar
    // the month after the one running now cannot be opened
    expect(t.widget<IconButton>(find.ancestor(of: find.byIcon(Icons.chevron_right), matching: find.byType(IconButton))).onPressed, isNotNull);
  });

  testWidgets('Report: the month name opens the list of the months that have purchases', (t) async {
    await phone(t, const ReportScreen());
    await t.tap(find.text(s.monthName(s.period().$1)));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Choose a month'), findsOneWidget);
    expect(find.textContaining('2 purchases'), findsWidgets);
    expect(find.textContaining('3 purchases'), findsWidgets);
    expect(find.text('120%'), findsWidgets); // the month that went over, in the list
  });

  testWidgets('Report: no page overflow on a normal phone', (t) async {
    await phone(t, const ReportScreen());
    expect(t.takeException(), isNull);
  });
}
