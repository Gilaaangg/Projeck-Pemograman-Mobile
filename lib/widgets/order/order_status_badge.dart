import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/enums.dart';

/// Badge visual untuk status pesanan
class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;

  const OrderStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;

    switch (status) {
      case OrderStatus.menungguPembayaran:
        bg = AppColors.statusPending;
        break;
      case OrderStatus.diproses:
        bg = AppColors.statusProcessing;
        break;
      case OrderStatus.siapDiambil:
        bg = AppColors.statusReady;
        break;
      case OrderStatus.dikirim:
        bg = AppColors.brand;
        break;
      case OrderStatus.selesai:
        bg = AppColors.statusCompleted;
        break;
      case OrderStatus.dibatalkan:
        bg = AppColors.statusCancelled;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Badge visual untuk status pembayaran
class PaymentStatusBadge extends StatelessWidget {
  final PaymentStatus status;

  const PaymentStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;

    switch (status) {
      case PaymentStatus.belumBayar:
        bg = AppColors.paymentUnpaid;
        break;
      case PaymentStatus.dpDibayar:
        bg = AppColors.paymentDp;
        break;
      case PaymentStatus.lunas:
        bg = AppColors.paymentPaid;
        break;
      case PaymentStatus.gagal:
        bg = AppColors.paymentFailed;
        break;
      case PaymentStatus.kadaluarsa:
        bg = AppColors.paymentExpired;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.15),
        border: Border.all(color: bg, width: 1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: bg,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
