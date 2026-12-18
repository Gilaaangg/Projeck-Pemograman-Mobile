import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../services/order_service.dart';
import '../../services/midtrans_service.dart';
import '../../widgets/common/app_dialog.dart';

/// Halaman Pembayaran Midtrans Snap
/// Menampilkan WebView halaman pembayaran Snap (QRIS, GoPay, VA BCA)
class PaymentScreen extends StatefulWidget {
  final String snapUrl;
  final String orderId;
  /// midtrans_order_id yang dipakai saat buat transaksi (bukan snap token)
  /// Digunakan untuk verifikasi status ke Midtrans API setelah user selesai bayar
  final String? midtransOrderId;

  const PaymentScreen({
    super.key,
    required this.snapUrl,
    required this.orderId,
    this.midtransOrderId,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  void _initWebView() {
    try {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (url) {
              if (mounted) setState(() => _isLoading = true);
            },
            onPageFinished: (url) {
              if (mounted) setState(() => _isLoading = false);
              _checkPaymentRedirect(url);
            },
            onWebResourceError: (error) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                  _errorMessage = error.description;
                });
              }
            },
            onNavigationRequest: (request) {
              _checkPaymentRedirect(request.url);
              return NavigationDecision.navigate;
            },
          ),
        );

      if (widget.snapUrl.isNotEmpty) {
        _controller.loadRequest(Uri.parse(widget.snapUrl));
      }
    } catch (e) {
      _errorMessage = e.toString();
    }
  }

  /// Cek redirect callback dari Midtrans Snap
  void _checkPaymentRedirect(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('#/success') ||
        lower.contains('status_code=200') ||
        lower.contains('#finish') ||
        lower.contains('/finish')) {
      _handlePaymentFinished(isSuccess: true);
    } else if (lower.contains('#/error') || lower.contains('status_code=202')) {
      _handlePaymentFinished(isSuccess: false);
    }
  }

  Future<void> _handlePaymentFinished({required bool isSuccess}) async {
    if (!mounted) return;

    // Jika user klaim sudah bayar, verifikasi dulu ke Midtrans API
    if (isSuccess && widget.midtransOrderId != null && widget.midtransOrderId!.isNotEmpty) {
      // Tampilkan loading dialog selama cek
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(color: AppColors.brand),
              SizedBox(width: 16),
              Expanded(child: Text('Memverifikasi pembayaran ke Midtrans...')),
            ],
          ),
        ),
      );

      final midtransService = MidtransService();
      final txStatus = await midtransService.checkTransactionStatus(widget.midtransOrderId!);

      if (mounted) Navigator.of(context).pop(); // tutup loading dialog

      debugPrint('Midtrans tx status result: $txStatus');

      if (txStatus == 'settlement' || txStatus == 'capture') {
        // ✅ Pembayaran BENAR-BENAR sukses menurut Midtrans
        isSuccess = true;
      } else if (txStatus == 'pending') {
        // Belum selesai bayar
        if (mounted) {
          AppDialog.showSnackBar(
            context,
            message: 'Pembayaran masih pending. Selesaikan pembayaran di halaman Midtrans.',
            isError: true,
          );
        }
        return; // jangan update status, biarkan user lanjut bayar
      } else if (txStatus == 'not_found') {
        // Transaksi belum dimulai / salah order ID
        if (mounted) {
          AppDialog.showSnackBar(
            context,
            message: 'Transaksi belum ditemukan di Midtrans. Pastikan kamu sudah memilih metode bayar.',
            isError: true,
          );
        }
        return;
      } else {
        // cancel / expire / unknown — anggap gagal
        isSuccess = false;
      }
    }

    if (isSuccess) {
      try {
        final orderService = OrderService();
        final order = await orderService.getOrderWithItems(widget.orderId);
        if (order != null) {
          final isDP = order.isPreOrder && order.statusPembayaran == PaymentStatus.belumBayar;
          final targetPayment = isDP ? PaymentStatus.dpDibayar : PaymentStatus.lunas;
          await orderService.updatePaymentStatus(
            orderId: widget.orderId,
            newStatus: targetPayment,
          );
          await orderService.updateOrderStatus(
            orderId: widget.orderId,
            newStatus: OrderStatus.diproses,
          );
        }
      } catch (e) {
        debugPrint('Auto update status payment error: $e');
      }
    }

    if (!mounted) return;

    AppDialog.showSnackBar(
      context,
      message: isSuccess
          ? 'Pembayaran berhasil dikonfirmasi oleh Midtrans! ✅'
          : 'Pembayaran dibatalkan atau gagal.',
      isError: !isSuccess,
    );

    // Arahkan ke Detail Pesanan
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.orderDetail,
      arguments: widget.orderId,
    );
  }

  Future<void> _openExternalBrowser() async {
    final uri = Uri.parse(widget.snapUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: 'Tidak dapat membuka browser eksternal.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Pembayaran Midtrans'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () async {
            final result = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Status Pembayaran'),
                content: const Text(
                  'Apakah kamu sudah menyelesaikan pembayaran di halaman Midtrans?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop('belum'),
                    child: const Text('Belum Selesai', style: TextStyle(color: Colors.grey)),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop('sudah'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Sudah Bayar'),
                  ),
                ],
              ),
            );

            if (!mounted) return;

            if (result == 'sudah') {
              await _handlePaymentFinished(isSuccess: true);
            } else if (result == 'belum') {
              Navigator.of(context).pushReplacementNamed(
                AppRoutes.orderDetail,
                arguments: widget.orderId,
              );
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: 'Buka di Browser',
            onPressed: _openExternalBrowser,
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDimens.paddingXXL),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.payment, size: 64, color: AppColors.brand),
                    const SizedBox(height: 16),
                    const Text(
                      'Halaman Pembayaran Siap',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Silakan buka tautan pembayaran di browser untuk menyelesaikan pembayaran dengan QRIS / GoPay / VA BCA.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _openExternalBrowser,
                      icon: const Icon(Icons.launch),
                      label: const Text('Buka Pembayaran Midtrans'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacementNamed(
                          AppRoutes.orderDetail,
                          arguments: widget.orderId,
                        );
                      },
                      child: const Text('Lihat Pesanan Saya'),
                    ),
                  ],
                ),
              ),
            )
          else
            WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton.icon(
            onPressed: () => _handlePaymentFinished(isSuccess: true),
            icon: const Icon(Icons.check_circle_outline, color: Colors.white),
            label: const Text(
              'Saya Sudah Selesai Bayar',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandDark,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
