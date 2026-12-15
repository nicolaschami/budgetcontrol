// Draws the main screens on a normal phone size (360 x 740) WITHOUT a phone: catches "overflowed" layout errors and
// checks the Save button is visible without scrolling (mockup v3). The data is put in memory (no database).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:budget_controle/data/app_state.dart';
import 'package:budget_controle/data/db.dart';
import 'package:budget_controle/screens/expense_form.dart';
import 'package:budget_controle/screens/home.dart';
import 'package:budget_controle/screens/widgets.dart';
import 'package:budget_controle/logic/receipt_parser.dart';

Future<void> phone(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(360 * 3, 740 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: page));
  await t.pump();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    final s = AppState.i;
    s.categories = [
      for (final (i, (code, icon, color)) in builtinCategories.indexed) Category(id: i + 1, code: code, name: '', icon: icon, color: color),
      const Category(id: 9, name: 'Coffee', icon: '☕', color: 0xFFEA8A00),
    ];
    s.budgetCents = 150000;
    s.currency = '€';
    final now = DateTime.now();
    s.month = [
      Expense(id: 1, cents: 51230, store: 'MERCADONA, S.A.', date: now, categoryId: 1),
      Expense(id: 2, cents: 28600, store: 'Zara', date: now, categoryId: 6),
      Expense(id: 3, cents: 43210, store: 'Repsol', date: now, categoryId: 2),
    ];
  });

  testWidgets('Home: month total, % ring, % per category, no overflow', (t) async {
    await phone(t, const HomeScreen());
    expect(t.takeException(), isNull);
    expect(find.text('82%'), findsOneWidget); // 1.230,40 of 1.500
    expect(find.text('34%'), findsOneWidget); // Groceries 512,30 of 1.500
  });

  // mockup v5 (owner 2026-12-16): the header must SAY the budget, with Already spent / Remaining
  testWidgets('Home header: the budget is written, Already spent and Remaining', (t) async {
    await phone(t, const HomeScreen());
    expect(t.takeException(), isNull);
    expect(find.textContaining('Budget of'), findsOneWidget);
    expect(find.textContaining('1,500'), findsOneWidget); // the budget itself
    expect(find.text('Already spent'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('€269.60'), findsOneWidget); // 1.500 - 1.230,40 left
  });

  // the scan part: its own card, and it says where the purchase goes
  testWidgets('Home: the "Add a purchase" card with the scan box', (t) async {
    await phone(t, const HomeScreen());
    expect(t.takeException(), isNull);
    expect(find.text('Add a purchase'), findsOneWidget);
    expect(find.text('Scan your receipt'), findsOneWidget);
    expect(find.textContaining('goes to'), findsOneWidget);
  });

  // the home keeps only the last 4 purchases, the rest is on the Report screen
  testWidgets('Home: only the last 4 purchases + the line to the Report', (t) async {
    final s = AppState.i;
    final kept = s.month;
    addTearDown(() => s.month = kept);
    final now = DateTime.now();
    s.month = [for (var i = 0; i < 6; i++) Expense(id: 100 + i, cents: 1000 + i, store: 'Shop ', date: now, categoryId: 1)];
    await phone(t, const HomeScreen());
    expect(t.takeException(), isNull);
    await t.drag(find.byType(ListView), const Offset(0, -600)); // the purchases are at the bottom of the page
    await t.pump();
    expect(find.byType(ExpenseTile), findsNWidgets(4));
    expect(find.textContaining('See the 6 purchases of'), findsOneWidget);
  });

  testWidgets('New expense: compact, Save visible without scrolling, 9 categories', (t) async {
    await phone(t, const ExpenseFormScreen(scan: ReceiptResult(total: 3.30, sure: true, store: 'MERCADONA, S.A.'), photo: null));
    expect(t.takeException(), isNull);
    final save = find.text('Save expense');
    expect(save, findsOneWidget);
    expect(t.getRect(save).bottom, lessThan(740)); // on screen
    expect(find.text('Coffee'), findsOneWidget);
    // the last category tile is visible too (no scroll needed on a normal phone)
    expect(t.getRect(find.text('Coffee')).bottom, lessThan(t.getRect(save).top));
  });

  testWidgets('Home without a budget: month total + Set your monthly budget, no overflow', (t) async {
    AppState.i.budgetCents = 0;
    addTearDown(() => AppState.i.budgetCents = 150000);
    await phone(t, const HomeScreen());
    expect(t.takeException(), isNull);
    expect(find.text('Set your monthly budget'), findsOneWidget);
    expect(find.textContaining('to today'), findsOneWidget);
  });
}
