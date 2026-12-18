import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/common/cart_badge_button.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/product/product_card.dart';

/// Halaman Katalog Produk (Roti Basah & Roti Kering)
/// Dapat diakses oleh Guest (tanpa login) maupun Pelanggan
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final productProv = context.watch<ProductProvider>();
    final cartProv = context.read<CartProvider>();
    final products = productProv.filteredProducts;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Katalog Produk'),
        actions: const [
          CartBadgeButton(),
        ],
      ),
      body: Column(
        children: [
          // ─── Search Bar ───
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.paddingL,
              vertical: AppDimens.paddingS,
            ),
            child: TextField(
              onChanged: productProv.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Cari bolen, lapis legit, nastar...',
                prefixIcon: const Icon(Icons.search, color: AppColors.brand),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.paddingL,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusXL),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // ─── Filter Kategori Chips ───
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.paddingL,
              vertical: AppDimens.paddingXS,
            ),
            child: Row(
              children: [
                _buildFilterChip(
                  label: 'Semua Produk',
                  isSelected: productProv.selectedCategory == null,
                  onSelected: () => productProv.setCategory(null),
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: 'Roti Basah',
                  isSelected: productProv.selectedCategory == ProductCategory.rotBasah,
                  onSelected: () => productProv.setCategory(ProductCategory.rotBasah),
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: 'Roti Kering',
                  isSelected: productProv.selectedCategory == ProductCategory.rotiKering,
                  onSelected: () => productProv.setCategory(ProductCategory.rotiKering),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // ─── Grid Katalog ───
          Expanded(
            child: productProv.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  )
                : products.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 64,
                              color: AppColors.textHint,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Produk tidak ditemukan',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Coba gunakan kata kunci pencarian yang lain.',
                              style: TextStyle(color: AppColors.textHint),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.brand,
                        onRefresh: productProv.loadProducts,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(AppDimens.paddingL),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: AppDimens.catalogGridCrossCount,
                            crossAxisSpacing: AppDimens.catalogGridSpacing,
                            mainAxisSpacing: AppDimens.catalogGridSpacing,
                            childAspectRatio: 0.65,
                          ),
                          itemCount: products.length,
                          itemBuilder: (ctx, index) {
                            final product = products[index];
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
                                  message: '${product.nama} ditambahkan ke keranjang!',
                                );
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AppColors.textPrimary,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: AppDimens.fontS,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.button,
      backgroundColor: Colors.white,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusXXL),
        side: BorderSide(
          color: isSelected ? AppColors.button : AppColors.border,
        ),
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
