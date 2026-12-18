import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_dimens.dart';
import '../../../models/enums.dart';
import '../../../models/order_model.dart';
import '../../../models/user_model.dart';
import '../../../services/order_service.dart';
import '../../../services/user_service.dart';
import '../../../utils/currency_formatter.dart';
import '../../../utils/date_formatter.dart';
import '../../../widgets/common/app_dialog.dart';
import '../../../widgets/order/order_status_badge.dart';
import '../../../services/receipt_service.dart';

/// Halaman Detail Pesanan Panel Admin & Kontrol Status Pesanan
class AdminOrderDetailScreen extends StatefulWidget {
  final String orderId;

  const AdminOrderDetailScreen({super.key, required this.orderId});

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  final OrderService _orderService = OrderService();
  final UserService _userService = UserService();
  late final Stream<OrderModel?> _orderStream;

  @override
  void initState() {
    super.initState();
    _orderStream = _orderService.getOrderStreamSimple(widget.orderId);
  }

  Future<void> _updateOrderStatus(OrderModel order, OrderStatus newStatus) async {
    if (newStatus == OrderStatus.dibatalkan) {
      final confirm = await AppDialog.showConfirmation(
        context: context,
        title: 'Batalkan Pesanan',
        message:
            'Yakin ingin membatalkan pesanan ${order.nomorPesanan}? Stok produk akan otomatis dikembalikan ke inventaris etalase Dapur Luna.',
        confirmText: 'Ya, Batalkan',
        isDestructive: true,
      );
      if (confirm != true) return;
    }

    try {
      await _orderService.updateOrderStatus(
        orderId: order.id,
        newStatus: newStatus,
      );
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: 'Status pesanan diubah ke "${newStatus.label}"',
        );
      }
    } catch (e) {
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: 'Gagal mengubah status: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _updatePaymentStatus(OrderModel order, PaymentStatus newStatus) async {
    try {
      await _orderService.updatePaymentStatus(
        orderId: order.id,
        newStatus: newStatus,
      );
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: 'Status pembayaran diubah ke "${newStatus.label}"',
        );
      }
    } catch (e) {
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: 'Gagal mengubah status pembayaran: $e',
          isError: true,
        );
      }
    }
  }

  void _showChangeStatusDialog(OrderModel order) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radiusXL)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppDimens.paddingXXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Perbarui Status Pesanan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 16),
            ...OrderStatus.values.map((status) {
              final isCurrent = order.statusPesanan == status;
              return ListTile(
                title: Text(
                  status.label,
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                    color: isCurrent ? AppColors.brand : AppColors.textPrimary,
                  ),
                ),
                trailing: isCurrent ? const Icon(Icons.check, color: AppColors.brand) : null,
                onTap: () {
                  Navigator.of(ctx).pop();
                  _updateOrderStatus(order, status);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showChangePaymentStatusDialog(OrderModel order) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radiusXL)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppDimens.paddingXXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Perbarui Status Pembayaran',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 16),
            ...PaymentStatus.values.map((status) {
              final isCurrent = order.statusPembayaran == status;
              return ListTile(
                title: Text(
                  status.label,
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                    color: isCurrent ? AppColors.brand : AppColors.textPrimary,
                  ),
                ),
                trailing: isCurrent ? const Icon(Icons.check, color: AppColors.brand) : null,
                onTap: () {
                  Navigator.of(ctx).pop();
                  _updatePaymentStatus(order, status);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OrderModel?>(
      stream: _orderStream,
      builder: (context, snapshot) {
        final order = snapshot.data;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Detail Pesanan (Admin)'),
            actions: [
              if (order != null)
                IconButton(
                  icon: const Icon(Icons.receipt_long_outlined),
                  tooltip: 'Cetak / Bagikan Struk',
                  onPressed: () => ReceiptService().shareReceipt(order, context),
                ),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.brand));
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Gagal memuat pesanan',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (order == null) {
                return const Center(child: Text('Pesanan tidak ditemukan'));
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimens.paddingL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                // Kartu Nomor & Tanggal
                Container(
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.nomorPesanan,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brandDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormatter.formatDateTime(order.createdAt),
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          order.isPreOrder ? 'Pre-Order' : 'Langsung',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Kartu Kontrol Status Pesanan & Pembayaran
                Container(
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Status Pesanan', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              const SizedBox(height: 4),
                              OrderStatusBadge(status: order.statusPesanan),
                            ],
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _showChangeStatusDialog(order),
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text('Ubah Status'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.button,
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                              minimumSize: const Size(0, 36),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Status Pembayaran', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              const SizedBox(height: 4),
                              PaymentStatusBadge(status: order.statusPembayaran),
                            ],
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _showChangePaymentStatusDialog(order),
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text('Ubah Bayar'),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              minimumSize: const Size(0, 36),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Data Pelanggan
                FutureBuilder<UserModel?>(
                  future: _userService.getUser(order.userId),
                  builder: (ctx, userSnapshot) {
                    final customer = userSnapshot.data;
                    return Container(
                      padding: const EdgeInsets.all(AppDimens.paddingL),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppDimens.radiusL),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Informasi Pemesan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          Text('Nama: ${customer?.namaLengkap ?? "Pelanggan"}'),
                          const SizedBox(height: 4),
                          Text('Telepon: ${customer?.noTelepon ?? "-"}'),
                          const SizedBox(height: 4),
                          Text('Email: ${customer?.email ?? "-"}'),
                          const Divider(height: 16),
                          Text('Metode: ${order.metodePengambilan.label}'),
                          const SizedBox(height: 4),
                          Text('Alamat: ${order.alamatPengiriman ?? "Ambil di Toko Natar"}'),
                          if (order.catatan != null) ...[
                            const SizedBox(height: 4),
                            Text('Catatan: "${order.catatan}"', style: const TextStyle(fontStyle: FontStyle.italic)),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Daftar Item Pesanan
                FutureBuilder<OrderModel?>(
                  future: _orderService.getOrderWithItems(widget.orderId),
                  builder: (ctx, itemSnapshot) {
                    final items = itemSnapshot.data?.items ?? [];
                    return Container(
                      padding: const EdgeInsets.all(AppDimens.paddingL),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppDimens.radiusL),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Item Pesanan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const Divider(height: 16),
                          if (itemSnapshot.connectionState == ConnectionState.waiting)
                            const Center(child: Padding(
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator(color: AppColors.brand),
                            ))
                          else if (items.isNotEmpty)
                            ...items.map((item) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: item.gambarUrl != null && item.gambarUrl!.isNotEmpty
                                            ? CachedNetworkImage(
                                                imageUrl: item.gambarUrl!,
                                                fit: BoxFit.cover,
                                                errorWidget: (_, __, ___) => const Icon(Icons.bakery_dining),
                                              )
                                            : const Icon(Icons.bakery_dining),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text('${item.jumlah}x ${item.namaProduk}'),
                                    ),
                                    Text(CurrencyFormatter.format(item.subtotal)),
                                  ],
                                ),
                              );
                            })
                          else
                            const Center(child: Text('Tidak ada item')),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Pesanan', style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                CurrencyFormatter.format(order.totalHarga),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                          if (order.isPreOrder) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('DP 50%', style: TextStyle(color: AppColors.textSecondary)),
                                Text(CurrencyFormatter.format(order.jumlahDp ?? 0)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Sisa Pelunasan', style: TextStyle(color: AppColors.textSecondary)),
                                Text(CurrencyFormatter.format(order.sisaPembayaran ?? 0)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
