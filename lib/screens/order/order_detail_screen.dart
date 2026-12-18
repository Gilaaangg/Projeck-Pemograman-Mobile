import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/order_service.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/order/order_status_badge.dart';
import '../../services/receipt_service.dart';

/// Halaman Detail Pesanan Pelanggan & Alur Pelunasan Pre-Order
class OrderDetailScreen extends StatelessWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  Future<void> _handlePayment(
    BuildContext context,
    OrderModel order,
    String paymentType, // "DP" atau "LUNAS"
  ) async {
    final orderProv = context.read<OrderProvider>();
    final auth = context.read<AuthProvider>();

    final response = await orderProv.requestMidtransPayment(
      order: order,
      paymentType: paymentType,
      customerName: auth.userDisplayName,
      customerEmail: auth.userEmail,
      customerPhone: auth.userPhone,
    );

    if (!context.mounted) return;

    if (response != null && response.snapUrl.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.payment,
        arguments: {
          'snapUrl': response.snapUrl,
          'orderId': order.id,
          'midtransOrderId': response.midtransOrderId,
        },
      );
    } else {
      AppDialog.showSnackBar(
        context,
        message: 'Gagal menginisialisasi pembayaran Midtrans.',
        isError: true,
      );
    }
  }

  Future<void> _handleCancelOrder(BuildContext context, OrderModel order) async {
    final confirm = await AppDialog.showConfirmation(
      context: context,
      title: 'Batalkan Pesanan',
      message: 'Yakin ingin membatalkan pesanan ${order.nomorPesanan}?',
      confirmText: 'Ya, Batalkan',
      isDestructive: true,
    );

    if (confirm == true && context.mounted) {
      final success = await context.read<OrderProvider>().cancelOrder(order.id);
      if (context.mounted) {
        AppDialog.showSnackBar(
          context,
          message: success
              ? 'Pesanan berhasil dibatalkan.'
              : 'Gagal membatalkan pesanan.',
          isError: !success,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderService = OrderService();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
      ),
      body: StreamBuilder<OrderModel?>(
        stream: orderService.getOrderStream(orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.brand));
          }

          final order = snapshot.data;
          if (order == null) {
            return const Center(child: Text('Pesanan tidak ditemukan'));
          }

          final bool canCancel = order.statusPesanan == OrderStatus.menungguPembayaran &&
              order.statusPembayaran == PaymentStatus.belumBayar;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimens.paddingL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ─── Header Nomor & Status ───
                Container(
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            order.nomorPesanan,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brandDark,
                            ),
                          ),
                          Text(
                            DateFormatter.formatDateTime(order.createdAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Text('Status Pesanan: ', style: TextStyle(fontSize: 12)),
                          OrderStatusBadge(status: order.statusPesanan),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text('Status Pembayaran: ', style: TextStyle(fontSize: 12)),
                          PaymentStatusBadge(status: order.statusPembayaran),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.paddingL),

                // ─── Metode Pengambilan ───
                Container(
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            order.isDiantar
                                ? Icons.delivery_dining_rounded
                                : Icons.storefront_rounded,
                            color: AppColors.brand,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            order.metodePengambilan.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppDimens.fontM,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.isDiantar
                            ? (order.alamatPengiriman ?? 'Alamat tidak tersedia')
                            : 'Toko Dapur Luna: Jl. Raya Natar, Lampung Selatan\n(Buka: 08.00 - 20.00 WIB)',
                        style: const TextStyle(
                          fontSize: AppDimens.fontS,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (order.catatan != null && order.catatan!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Catatan: "${order.catatan}"',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: AppDimens.fontS,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.paddingL),

                // ─── Daftar Item Pesanan ───
                Container(
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Daftar Produk',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const Divider(height: 16),
                      if (order.items != null && order.items!.isNotEmpty)
                        ...order.items!.map((item) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: item.gambarUrl != null && item.gambarUrl!.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: item.gambarUrl!,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, __, ___) => Container(
                                              color: AppColors.surfaceVariant,
                                              child: const Icon(Icons.bakery_dining, size: 24, color: AppColors.brand),
                                            ),
                                          )
                                        : Container(
                                            color: AppColors.surfaceVariant,
                                            child: const Icon(Icons.bakery_dining, size: 24, color: AppColors.brand),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.namaProduk,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        '${item.jumlah}x @ ${CurrencyFormatter.format(item.hargaSatuan)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(item.subtotal),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          );
                        })
                      else
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.paddingL),

                // ─── Rincian Biaya & DP ───
                Container(
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rincian Pembayaran',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      _buildPriceLine('Total Pesanan', CurrencyFormatter.format(order.totalHarga)),
                      if (order.isPreOrder) ...[
                        const Divider(height: 16),
                        _buildPriceLine(
                          'DP (${order.dpPersen}%)',
                          CurrencyFormatter.format(order.jumlahDp ?? 0),
                          highlight: order.statusPembayaran == PaymentStatus.belumBayar,
                        ),
                        const SizedBox(height: 4),
                        _buildPriceLine(
                          'Sisa Pelunasan',
                          CurrencyFormatter.format(order.sisaPembayaran ?? 0),
                          highlight: order.perluLunasan,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.paddingXXL),

                // ─── Tombol Aksi Pembayaran / Pelunasan ───
                if (order.statusPembayaran == PaymentStatus.belumBayar) ...[
                  CustomButton(
                    text: order.isPreOrder
                        ? 'Bayar DP Sekarang • ${CurrencyFormatter.format(order.jumlahDp ?? 0)}'
                        : 'Bayar Sekarang • ${CurrencyFormatter.format(order.totalHarga)}',
                    icon: Icons.payment,
                    onPressed: () => _handlePayment(
                      context,
                      order,
                      order.isPreOrder ? 'DP' : 'LUNAS',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Tombol Pelunasan Pre-Order
                if (order.perluLunasan) ...[
                  CustomButton(
                    text: 'Lunasi Sisa Pembayaran • ${CurrencyFormatter.format(order.sisaPembayaran ?? 0)}',
                    icon: Icons.check_circle_outline,
                    onPressed: () => _handlePayment(context, order, 'LUNAS'),
                  ),
                  const SizedBox(height: 12),
                ],

                // Tombol Batalkan Pesanan
                if (canCancel) ...[
                  CustomButton(
                    text: 'Batalkan Pesanan',
                    type: ButtonType.outlined,
                    icon: Icons.cancel_outlined,
                    onPressed: () => _handleCancelOrder(context, order),
                  ),
                  const SizedBox(height: 12),
                ],

                // Tombol Cetak Struk (Dapat dicetak/dibagikan sebagai nota atau bukti pembayaran)
                if (order.statusPesanan != OrderStatus.dibatalkan) ...[
                  CustomButton(
                    text: 'Cetak / Bagikan Struk',
                    type: ButtonType.outlined,
                    icon: Icons.receipt_long_outlined,
                    onPressed: () => ReceiptService().shareReceipt(order, context),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPriceLine(String label, String value, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: highlight ? 14 : 13,
            fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: highlight ? 16 : 14,
            fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
            color: highlight ? AppColors.button : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
