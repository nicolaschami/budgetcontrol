// Tests of the TOTAL finder with real-looking receipts (English, Spanish, French, US). Run: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:budget_controle/logic/receipt_parser.dart';

List<String> rows(String s) => s.trim().split('\n').map((l) => l.trim()).toList();
final today = DateTime(2026, 12, 13);

void main() {
  test('amounts in all formats', () {
    expect(amountsIn('TOTAL 47.85'), [47.85]);
    expect(amountsIn('TOTAL 47,85 €'), [47.85]);
    expect(amountsIn('Total 1,240.50'), [1240.50]);
    expect(amountsIn('Total 1.240,50'), [1240.50]);
    expect(amountsIn('Total 1 240,50 EUR'), [1240.50]);
    expect(amountsIn('3 x 2.10 6.30'), [2.10, 6.30]);
    expect(amountsIn('Phone 600123456'), isEmpty);
  });

  test('English supermarket: subtotal, tax, total, card, change', () {
    final r = parseReceipt(rows('''
      FRESHMART
      Av. Central 12
      13/12/2026 18:42
      Milk 1L 1.20
      Chicken 12.90
      SUBTOTAL 43.50
      TAX 4.35
      TOTAL 47.85
      CASH 50.00
      CHANGE 2.15
    '''), today: today);
    expect(r.total, 47.85);
    expect(r.sure, true);
    expect(r.store, 'FRESHMART');
    expect(r.date, DateTime(2026, 12, 13));
  });

  test('Spanish: TOTAL A PAGAR wins over IMPORTE, base imponible / IVA ignored', () {
    final r = parseReceipt(rows('''
      MERCADONA S.A.
      C/ Mayor 5, Madrid
      FACTURA SIMPLIFICADA
      12-12-2026 10:05
      PAN 1,20
      ACEITE 8,45
      BASE IMPONIBLE 30,12
      IVA 10% 3,01
      TOTAL A PAGAR 33,13
      EFECTIVO 40,00
      CAMBIO 6,87
    '''), today: today);
    expect(r.total, 33.13);
    expect(r.store, 'MERCADONA S.A.');
    expect(r.date, DateTime(2026, 12, 12));
  });

  test('French: label and amount split on 2 rows, TVA ignored', () {
    final r = parseReceipt(rows('''
      CARREFOUR MARKET
      Ticket de caisse
      11.12.2026
      Sous-total 21,40
      TVA 5,5% 1,18
      TOTAL TTC
      22,58 €
    '''), today: today);
    expect(r.total, 22.58);
    expect(r.date, DateTime(2026, 12, 11));
  });

  test('US receipt mm/dd/yyyy, thousands, grand total', () {
    final r = parseReceipt(rows('''
      BEST ELECTRONICS
      12/10/2026
      TV 55" 1,199.00
      Subtotal 1,199.00
      Sales tax 98.92
      GRAND TOTAL 1,297.92
    '''), today: today);
    expect(r.total, 1297.92);
    expect(r.date, DateTime(2026, 10, 12)); // ambiguous 12/10 read as day/month (international default)
  });

  test('no TOTAL word: the biggest amount, not sure', () {
    final r = parseReceipt(rows('''
      Corner Cafe
      Coffee 2.50
      Croissant 1.80
      4.30
    '''), today: today);
    expect(r.total, 4.30);
    expect(r.sure, false);
  });

  test('future or very old date is ignored', () {
    expect(parseReceipt(rows('SHOP\n25/12/2026\nTOTAL 5.00'), today: today).date, isNull);
    expect(parseReceipt(rows('SHOP\n01/01/2020\nTOTAL 5.00'), today: today).date, isNull);
  });

  test('nothing readable', () {
    final r = parseReceipt(rows('hello\nworld'), today: today);
    expect(r.total, isNull);
    expect(r.sure, false);
  });
}
