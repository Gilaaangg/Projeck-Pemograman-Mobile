import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../models/enums.dart';
import '../../models/product_model.dart';
import '../../utils/currency_formatter.dart';

/// Card item produk untuk grid katalog Dapur Luna
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final bool isRotiBasah = product.kategori == ProductCategory.rotBasah;
    final bool isAvailable = product.tersedia;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusXL),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimens.radiusXL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Produk & Badge Kategori
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppDimens.radiusXL),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1.25,
                    child: product.gambarUrl != null && product.gambarUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: product.gambarUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AppColors.surfaceVariant,
                              child: const Center(
                                child: Icon(Icons.bakery_dining_outlined, color: AppColors.brandLight),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.surfaceVariant,
                              child: const Icon(Icons.bakery_dining, color: AppColors.brand),
                            ),
                          )
                        : Container(
                            color: AppColors.surfaceVariant,
                            child: const Icon(Icons.bakery_dining, size: 48, color: AppColors.brand),
                          ),
                  ),
                ),
                // Badge Kategori
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isRotiBasah ? AppColors.brand : AppColors.button,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      product.kategori.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                // Badge Stok Habis jika stok 0
                if (!isAvailable)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppDimens.radiusXL),
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          'STOK HABIS',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // Informasi Produk
            Padding(
              padding: const EdgeInsets.all(AppDimens.paddingM),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nama,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: AppDimens.fontM,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(product.harga),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: AppDimens.fontM,
                      color: AppColors.brandDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAvailable ? 'Sisa: ${product.stok}' : 'Habis',
                        style: TextStyle(
                          fontSize: 11,
                          color: isAvailable ? AppColors.textSecondary : AppColors.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      // Tombol Tambah ke Keranjang
                      InkWell(
                        onTap: isAvailable ? onAddToCart : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isAvailable ? AppColors.button : AppColors.buttonDisabled,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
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

