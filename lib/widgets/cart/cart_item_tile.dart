import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../models/cart_item_model.dart';
import '../../utils/currency_formatter.dart';

/// Item baris keranjang belanja
class CartItemTile extends StatelessWidget {
  final CartItemModel item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  const CartItemTile({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimens.paddingM),
      padding: const EdgeInsets.all(AppDimens.paddingM),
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Gambar Produk
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimens.radiusM),
            child: SizedBox(
              width: 64,
              height: 64,
              child: item.gambarUrl != null && item.gambarUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: item.gambarUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surfaceVariant,
                        child: const Icon(Icons.bakery_dining, color: AppColors.brand),
                      ),
                    )
                  : Container(
                      color: AppColors.surfaceVariant,
                      child: const Icon(Icons.bakery_dining, color: AppColors.brand),
                    ),
            ),
          ),
          const SizedBox(width: AppDimens.paddingM),

          // Detail Nama & Harga
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaProduk,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppDimens.fontM,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.format(item.hargaSatuan),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppDimens.fontS,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Subtotal: ${CurrencyFormatter.format(item.subtotal)}',
                  style: const TextStyle(
                    color: AppColors.brandDark,
                    fontWeight: FontWeight.w600,
                    fontSize: AppDimens.fontS,
                  ),
                ),
              ],
            ),
          ),

          // Kontrol Kuantitas (- Qty +) & Hapus
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildQtyButton(
                icon: Icons.remove,
                onTap: onDecrement,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  item.jumlah.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppDimens.fontM,
                  ),
                ),
              ),
              _buildQtyButton(
                icon: Icons.add,
                onTap: onIncrement,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                tooltip: 'Hapus',
                onPressed: onRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQtyButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16, color: AppColors.brandDark),
      ),
    );
  }
}

