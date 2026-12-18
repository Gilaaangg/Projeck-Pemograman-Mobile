import 'package:flutter/material.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_dimens.dart';
import '../../../config/app_routes.dart';
import '../../../models/enums.dart';
import '../../../models/order_model.dart';
import '../../../models/product_model.dart';
import '../../../services/product_service.dart';
import '../../../services/order_service.dart';
import '../../../services/seed_service.dart';
import '../../../utils/currency_formatter.dart';
import '../../../utils/date_formatter.dart';
import '../../../widgets/common/app_dialog.dart';
import '../../../widgets/order/order_status_badge.dart';

/// Halaman Utama Panel Admin Dapur Luna
/// Menampilkan ringkasan pendapatan, statistik pesanan realtime,
/// manajemen produk/stok, peringatan stok menipis, dan pesanan terbaru.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final ProductService _productService = ProductService();
  final OrderService _orderService = OrderService();
  final SeedService _seedService = SeedService();
  bool _isSeeding = false;

  /// Inisialisasi data produk default ke Firestore
  Future<void> _handleSeedProducts() async {
    final confirm = await AppDialog.showConfirmation(
      context: context,
      title: 'Inisialisasi Data Produk',
      message:
          'Apakah kamu ingin menambahkan daftar produk awal Dapur Luna (Bolen, Lapis Legit, Nastar, dll) ke database Firebase Firestore?',
      confirmText: 'Ya, Inisialisasi',
    );

    if (confirm != true || !mounted) return;

    setState(() => _isSeeding = true);
    try {
      final count = await _seedService.seedInitialProducts();
      if (!mounted) return;
      if (count > 0) {
        AppDialog.showSnackBar(
          context,
          message: 'Berhasil menambahkan $count produk ke database Firebase!',
        );
      } else {
        AppDialog.showSnackBar(
          context,
          message: 'Produk sudah ada di database Firebase (tidak ada duplikasi).',
        );
      }
    } catch (e) {
      if (!mounted) return;
      AppDialog.showSnackBar(
        context,
        message: 'Gagal inisialisasi: $e',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  /// Dialog cepat update stok produk langsung dari dashboard
  void _showQuickStockDialog(ProductModel product) {
    final controller = TextEditingController(text: product.stok.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Perbarui Stok: ${product.nama}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan jumlah stok terbaru di toko:',
              style: TextStyle(fontSize: AppDimens.fontS),
            ),
            const SizedBox(height: AppDimens.paddingM),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Jumlah Stok (pcs)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newStock = int.tryParse(controller.text.trim());
              if (newStock == null || newStock < 0) {
                AppDialog.showSnackBar(
                  context,
                  message: 'Masukkan angka stok yang valid (>= 0)',
                  isError: true,
                );
                return;
              }
              Navigator.of(ctx).pop();
              try {
                await _productService.updateStock(product.id, newStock);
                if (mounted) {
                  AppDialog.showSnackBar(
                    context,
                    message: 'Stok ${product.nama} diperbarui menjadi $newStock pcs.',
                  );
                }
              } catch (e) {
                if (mounted) {
                  AppDialog.showSnackBar(
                    context,
                    message: 'Gagal memperbarui stok: $e',
                    isError: true,
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.button,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Panel Admin Dapur Luna'),
        actions: [
          IconButton(
            icon: _isSeeding
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.brandDark,
                    ),
                  )
                : const Icon(Icons.cloud_sync_outlined),
            tooltip: 'Inisialisasi Produk ke Firebase',
            onPressed: _isSeeding ? null : _handleSeedProducts,
          ),
          IconButton(
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Buka Tampilan Pelanggan',
            onPressed: () {
              Navigator.of(context).pushReplacementNamed(AppRoutes.home);
            },
          ),
        ],
      ),
      body: StreamBuilder<List<ProductModel>>(
        stream: _productService.getAllProductsStreamAdmin(),
        builder: (ctx, productSnapshot) {
          final products = productSnapshot.data ?? [];
          final activeProducts = products.where((p) => p.aktif).toList();
          final rotiBasahCount =
              activeProducts.where((p) => p.kategori == ProductCategory.rotBasah).length;
          final rotiKeringCount =
              activeProducts.where((p) => p.kategori == ProductCategory.rotiKering).length;
          final lowStockProducts =
              activeProducts.where((p) => p.stok <= 5).toList();

          return StreamBuilder<List<OrderModel>>(
            stream: _orderService.getAllOrdersStreamAdmin(),
            builder: (ctx, orderSnapshot) {
              final orders = orderSnapshot.data ?? [];

              // Metrik Keuangan Realtime
              int totalPendapatan = 0;
              int menungguBayarCount = 0;
              int diprosesCount = 0;
              int siapDiambilCount = 0;
              int dikirimCount = 0;
              int selesaiCount = 0;

              for (final ord in orders) {
                if (ord.statusPembayaran == PaymentStatus.lunas) {
                  totalPendapatan += ord.totalHarga;
                } else if (ord.statusPembayaran == PaymentStatus.dpDibayar) {
                  totalPendapatan += ord.jumlahDp ?? 0;
                }

                switch (ord.statusPesanan) {
                  case OrderStatus.menungguPembayaran:
                    menungguBayarCount++;
                    break;
                  case OrderStatus.diproses:
                    diprosesCount++;
                    break;
                  case OrderStatus.siapDiambil:
                    siapDiambilCount++;
                    break;
                  case OrderStatus.dikirim:
                    dikirimCount++;
                    break;
                  case OrderStatus.selesai:
                    selesaiCount++;
                    break;
                  case OrderStatus.dibatalkan:
                    break;
                }
              }

              // 5 Pesanan Paling Baru
              final recentOrders = orders.take(5).toList();

              return RefreshIndicator(
                color: AppColors.brand,
                onRefresh: () async {
                  setState(() {});
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppDimens.paddingL),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ─── Banner Header Toko ───
                      _buildHeaderBanner(
                        totalPendapatan: totalPendapatan,
                        totalOrders: orders.length,
                      ),
                      const SizedBox(height: AppDimens.paddingL),

                      // ─── Metrik Status Pesanan Masuk ───
                      const Text(
                        'Ringkasan Pesanan Masuk',
                        style: TextStyle(
                          fontSize: AppDimens.fontL,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppDimens.paddingM),
                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              title: 'Menunggu Bayar',
                              value: menungguBayarCount.toString(),
                              icon: Icons.pending_actions_rounded,
                              color: AppColors.statusPending,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminOrders),
                            ),
                          ),
                          const SizedBox(width: AppDimens.paddingM),
                          Expanded(
                            child: _buildMetricCard(
                              title: 'Sedang Diproses',
                              value: diprosesCount.toString(),
                              icon: Icons.soup_kitchen_rounded,
                              color: AppColors.statusProcessing,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminOrders),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.paddingM),
                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricCard(
                              title: 'Siap Diambil/Kirim',
                              value: (siapDiambilCount + dikirimCount).toString(),
                              icon: Icons.check_circle_outline,
                              color: AppColors.statusReady,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminOrders),
                            ),
                          ),
                          const SizedBox(width: AppDimens.paddingM),
                          Expanded(
                            child: _buildMetricCard(
                              title: 'Pesanan Selesai',
                              value: selesaiCount.toString(),
                              icon: Icons.verified_outlined,
                              color: Colors.teal,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminOrders),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.paddingXXL),

                      // ─── Metrik Produk & Inventaris ───
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Inventaris Produk',
                            style: TextStyle(
                              fontSize: AppDimens.fontL,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context)
                                  .pushNamed(AppRoutes.adminProducts);
                            },
                            child: const Text('Kelola Semua'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.paddingS),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInventoryCard(
                              title: 'Produk Aktif',
                              count: activeProducts.length,
                              subtitle:
                                  '$rotiBasahCount Roti Basah • $rotiKeringCount Kering',
                              icon: Icons.inventory_2_outlined,
                              color: AppColors.brandDark,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminProducts),
                            ),
                          ),
                          const SizedBox(width: AppDimens.paddingM),
                          Expanded(
                            child: _buildInventoryCard(
                              title: 'Stok Menipis',
                              count: lowStockProducts.length,
                              subtitle: lowStockProducts.isEmpty
                                  ? 'Semua stok aman'
                                  : 'Perlu restock segera',
                              icon: Icons.warning_amber_rounded,
                              color: lowStockProducts.isEmpty
                                  ? Colors.green
                                  : AppColors.error,
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.adminProducts),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.paddingXXL),

                      // ─── Peringatan Produk Stok Menipis (Jika Ada) ───
                      if (lowStockProducts.isNotEmpty) ...[
                        Row(
                          children: const [
                            Icon(Icons.notification_important_rounded,
                                color: AppColors.error, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Peringatan Stok Menipis (<= 5 pcs)',
                              style: TextStyle(
                                fontSize: AppDimens.fontM,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimens.paddingM),
                        Container(
                          padding: const EdgeInsets.all(AppDimens.paddingM),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusL),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Column(
                            children: lowStockProducts.map((prod) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        prod.nama,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: prod.stok == 0
                                            ? Colors.red
                                            : Colors.orange.shade700,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Sisa ${prod.stok} pcs',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle,
                                          color: AppColors.brand, size: 22),
                                      tooltip: 'Ubah Stok Cepat',
                                      onPressed: () =>
                                          _showQuickStockDialog(prod),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: AppDimens.paddingXXL),
                      ],

                      // ─── Menu Akses Pengelolaan Cepat ───
                      const Text(
                        'Aksi Cepat Pengelolaan',
                        style: TextStyle(
                          fontSize: AppDimens.fontL,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppDimens.paddingM),
                      _buildQuickActionTile(
                        title: 'Kelola Katalog & Stok Produk',
                        subtitle:
                            'Tambah varian baru, atur harga, aktifkan/nonaktifkan produk',
                        icon: Icons.bakery_dining_rounded,
                        badgeText: '${products.length} Total',
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.adminProducts),
                      ),
                      const SizedBox(height: AppDimens.paddingM),
                      _buildQuickActionTile(
                        title: 'Kelola Pesanan & Status Pembayaran',
                        subtitle:
                            'Pantau pesanan masuk, verifikasi DP/lunas, update pesanan siap',
                        icon: Icons.assignment_outlined,
                        badgeText: '${orders.length} Pesanan',
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.adminOrders),
                      ),
                      const SizedBox(height: AppDimens.paddingM),
                      _buildQuickActionTile(
                        title: 'Tambah Produk Baru',
                        subtitle:
                            'Input varian baru roti basah atau kue kering ke etalase',
                        icon: Icons.add_box_outlined,
                        badgeText: 'Form Baru',
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.adminProductForm),
                      ),
                      const SizedBox(height: AppDimens.paddingXXL),

                      // ─── Pesanan Terbaru Masuk ───
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Pesanan Masuk Terbaru',
                            style: TextStyle(
                              fontSize: AppDimens.fontL,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (orders.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.adminOrders);
                              },
                              child: const Text('Semua Pesanan'),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.paddingS),

                      if (recentOrders.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppDimens.paddingXL),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusL),
                          ),
                          child: Column(
                            children: const [
                              Icon(Icons.inbox_outlined,
                                  size: 40, color: AppColors.textHint),
                              SizedBox(height: 8),
                              Text(
                                'Belum ada pesanan masuk di database Firebase',
                                style:
                                    TextStyle(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        )
                      else
                        ...recentOrders.map((ord) {
                          return Container(
                            margin: const EdgeInsets.only(
                                bottom: AppDimens.paddingM),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radiusL),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppDimens.paddingL,
                                vertical: 6,
                              ),
                              onTap: () {
                                Navigator.of(context).pushNamed(
                                  AppRoutes.adminOrderDetail,
                                  arguments: ord.id,
                                );
                              },
                              title: Row(
                                children: [
                                  Text(
                                    ord.nomorPesanan,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brandDark,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: ord.isPreOrder
                                          ? AppColors.surfaceVariant
                                          : Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      ord.isPreOrder ? 'PO' : 'Langsung',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormatter.formatDateTime(ord.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      OrderStatusBadge(
                                          status: ord.statusPesanan),
                                      const SizedBox(width: 6),
                                      PaymentStatusBadge(
                                          status: ord.statusPembayaran),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyFormatter.format(ord.totalHarga),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right,
                                      size: 18, color: AppColors.textHint),
                                ],
                              ),
                            ),
                          );
                        }),

                      const SizedBox(height: AppDimens.paddingXXL),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // WIDGET HELPER
  // ═══════════════════════════════════════════════════════════

  Widget _buildHeaderBanner({
    required int totalPendapatan,
    required int totalOrders,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimens.paddingXL),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.brandDark, AppColors.button],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDimens.radiusXL),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Dapur Luna • Panel Admin',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.wifi, color: Colors.white, size: 12),
                    SizedBox(width: 4),
                    Text(
                      'Firebase Terhubung',
                      style: TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Total Pendapatan Terverifikasi',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.format(totalPendapatan),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Dari $totalOrders total pesanan tercatat di Firestore',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
      child: Container(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryCard({
    required String title,
    required int count,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
      child: Container(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Icon(icon, color: color, size: 18),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required String badgeText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
      child: Container(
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.brandDark, size: 24),
            ),
            const SizedBox(width: AppDimens.paddingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppDimens.fontM,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.brand.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brandDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
