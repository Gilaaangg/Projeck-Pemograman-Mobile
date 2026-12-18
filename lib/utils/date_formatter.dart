import 'package:intl/intl.dart';

/// Utility untuk format tanggal dan waktu
class DateFormatter {
  DateFormatter._();

  /// Format tanggal: "12 Nov 2026"
  static String formatDate(DateTime date) {
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  /// Format tanggal lengkap: "Rabu, 12 November 2026"
  static String formatDateFull(DateTime date) {
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
  }

  /// Format waktu: "14:30"
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm', 'id_ID').format(date);
  }

  /// Format tanggal + waktu: "12 Nov 2026, 14:30"
  static String formatDateTime(DateTime date) {
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(date);
  }

  /// Format relatif: "Baru saja", "5 menit lalu", "2 jam lalu", dst.
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';

    return formatDate(date);
  }
}

