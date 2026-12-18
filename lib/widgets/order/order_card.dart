import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../models/enums.dart';
import '../../models/order_model.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import 'order_status_badge.dart';

/// Kartu ringkasan pesanan pada daftar riwayat
class OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onTap;

  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimens.paddingM),
        padding: const EdgeInsets.all(AppDimens.paddingL),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimens.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Nomor & Tanggal
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.receipt_outlined, color: AppColors.brand, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      order.nomorPesanan,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppDimens.fontM,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Text(
                  DateFormatter.formatDate(order.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Badges Status (Pesanan & Pembayaran Dipisah!)
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                OrderStatusBadge(status: order.statusPesanan),
                PaymentStatusBadge(status: order.statusPembayaran),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    order.isPreOrder ? 'Pre-Order' : 'Langsung',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),

            // Total Pembayaran & Tombol Detail
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.isPreOrder && order.statusPembayaran == PaymentStatus.dpDibayar
                          ? 'Sisa Pelunasan'
                          : 'Total Pesanan',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      order.isPreOrder && order.statusPembayaran == PaymentStatus.dpDibayar
                          ? CurrencyFormatter.format(order.sisaPembayaran ?? 0)
                          : CurrencyFormatter.format(order.totalHarga),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppDimens.fontL,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.button,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(90, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Detail', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

