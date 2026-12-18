import 'package:flutter/material.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_dimens.dart';
import '../../../config/app_routes.dart';
import '../../../models/enums.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../widgets/order/order_card.dart';

/// Halaman Daftar Pesanan Masuk untuk Admin Panel Dapur Luna
/// Mendukung 7 tab status pesanan, pencarian nomor pesanan (DL-XXXX),
/// dan filter jenis pesanan (Langsung / Pre-Order)
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final OrderService _orderService = OrderService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _typeFilter = 'semua'; // 'semua', 'langsung', 'pre_order'

  @override
  void initState() {
    super.initState();
    // 7 Tab Status Pesanan
    _tabController = TabController(length: 7, vsync: this);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<OrderModel> _filterByTab(List<OrderModel> orders, int index) {
    switch (index) {
      case 1:
        return orders
            .where((o) => o.statusPesanan == OrderStatus.menungguPembayaran)
            .toList();
      case 2:
        return orders
            .where((o) => o.statusPesanan == OrderStatus.diproses)
            .toList();
      case 3:
        return orders
            .where((o) => o.statusPesanan == OrderStatus.siapDiambil)
            .toList();
      case 4:
        return orders
            .where((o) => o.statusPesanan == OrderStatus.dikirim)
            .toList();
      case 5:
        return orders
            .where((o) => o.statusPesanan == OrderStatus.selesai)
            .toList();
      case 6:
        return orders
            .where((o) => o.statusPesanan == OrderStatus.dibatalkan)
            .toList();
      case 0:
      default:
        return orders;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola Pesanan Masuk'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppColors.brandDark,
          labelColor: AppColors.brandDark,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Menunggu Bayar'),
            Tab(text: 'Diproses'),
            Tab(text: 'Siap Diambil'),
            Tab(text: 'Dikirim'),
            Tab(text: 'Selesai'),
            Tab(text: 'Dibatalkan'),
          ],
        ),
      ),
      body: Column(
        children: [
          // ─── Filter & Search Bar ───
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.paddingL,
              AppDimens.paddingM,
              AppDimens.paddingL,
              AppDimens.paddingXS,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari nomor pesanan (DL-XXXX)...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.brand),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimens.radiusL),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimens.radiusL),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  initialValue: _typeFilter,
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radiusL),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.filter_list, color: AppColors.brand),
                  ),
                  tooltip: 'Filter Jenis Pesanan',
                  onSelected: (val) => setState(() => _typeFilter = val),
                  itemBuilder: (ctx) => const [
                    PopupMenuItem(
                      value: 'semua',
                      child: Text('Semua Jenis'),
                    ),
                    PopupMenuItem(
                      value: 'langsung',
                      child: Text('Pesanan Langsung'),
                    ),
                    PopupMenuItem(
                      value: 'pre_order',
                      child: Text('Pre-Order (PO)'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ─── Stream Pesanan Realtime dari Firebase ───
          Expanded(
            child: StreamBuilder<List<OrderModel>>(
              stream: _orderService.getAllOrdersStreamAdmin(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(color: AppColors.brand));
                }

                var allOrders = snapshot.data ?? [];

                // Filter jenis pesanan
                if (_typeFilter == 'langsung') {
                  allOrders = allOrders
                      .where((o) => o.jenisPesanan == OrderType.langsung)
                      .toList();
                } else if (_typeFilter == 'pre_order') {
                  allOrders = allOrders
                      .where((o) => o.jenisPesanan == OrderType.preOrder)
                      .toList();
                }

                // Filter query pencarian
                if (_searchQuery.isNotEmpty) {
                  allOrders = allOrders.where((o) {
                    return o.nomorPesanan.toLowerCase().contains(_searchQuery) ||
                        (o.catatan != null &&
                            o.catatan!.toLowerCase().contains(_searchQuery)) ||
                        (o.alamatPengiriman != null &&
                            o.alamatPengiriman!.toLowerCase().contains(_searchQuery));
                  }).toList();
                }

                return TabBarView(
                  controller: _tabController,
                  children: List.generate(7, (index) {
                    final filtered = _filterByTab(allOrders, index);

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.inbox_outlined,
                                size: 56, color: AppColors.textHint),
                            SizedBox(height: 12),
                            Text(
                              'Tidak ada pesanan di kategori ini',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: AppDimens.fontM,
                                fontWeight: FontWeight.w600,
                              ),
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
                              AppRoutes.adminOrderDetail,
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
          ),
        ],
      ),
    );
  }
}
