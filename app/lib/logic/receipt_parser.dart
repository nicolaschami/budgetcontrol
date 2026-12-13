// Finds the TOTAL, the store and the date in the text read from a receipt (mockup v2, screen 2-3).
//
// The phone's text reader (ML Kit) gives us the receipt as lines of text, rebuilt as the real rows of the
// paper (see services/ocr.dart). Receipts are all different ("TOTAL", "Grand total", "TOTAL A PAGAR",
// "NET À PAYER"...), so the rules are:
//   1. the amount on a row that has a TOTAL word (best words first), never on a "subtotal" / "tax" / "change" row
//   2. nothing found -> the biggest amount of the receipt (marked "not sure", the screen asks to check it)
// The user ALWAYS sees the amount before saving and can correct it with one tap.
// Plain Dart, no phone needed: tested in test/receipt_parser_test.dart.
// C# comparison: a static helper class with pure functions + its unit tests.

class ReceiptResult {
  final double? total; // null = no amount at all on the receipt
  final bool sure; // false = guessed (the biggest amount), the screen highlights "check the amount"
  final String? store;
  final DateTime? date;
  const ReceiptResult({this.total, this.sure = false, this.store, this.date});
}

// TOTAL words, best first (lower case, without accents). English / Spanish / French.
const List<String> _totalWords = [
  'grand total', 'total ttc', 'total a pagar', 'total a payer', 'net a payer', 'importe total', 'total importe',
  'amount due', 'total due', 'balance due', 'total to pay', 'montant total', 'total eur', 'total',
  'importe', 'montant', 'a pagar', 'a payer', 'to pay', 'amount',
];
// rows that are NOT the total even if they contain "total" (subtotal, taxes, cash given, change...)
const List<String> _notTotalWords = [
  'subtotal', 'sub total', 'sub-total', 'sous-total', 'sous total', 'base imponible', 'base', 'iva', 'tva', 'vat',
  'tax', 'impuesto', 'cambio', 'change', 'rendu', 'a rendre', 'efectivo', 'entregado', 'cash', 'especes',
  'tendered', 'descuento', 'discount', 'remise', 'ahorro', 'saving', 'points', 'puntos', 'items', 'articulos', 'articles',
];

// an amount always has 2 decimals on a receipt: 47.85 / 47,85 / 1,240.50 / 1.240,50 / 1 240,50
final RegExp _amount = RegExp(r'(?<![\d.,])(\d{1,3}(?:[ .,]\d{3})+|\d+)[.,](\d{2})(?![\d])');

/// all the amounts written on one row, in order
List<double> amountsIn(String row) {
  final out = <double>[];
  for (final m in _amount.allMatches(row)) {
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
  double? best;
  int bestRank = 1 << 30;

  for (var i = 0; i < rows.length; i++) {
    final p = _plain(rows[i]);
    if (_notTotalWords.any((w) => _hasWord(p, w))) continue;
    final rank = _totalWords.indexWhere((w) => _hasWord(p, w));
    if (rank < 0) continue;
    // the amount on the same row, else on the next row (the reader sometimes splits label and amount)
    var values = amountsIn(rows[i]);
    if (values.isEmpty && i + 1 < rows.length) values = amountsIn(rows[i + 1]);
    if (values.isEmpty) continue;
    final v = values.last; // "TOTAL 3 items 47.85" -> the last amount of the row
    // the best word wins; same word -> the bigger amount (a "TOTAL" line can appear twice)
    if (rank < bestRank || (rank == bestRank && v > (best ?? 0))) {
      best = v;
      bestRank = rank;
    }
  }

  var sure = best != null;
  if (best == null) {
    // no TOTAL word: the biggest amount of the receipt (not sure: the screen asks to check it)
    final all = rows.expand(amountsIn).toList();
    if (all.isNotEmpty) best = all.reduce((a, b) => a > b ? a : b);
  }
  return ReceiptResult(total: best, sure: sure && best != null, store: _store(rows), date: _date(rows, now));
}

// the store = the first row near the top with real letters (not a date, not a number, not "receipt")
String? _store(List<String> rows) {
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
