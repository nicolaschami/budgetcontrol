// The app's memory while it runs: the settings (budget, warn %, currency...), the categories and the expenses of the
// current budget month. Every screen listens to it (ListenableBuilder) and is redrawn when it changes.
// Settings are kept with shared_preferences (= a small key/value file on the phone, like app.config user settings).
// C# comparison: a singleton service with INotifyPropertyChanged.
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart' as l10n;
import '../services/notify.dart';
import 'db.dart';

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState i = AppState._();

  late SharedPreferences _p;

  // ---- settings (default values for a new user)
  int budgetCents = 0; // 0 = not set yet -> the home screen asks for it
  int warnPct = 80;
  int monthStartDay = 1; // 1-28 (salary day for some people)
  String currency = '€';
  bool notifications = true;
  int keepPhotosMonths = 12; // 0 = never keep, -1 = always
  String language = ''; // '' = the phone's language

  List<Category> categories = [];
  List<Expense> month = []; // expenses of the current budget month, newest first

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    budgetCents = _p.getInt('budget') ?? 0;
    warnPct = _p.getInt('warnPct') ?? 80;
    monthStartDay = _p.getInt('startDay') ?? 1;
    currency = _p.getString('currency') ?? _defaultCurrency();
    notifications = _p.getBool('notifications') ?? true;
    keepPhotosMonths = _p.getInt('keepPhotos') ?? 12;
    language = _p.getString('language') ?? '';
    _applyLanguage();
    await reload();
  }

  Future<void> reload() async {
    categories = await Db.categories();
    final (from, to) = period();
    month = await Db.expenses(from, to);
    notifyListeners();
  }

  // ---- the budget month: from monthStartDay to the day before it next month
  (DateTime, DateTime) period([DateTime? now]) {
    final n = now ?? DateTime.now();
    var start = DateTime(n.year, n.month, monthStartDay);
    if (n.isBefore(start)) start = DateTime(n.year, n.month - 1, monthStartDay);
    return (start, DateTime(start.year, start.month + 1, monthStartDay));
  }

  int get spentCents => month.fold(0, (s, e) => s + e.cents);
  int get daysLeft => period().$2.difference(DateTime.now()).inDays + 1;
  double get usedPct => budgetCents == 0 ? 0 : spentCents * 100 / budgetCents;

  /// spent per category, biggest first: the current month (home) or any other month (Report)
  List<(Category, int)> byCategory([List<Expense>? list]) {
    final sums = <int, int>{};
    for (final e in list ?? month) {
      sums[e.categoryId] = (sums[e.categoryId] ?? 0) + e.cents;
    }
    final rows = [for (final c in categories) if (sums[c.id] != null) (c, sums[c.id]!)];
    rows.sort((a, b) => b.$2.compareTo(a.$2));
    return rows;
  }

  /// REPORT (mockup v5): the budget months that HAVE purchases, newest first:
  /// (first day of the month, total spent, how many purchases). Everything is grouped here, in Dart,
  /// because a "budget month" can start on day 20 and SQL would not know that rule.
  Future<List<(DateTime, int, int)>> monthsWithPurchases() async {
    final sums = <DateTime, int>{};
    final counts = <DateTime, int>{};
    for (final (date, cents) in await Db.datesAndAmounts()) {
      final start = period(date).$1;
      sums[start] = (sums[start] ?? 0) + cents;
      counts[start] = (counts[start] ?? 0) + 1;
    }
    final keys = sums.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final k in keys) (k, sums[k]!, counts[k]!)];
  }

  /// "November 2026" (a budget month is named after the month it starts in)
  String monthName(DateTime start) => DateFormat.yMMMM(l10n.localeOf[l10n.lang]).format(start);

  /// "Nov 1 – Nov 30" (the last day of the period, not the first day of the next one)
  String dayRange(DateTime from, DateTime to) {
    final f = DateFormat.MMMd(l10n.localeOf[l10n.lang]);
    return '${f.format(from)} – ${f.format(to.subtract(const Duration(days: 1)))}';
  }

  /// new order after a drag: shown at once, then saved
  Future<void> setCategoryOrder(List<Category> list) async {
    categories = list;
    notifyListeners();
    await Db.reorderCategories([for (final c in list) c.id]);
  }

  Category categoryOf(int id) => categories.firstWhere((c) => c.id == id, orElse: () => categories.last);
  String catName(Category c) => c.name.isNotEmpty || !c.builtin ? c.name : l10n.tr(c.code!);

  /// % of the BUDGET (owner 2026-12-15); no budget yet -> % of what was spent this month
  int pctOf(int cents) {
    final base = budgetCents > 0 ? budgetCents : spentCents;
    return base == 0 ? 0 : (cents * 100 / base).round();
  }

  // ---- money text: 1240.5 -> "1.240,50 €" (es/fr) or "€1,240.50" (en)
  String money(int cents, {bool decimals = true}) => NumberFormat.currency(
        locale: l10n.localeOf[l10n.lang], symbol: currency, decimalDigits: decimals ? 2 : 0,
      ).format(cents / 100);

  String dateText(DateTime d) {
    final today = DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final t0 = DateTime(today.year, today.month, today.day);
    if (day == t0) return l10n.tr('today');
    if (day == t0.subtract(const Duration(days: 1))) return l10n.tr('yesterday');
    return DateFormat.MMMd(l10n.localeOf[l10n.lang]).format(d);
  }

  // ---- saving an expense: database, then the warning notification when a level is crossed
  Future<void> saveExpense(Expense e) async {
    final before = usedPct;
    await Db.saveExpense(e);
    await reload();
    await _maybeNotify(before, usedPct);
  }

  Future<void> deleteExpense(Expense e) async {
    await Db.deleteExpense(e.id!);
    await reload();
  }

  /// one notification when the month passes the warn % and one when it passes 100 % (not again the same month)
  Future<void> _maybeNotify(double before, double after) async {
    if (!notifications || budgetCents == 0) return;
    final key = 'notified-${DateFormat('yyyyMMdd').format(period().$1)}';
    final done = _p.getInt(key) ?? 0; // 0 none, 1 near, 2 over
    final m = DateFormat.MMMM(l10n.localeOf[l10n.lang]).format(DateTime.now());
    if (after >= 100 && done < 2 && before < 100) {
      await Notify.show(l10n.tr('nTitleOver'), l10n.tr('nTextOver', {'a': money(spentCents - budgetCents), 'm': m}));
      await _p.setInt(key, 2);
    } else if (after >= warnPct && after < 100 && done < 1 && before < warnPct) {
      await Notify.show(l10n.tr('nTitleNear'), l10n.tr('nTextNear', {'p': after.floor(), 'm': m}));
      await _p.setInt(key, 1);
    }
  }

  // ---- settings writes
  Future<void> setBudget({required int cents, required int warn, required int startDay, required String cur, required bool notif}) async {
    budgetCents = cents;
    warnPct = warn;
    monthStartDay = startDay.clamp(1, 28);
    currency = cur;
    notifications = notif;
    await _p.setInt('budget', cents);
    await _p.setInt('warnPct', warn);
    await _p.setInt('startDay', monthStartDay);
    await _p.setString('currency', cur);
    await _p.setBool('notifications', notif);
    if (notif) await Notify.askPermission();
    await reload();
  }

  Future<void> setKeepPhotos(int months) async {
    keepPhotosMonths = months;
    await _p.setInt('keepPhotos', months);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    language = code;
    await _p.setString('language', code);
    _applyLanguage();
    notifyListeners();
  }

  void _applyLanguage() {
    final phone = ui.PlatformDispatcher.instance.locale.languageCode;
    l10n.lang = language.isNotEmpty ? language : (l10n.languages.contains(phone) ? phone : 'en');
  }

  String _defaultCurrency() {
    final loc = ui.PlatformDispatcher.instance.locale;
    try {
      return NumberFormat.simpleCurrency(locale: loc.toString()).currencySymbol;
    } catch (_) {
      return '€';
    }
  }
}
