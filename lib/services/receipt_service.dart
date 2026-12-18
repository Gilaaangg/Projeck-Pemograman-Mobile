import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/enums.dart';
import '../models/order_model.dart';

/// Service untuk generate & share PDF struk pesanan Dapur Luna
class ReceiptService {
  static const PdfColor _brandColor = PdfColor.fromInt(0xFFB8793A);
  static const String _namaToko = 'DAPUR LUNA';
  static const String _tagline = 'Roti & Kue Artisan Natar';
  static const String _alamat = 'Jl. Raya Natar, Lampung Selatan';
  static const String _telepon = '0812-3456-7890';

  /// Format rupiah manual (tanpa locale agar tetap stabil di PDF)
  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  /// Format tanggal ke format Indonesia
  String _formatTanggal(DateTime? dt) {
    if (dt == null) return '-';
    try {
      return DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return DateFormat('dd-MM-yyyy HH:mm').format(dt);
    }
  }

  /// Label status pembayaran
  String _labelStatusBayar(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.belumBayar:
        return 'Belum Bayar';
      case PaymentStatus.dpDibayar:
        return 'DP Dibayar';
      case PaymentStatus.lunas:
        return 'Lunas';
      case PaymentStatus.gagal:
        return 'Gagal';
      case PaymentStatus.kadaluarsa:
        return 'Kadaluarsa';
    }
  }

  /// Generate PDF bytes dari data pesanan
  Future<Uint8List> generatePdf(OrderModel order) async {
    final pdf = pw.Document();

    final items = order.items ?? [];

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // ─── Header ───
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      decoration: pw.BoxDecoration(
                        color: _brandColor,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        _namaToko,
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _tagline,
                      style: const pw.TextStyle(fontSize: 10),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.Text(
                      _alamat,
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey700),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.Text(
                      'Telp: $_telepon',
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey700),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 8),
              _buildDivider(),
              pw.SizedBox(height: 6),

              // ─── Info Pesanan ───
              _buildRow('No. Pesanan', order.nomorPesanan, bold: true),
              _buildRow(
                  'Tanggal/Jam', _formatTanggal(order.createdAt)),
              _buildRow(
                'Jenis Pesanan',
                order.jenisPesanan == OrderType.preOrder
                    ? 'Pre-Order'
                    : 'Langsung',
              ),
              _buildRow(
                'Metode',
                order.metodePengambilan == DeliveryMethod.diantar
                    ? 'Diantar'
                    : 'Ambil di Toko',
              ),
              if (order.metodePengambilan == DeliveryMethod.diantar &&
                  order.alamatPengiriman != null)
                _buildRow('Alamat', order.alamatPengiriman!),
              if (order.catatan != null && order.catatan!.isNotEmpty)
                _buildRow('Catatan', order.catatan!),

              pw.SizedBox(height: 6),
              _buildDivider(),
              pw.SizedBox(height: 6),

              // ─── Daftar Item ───
              pw.Text(
                'Item Pesanan',
                style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 11),
              ),
              pw.SizedBox(height: 4),
              if (items.isNotEmpty)
                ...items.map((item) => pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: pw.Row(
                        mainAxisAlignment:
                            pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              item.namaProduk,
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ),
                          pw.Text(
                            '${item.jumlah}x ${_formatRupiah(item.hargaSatuan)}',
                            style: const pw.TextStyle(
                                fontSize: 9, color: PdfColors.grey700),
                          ),
                          pw.SizedBox(width: 6),
                          pw.Text(
                            _formatRupiah(item.subtotal),
                            style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold),
                          ),
                        ],
                      ),
                    ))
              else
                pw.Text(
                  '(Tidak ada item)',
                  style: const pw.TextStyle(
                      fontSize: 9, color: PdfColors.grey600),
                ),

              pw.SizedBox(height: 6),
              _buildDivider(),
              pw.SizedBox(height: 6),

              // ─── Total & DP ───
              _buildRow(
                'TOTAL',
                _formatRupiah(order.totalHarga),
                bold: true,
                fontSize: 12,
              ),

              if (order.jenisPesanan == OrderType.preOrder) ...[
                pw.SizedBox(height: 4),
                _buildRow(
                  'DP (${order.dpPersen}%)',
                  _formatRupiah(order.jumlahDp ?? 0),
                ),
                _buildRow(
                  'Sisa Pembayaran',
                  _formatRupiah(order.sisaPembayaran ?? 0),
                ),
              ],

              pw.SizedBox(height: 6),
              _buildDivider(),
              pw.SizedBox(height: 6),

              // ─── Status Pembayaran ───
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Status Bayar:',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: pw.BoxDecoration(
                      color: _statusColor(order.statusPembayaran),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      _labelStatusBayar(order.statusPembayaran),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ),
                ],
              ),

              // Tanggal bayar (jika sudah ada pembayaran)
              if (order.dpPaidAt != null) ...[
                pw.SizedBox(height: 2),
                _buildRow('Tgl DP Dibayar', _formatTanggal(order.dpPaidAt)),
              ],
              if (order.paidAt != null) ...[
                pw.SizedBox(height: 2),
                _buildRow('Tgl Lunas', _formatTanggal(order.paidAt)),
              ],

              pw.SizedBox(height: 10),
              _buildDivider(),
              pw.SizedBox(height: 8),

              // ─── Footer ───
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Terima kasih telah memesan di Dapur Luna!',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: _brandColor,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Simpan struk ini sebagai bukti pembayaran.',
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey600),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Generate PDF lalu share via sistem share sheet
  Future<void> shareReceipt(OrderModel order, BuildContext context) async {
    try {
      final bytes = await generatePdf(order);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'struk-${order.nomorPesanan}.pdf',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat struk: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Generate PDF lalu tampilkan dialog print
  Future<void> printReceipt(OrderModel order, BuildContext context) async {
    try {
      final bytes = await generatePdf(order);
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Struk ${order.nomorPesanan}',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mencetak struk: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ─── Helper widgets ───

  pw.Widget _buildDivider() {
    return pw.Divider(
      color: PdfColors.grey400,
      thickness: 0.5,
    );
  }

  pw.Widget _buildRow(
    String label,
    String value, {
    bool bold = false,
    double fontSize = 10,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              color: PdfColors.grey700,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  PdfColor _statusColor(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.lunas:
        return PdfColors.green700;
      case PaymentStatus.dpDibayar:
        return PdfColors.orange700;
      case PaymentStatus.belumBayar:
        return PdfColors.red700;
      case PaymentStatus.gagal:
        return PdfColors.red900;
      case PaymentStatus.kadaluarsa:
        return PdfColors.grey700;
    }
  }
}
