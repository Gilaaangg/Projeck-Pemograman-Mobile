import 'package:intl/intl.dart';

/// Utility untuk format mata uang Rupiah
class CurrencyFormatter {
  CurrencyFormatter._();

  static final _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  /// Format angka ke Rupiah: 150000 → "Rp150.000"
  static String format(int amount) {
    return _formatter.format(amount);
  }

  /// Format angka ke Rupiah tanpa simbol: 150000 → "150.000"
  static String formatNoSymbol(int amount) {
    return NumberFormat('#,###', 'id_ID').format(amount);
  }

  /// Hitung DP (ceil) sesuai aturan bisnis:
  /// jumlah_dp = ceil(total * dp_persen / 100)
  static int hitungDp(int total, int dpPersen) {
    return (total * dpPersen / 100).ceil();
  }

  /// Hitung sisa pembayaran:
  /// sisa = total - jumlah_dp
  static int hitungSisa(int total, int jumlahDp) {
    return total - jumlahDp;
  }
}

