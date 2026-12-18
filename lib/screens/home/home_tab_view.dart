import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/common/cart_badge_button.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/product/product_card.dart';

/// Konten Tab Beranda (Home)
class HomeTabView extends StatelessWidget {
  final void Function(int) onNavigateTab;

  const HomeTabView({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final productProv = context.watch<ProductProvider>();
    final cartProv = context.read<CartProvider>();
    final featured = productProv.featuredProducts;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              auth.isLoggedIn ? 'Halo, ${auth.userDisplayName ?? "Pelanggan"}' : 'Halo, Pengunjung!',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
                color: AppColors.textSecondary,
              ),
            ),
            const Text(
              'Dapur Luna',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.brandDark,
              ),
            ),
          ],
        ),
        actions: [
          if (auth.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.brandDark),
              tooltip: 'Buka Panel Admin',
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.adminDashboard);
              },
            ),
          const CartBadgeButton(),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.paddingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Shortcut Khusus Admin jika akun adalah Admin ───
            if (auth.isAdmin) ...[
              Container(
                margin: const EdgeInsets.only(bottom: AppDimens.paddingM),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppDimens.radiusL),
                  border: Border.all(color: AppColors.brandDark.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.admin_panel_settings, color: AppColors.brandDark, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Mode Pengelola Toko Aktif',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.brandDark,
                            ),
                          ),
                          Text(
                            'Akses inventaris produk & pesanan masuk',
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(AppRoutes.adminDashboard);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandDark,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                      ),
                      child: const Text('Buka Admin', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ],

            // ─── Hero Promo Banner ───
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimens.paddingXL),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.brand, AppColors.brandDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppDimens.radiusXL),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brand.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'UMKM Asli Natar, Lampung Selatan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Roti & Kue Segar\nPilihan Terbaik',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pesan langsung atau Pre-Order dengan DP 50%',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: AppDimens.fontS,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => onNavigateTab(1), // Buka tab Katalog
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.brandDark,
                      elevation: 0,
                      minimumSize: const Size(140, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimens.radiusM),
                      ),
                    ),
                    child: const Text(
                      'Buka Katalog',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.paddingXXL),

            // ─── Pilihan Kategori Cepat ───
            const Text(
              'Kategori Pilihan',
              style: TextStyle(
                fontSize: AppDimens.fontXL,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppDimens.paddingM),
            Row(
              children: [
                Expanded(
                  child: _buildCategoryCard(
                    title: 'Roti Basah',
                    subtitle: 'Bolen & Lapis Legit',
                    icon: Icons.bakery_dining_rounded,
                    color: AppColors.brand,
                    onTap: () {
                      productProv.setCategory(ProductCategory.rotBasah);
                      onNavigateTab(1);
                    },
                  ),
                ),
                const SizedBox(width: AppDimens.paddingM),
                Expanded(
                  child: _buildCategoryCard(
                    title: 'Roti Kering',
                    subtitle: 'Nastar & Kastengel',
                    icon: Icons.cookie_rounded,
                    color: AppColors.button,
                    onTap: () {
                      productProv.setCategory(ProductCategory.rotiKering);
                      onNavigateTab(1);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.paddingXXL),

            // ─── Produk Terlaris / Unggulan ───
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Produk Populer',
                  style: TextStyle(
                    fontSize: AppDimens.fontXL,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    productProv.setCategory(null);
                    onNavigateTab(1);
                  },
                  child: const Text(
                    'Lihat Semua',
                    style: TextStyle(
                      color: AppColors.brand,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.paddingM),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: AppDimens.catalogGridCrossCount,
                crossAxisSpacing: AppDimens.catalogGridSpacing,
                mainAxisSpacing: AppDimens.catalogGridSpacing,
                childAspectRatio: 0.65,
              ),
              itemCount: featured.length,
              itemBuilder: (ctx, index) {
                final product = featured[index];
                return ProductCard(
                  product: product,
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.productDetail,
                      arguments: product.id,
                    );
                  },
                  onAddToCart: () {
                    cartProv.addToCart(product);
                    AppDialog.showSnackBar(
                      context,
                      message: '${product.nama} masuk ke keranjang!',
                    );
                  },
                );
              },
            ),
            const SizedBox(height: AppDimens.paddingXXL),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard({
    required String title,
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppDimens.fontM,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

