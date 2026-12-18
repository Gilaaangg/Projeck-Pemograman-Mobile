import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../constants/app_strings.dart';
import '../../models/enums.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/cart_badge_button.dart';
import '../../widgets/common/app_dialog.dart';

/// Halaman Detail Produk Dapur Luna
class ProductDetailScreen extends StatefulWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final productProv = context.watch<ProductProvider>();
    final cartProv = context.read<CartProvider>();
    final product = productProv.getProductById(widget.productId);

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const Center(child: Text('Produk tidak ditemukan')),
      );
    }

    final bool isAvailable = product.tersedia;
    final int maxStock = product.stok;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(product.nama),
        actions: const [
          CartBadgeButton(),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Gambar Banner Besar
                  AspectRatio(
                    aspectRatio: 1.3,
                    child: product.gambarUrl != null && product.gambarUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: product.gambarUrl!,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.surfaceVariant,
                              child: const Icon(Icons.bakery_dining, size: 80, color: AppColors.brand),
                            ),
                          )
                        : Container(
                            color: AppColors.surfaceVariant,
                            child: const Icon(Icons.bakery_dining, size: 80, color: AppColors.brand),
                          ),
                  ),

                  // Detail Konten
                  Padding(
                    padding: const EdgeInsets.all(AppDimens.paddingXXL),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Kategori & Stok Badge
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: product.kategori == ProductCategory.rotBasah
                                    ? AppColors.brand
                                    : AppColors.button,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                product.kategori.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isAvailable ? AppColors.surfaceVariant : Colors.red.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isAvailable ? 'Tersedia: $maxStock pcs' : 'Stok Habis',
                                style: TextStyle(
                                  color: isAvailable ? AppColors.brandDark : AppColors.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimens.paddingL),

                        // Nama Produk
                        Text(
                          product.nama,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 8),

                        // Harga Satuan
                        Text(
                          CurrencyFormatter.format(product.harga),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(height: AppDimens.paddingL),
                        const Divider(),
                        const SizedBox(height: AppDimens.paddingL),

                        // Deskripsi
                        const Text(
                          'Deskripsi Produk',
                          style: TextStyle(
                            fontSize: AppDimens.fontL,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          product.deskripsi,
                          style: const TextStyle(
                            fontSize: AppDimens.fontM,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky Bottom Bar Tambah ke Keranjang & Pemilih Jumlah
          Container(
            padding: const EdgeInsets.all(AppDimens.paddingL),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppDimens.radiusXL)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  // Pengatur Kuantitas
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppDimens.radiusL),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove, size: 20),
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                        ),
                        Text(
                          _quantity.toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppDimens.fontL,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, size: 20),
                          onPressed: _quantity < maxStock
                              ? () => setState(() => _quantity++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimens.paddingL),

                  // Tombol Tambah ke Keranjang
                  Expanded(
                    child: CustomButton(
                      text: isAvailable ? 'Tambah • ${CurrencyFormatter.format(product.harga * _quantity)}' : AppStrings.outOfStock,
                      icon: isAvailable ? Icons.add_shopping_cart : null,
                      onPressed: isAvailable
                          ? () {
                              cartProv.addToCart(product, quantity: _quantity);
                              AppDialog.showSnackBar(
                                context,
                                message: '$_quantity pcs ${product.nama} masuk ke keranjang!',
                              );
                            }
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
