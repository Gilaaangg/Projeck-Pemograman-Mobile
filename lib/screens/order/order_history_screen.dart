import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../constants/app_strings.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/order/order_card.dart';

/// Halaman Riwayat Pesanan Pelanggan
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final OrderService _orderService = OrderService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<OrderModel> _filterOrders(List<OrderModel> orders, int tabIndex) {
    switch (tabIndex) {
      case 1: // Perlu Bayar / Diproses
        return orders.where((o) =>
            o.statusPembayaran == PaymentStatus.belumBayar ||
            o.perluLunasan ||
            o.statusPesanan == OrderStatus.diproses ||
            o.statusPesanan == OrderStatus.siapDiambil).toList();
      case 2: // Selesai
        return orders.where((o) => o.statusPesanan == OrderStatus.selesai).toList();
      case 3: // Dibatalkan / Kadaluarsa
        return orders.where((o) =>
            o.statusPesanan == OrderStatus.dibatalkan ||
            o.statusPembayaran == PaymentStatus.kadaluarsa ||
            o.statusPembayaran == PaymentStatus.gagal).toList();
      case 0: // Semua
      default:
        return orders;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn || auth.user == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text(AppStrings.orders)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.paddingXXL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.brand),
                const SizedBox(height: 16),
                const Text(
                  'Masuk untuk Melihat Pesanan',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Riwayat pesanan tersimpan rapi saat kamu masuk dengan akunmu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  text: AppStrings.login,
                  width: 200,
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.orders),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Berjalan'),
            Tab(text: 'Selesai'),
            Tab(text: 'Dibatalkan'),
          ],
        ),
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: _orderService.getCustomerOrdersStream(auth.user!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.brand));
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          final allOrders = snapshot.data ?? [];

          return TabBarView(
            controller: _tabController,
            children: List.generate(4, (index) {
              final filtered = _filterOrders(allOrders, index);

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.inbox_outlined, size: 56, color: AppColors.textHint),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum ada pesanan di kategori ini',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(AppDimens.paddingL),
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final order = filtered[i];
                  return OrderCard(
                    order: order,
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        AppRoutes.orderDetail,
                        arguments: order.id,
                      );
                    },
                  );
                },
              );
            }),
          );
        },
      ),
    );
  }
}
