import 'package:flutter/material.dart';

/// Palet warna resmi Dapur Luna
/// Sesuai dokumen spesifikasi sistem v3.0
class AppColors {
  AppColors._();

  // ─── Warna Utama (Brand) ───
  static const Color brand = Color(0xFFB8793A);
  static const Color brandLight = Color(0xFFD4A574);
  static const Color brandDark = Color(0xFF8B5E2F);

  // ─── Tombol ───
  static const Color button = Color(0xFF9A5F26);
  static const Color buttonPressed = Color(0xFF7A4B1E);
  static const Color buttonDisabled = Color(0xFFCBB89D);

  // ─── Latar Belakang ───
  static const Color background = Color(0xFFFFF8E7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFFFF3D6);
  static const Color cardBackground = Color(0xFFFFFFFF);

  // ─── Teks ───
  static const Color textPrimary = Color(0xFF3E2A1A);
  static const Color textSecondary = Color(0xFF7A6552);
  static const Color textHint = Color(0xFFB0A090);
  static const Color textOnBrand = Color(0xFFFFFFFF);
  static const Color textOnButton = Color(0xFFFFFFFF);

  // ─── Status Pesanan ───
  static const Color statusPending = Color(0xFFFFA726);       // Menunggu
  static const Color statusProcessing = Color(0xFF42A5F5);    // Diproses
  static const Color statusReady = Color(0xFF66BB6A);         // Siap Diambil
  static const Color statusCompleted = Color(0xFF4CAF50);     // Selesai
  static const Color statusCancelled = Color(0xFFEF5350);     // Dibatalkan

  // ─── Status Pembayaran ───
  static const Color paymentUnpaid = Color(0xFFFF7043);       // Belum Bayar
  static const Color paymentDp = Color(0xFFFFA726);           // DP Dibayar
  static const Color paymentPaid = Color(0xFF66BB6A);         // Lunas
  static const Color paymentFailed = Color(0xFFEF5350);       // Gagal
  static const Color paymentExpired = Color(0xFF9E9E9E);      // Kadaluarsa

  // ─── Umum ───
  static const Color divider = Color(0xFFE8DFD3);
  static const Color border = Color(0xFFD4C5B2);
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFF57C00);
  static const Color info = Color(0xFF1976D2);

  // ─── Shimmer ───
  static const Color shimmerBase = Color(0xFFE8DFD3);
  static const Color shimmerHighlight = Color(0xFFF5EFE5);

  // ─── Bottom Navigation ───
  static const Color navActive = Color(0xFFB8793A);
  static const Color navInactive = Color(0xFFB0A090);
}

