import 'package:flutter_test/flutter_test.dart';
import 'package:dapur_luna/utils/currency_formatter.dart';

void main() {
  group('Aturan Bisnis DP & Sisa Pembayaran', () {
    test('DP 50% pembagian bulat', () {
      final total = 100000;
      final dp = CurrencyFormatter.hitungDp(total, 50);
      final sisa = CurrencyFormatter.hitungSisa(total, dp);

      expect(dp, 50000);
      expect(sisa, 50000);
      expect(dp + sisa, total);
    });

    test('DP 50% dengan pembulatan ke atas (ceil)', () {
      final total = 100001;
      final dp = CurrencyFormatter.hitungDp(total, 50);
      final sisa = CurrencyFormatter.hitungSisa(total, dp);

      // 100001 * 0.5 = 50000.5 -> ceil -> 50001
      expect(dp, 50001);
      expect(sisa, 50000);
      expect(dp + sisa, total);
    });

    test('Format rupiah', () {
      expect(CurrencyFormatter.format(150000), contains('150.000'));
    });
  });
}

