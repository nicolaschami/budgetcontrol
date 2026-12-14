// Finds the TOTAL, the store and the date in the text read from a receipt (mockup v2, screen 2-3).
//
// The phone's text reader (ML Kit) gives us the receipt as lines of text, rebuilt as the real rows of the
// paper (see services/ocr.dart). Receipts are all different ("TOTAL", "Grand total", "TOTAL A PAGAR",
// "NET À PAYER"...), so the rules are:
//   1. the amount on a row that has a TOTAL word (or a payment word: card, tarjeta, carte...), never on a "subtotal" /
//      "tax" / "change" row
//   2. the REAL total is printed several times (TOTAL, card payment, "Importe", "3.30 EUR"): an amount seen on 2 rows
//      or more beats one seen once (owner's Mercadona ticket 2026-12-14: the tax table also has a "TOTAL 3,02 0,28" row)
//   3. no TOTAL / payment word -> the amount printed most often (then the biggest), marked "not sure"
//      (owner: "not always total")
// The user ALWAYS sees the amount before saving and can correct it with one tap.
// Plain Dart, no phone needed: tested in test/receipt_parser_test.dart.
// C# comparison: a static helper class with pure functions + its unit tests.

class ReceiptResult {
  final double? total; // null = no amount at all on the receipt
  final bool sure; // false = guessed, the screen highlights "check the amount"
  final String? store;
  final DateTime? date;
  final List<String> rows; // what the phone read (screen "What the phone read", to fix the rules)
  const ReceiptResult({this.total, this.sure = false, this.store, this.date, this.rows = const []});
}

// TOTAL words, best first (lower case, without accents). English / Spanish / French.
const List<String> _totalWords = [
  'grand total', 'total ttc', 'total a pagar', 'total a payer', 'net a payer', 'importe total', 'total importe',
  'amount due', 'total due', 'balance due', 'total to pay', 'montant total', 'total eur', 'total',
  'importe a pagar', 'total compra', 'total venta', 'suma', 'a cobrar', 'net a regler',
  'importe', 'montant', 'a pagar', 'a payer', 'to pay', 'amount', 'balance', 'sum',
  // payment rows: the amount paid by card = the total (cash rows are NOT used: cash given can be more)
  'tarjeta', 'tarjeta bancaria', 'card', 'credit card', 'debit', 'carte', 'carte bancaire', 'cb', 'visa', 'mastercard',
  'maestro', 'amex', 'pagado', 'paid', 'paye', 'cobrado',
];
// rows that are NOT the total even if they contain "total" (subtotal, taxes, cash given, change...)
const List<String> _notTotalWords = [
  'subtotal', 'sub total', 'sub-total', 'sous-total', 'sous total', 'base imponible', 'base', 'iva', 'tva', 'vat',
  'tax', 'impuesto', 'cambio', 'change', 'rendu', 'a rendre', 'efectivo', 'entregado', 'cash', 'especes',
  'tendered', 'descuento', 'discount', 'remise', 'ahorro', 'saving', 'points', 'puntos', 'items', 'articulos', 'articles', 'cuota', 'exchange', 'rate', 'cambio de divisa',
];

// an amount always has 2 decimals on a receipt: 47.85 / 47,85 / 1,240.50 / 1.240,50 / 1 240,50
// (not a percentage: "1.90%")
final RegExp _amount = RegExp(r'(?<![\d.,])(\d{1,3}(?:[ .,]\d{3})+|\d+)[.,](\d{2})(?![\d])(?!\s?%)');
// the reader sometimes takes a 0 for the letter O in big thin digits: "3,3O" -> "3,30"
final RegExp _letterO = RegExp(r'(?<=\d[.,]\d?)[Oo]|(?<=\d)[Oo](?=[.,]\d)');

/// all the amounts written on one row, in order
List<double> amountsIn(String row) {
  final out = <double>[];
  for (final m in _amount.allMatches(row.replaceAll(_letterO, '0'))) {
    final whole = m.group(1)!.replaceAll(RegExp(r'[ .,]'), ''); // thousands separators away
    final v = double.tryParse('$whole.${m.group(2)}');
    if (v != null) out.add(v);
  }
  return out;
}

String _plain(String s) {
  const from = 'áàâäãéèêëíìîïóòôöõúùûüñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final low = s.toLowerCase();
  final b = StringBuffer();
  for (final ch in low.split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

bool _hasWord(String plainRow, String word) =>
    RegExp('(^|[^a-z])${RegExp.escape(word)}([^a-z]|\$)').hasMatch(plainRow);

/// the receipt's total (+ store + date) from its rows of text
ReceiptResult parseReceipt(List<String> rows, {DateTime? today}) {
  final now = today ?? DateTime.now();

  // how many rows show each amount (the real total is usually printed 2-5 times)
  final seen = <double, int>{};
  for (final r in rows) {
    for (final v in amountsIn(r).toSet()) {
      seen[v] = (seen[v] ?? 0) + 1;
    }
  }
  int times(double v) => seen[v] ?? 0;

  // 1. candidates = amounts on a TOTAL / payment row
  final candidates = <(double, int)>[]; // (amount, rank of its word)
  for (var i = 0; i < rows.length; i++) {
    final p = _plain(rows[i]);
    if (_notTotalWords.any((w) => _hasWord(p, w))) continue;
    final rank = _totalWords.indexWhere((w) => _hasWord(p, w));
    if (rank < 0) continue;
    // the amount on the same row, else on the next row (the reader sometimes splits label and amount)
    var values = amountsIn(rows[i]);
    if (values.isEmpty && i + 1 < rows.length) values = amountsIn(rows[i + 1]);
    if (values.isEmpty) continue;
    candidates.add((values.last, rank)); // "TOTAL 3 items 47.85" -> the last amount of the row
  }
  if (candidates.isNotEmpty) {
    // 2. seen on 2+ rows first, then the best word, then the bigger amount
    candidates.sort((a, b) {
      final ra = times(a.$1) >= 2 ? 0 : 1, rb = times(b.$1) >= 2 ? 0 : 1;
      if (ra != rb) return ra - rb;
      if (a.$2 != b.$2) return a.$2 - b.$2;
      return b.$1.compareTo(a.$1);
    });
    return ReceiptResult(total: candidates.first.$1, sure: true, store: _store(rows), date: _date(rows, now), rows: rows);
  }

  // 3. no TOTAL word: the amount printed most often, then the biggest (not on change / tax / foreign currency rows)
  final usable = <double>[
    for (final r in rows)
      if (!_notTotalWords.any((w) => _hasWord(_plain(r), w))) ...amountsIn(r),
  ];
  double? best;
  for (final v in usable) {
    if (best == null || times(v) > times(best) || (times(v) == times(best) && v > best)) best = v;
  }
  return ReceiptResult(total: best, sure: false, store: _store(rows), date: _date(rows, now), rows: rows);
}

// the store = the first row near the top with real letters (not a date, not a number, not "receipt")
// A row with a company ending (S.A., S.L., SARL, Ltd...) wins: text showing through from the back of the paper can come
// first (owner's Mercadona ticket: "LATIGID TEKCIT ANODACREM" = "MERCADONA TICKET DIGITAL" read backwards).
final RegExp _company = RegExp(r'(^|[^a-z])(s\.?\s?a\.?|s\.?\s?l\.?|s\.?\s?a\.?\s?s\.?|sarl|sas|ltd|limited|inc|llc|gmbh|plc)\s*\.?\s*$');

String? _store(List<String> rows) {
  for (final r in rows.take(8)) {
    final t = r.trim();
    if (_company.hasMatch(_plain(t)) && RegExp(r'[A-Za-z]{3}').hasMatch(t)) return t.length > 40 ? t.substring(0, 40) : t;
  }
  for (final r in rows.take(6)) {
    final t = r.trim();
    final letters = RegExp(r'[A-Za-zÀ-ÿ]').allMatches(t).length;
    if (letters < 3 || amountsIn(t).isNotEmpty || RegExp(r'\d{1,2}[/.-]\d{1,2}[/.-]\d{2,4}').hasMatch(t)) continue;
    final p = _plain(t);
    if (['ticket', 'receipt', 'factura', 'facture', 'recibo', 'welcome', 'bienvenue', 'bienvenido'].any(p.contains)) continue;
    return t.length > 40 ? t.substring(0, 40) : t;
  }
  return null;
}

// the date: dd/mm/yyyy, dd-mm-yy, dd.mm.yyyy or yyyy-mm-dd; kept only if it is not in the future and not older than
// a year (else the screen uses today)
DateTime? _date(List<String> rows, DateTime now) {
  final dmy = RegExp(r'(?<!\d)(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})(?!\d)');
  final ymd = RegExp(r'(?<!\d)(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)');
  for (final r in rows) {
    DateTime? d;
    final a = ymd.firstMatch(r);
    if (a != null) {
      d = _make(int.parse(a.group(1)!), int.parse(a.group(2)!), int.parse(a.group(3)!));
    } else {
      final b = dmy.firstMatch(r);
      if (b != null) {
        var y = int.parse(b.group(3)!);
        if (y < 100) y += 2000;
        var day = int.parse(b.group(1)!), month = int.parse(b.group(2)!);
        if (month > 12 && day <= 12) { final t = day; day = month; month = t; } // a US receipt: mm/dd/yyyy
        d = _make(y, month, day);
      }
    }
    if (d != null && !d.isAfter(now) && now.difference(d).inDays <= 366) return d;
  }
  return null;
}

DateTime? _make(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final x = DateTime(y, m, d);
  return x.month == m ? x : null; // 31/02 -> refused
}
