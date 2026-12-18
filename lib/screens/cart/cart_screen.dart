import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../constants/app_strings.dart';
import '../../config/app_routes.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/cart/cart_item_tile.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/app_dialog.dart';

/// Halaman Keranjang Belanja Dapur Luna
/// Disimpan di Local Storage (Hive)
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _handleProceedToCheckout(BuildContext context) async {
    final auth = context.read<AuthProvider>();

    if (!auth.isLoggedIn) {
      // User masih Guest -> Arahkan login dengan flag fromCheckout: true
      final loggedIn = await Navigator.of(context).pushNamed(
        AppRoutes.login,
        arguments: {'fromCheckout': true},
      );

      // Jika berhasil login, langsung arahkan ke Checkout
      if (loggedIn == true && context.mounted) {
        Navigator.of(context).pushNamed(AppRoutes.checkout);
      }
    } else {
      // Sudah login -> langsung buka Checkout
      Navigator.of(context).pushNamed(AppRoutes.checkout);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = cart.items;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.cart),
        actions: [
          if (!cart.isEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.textPrimary),
              tooltip: AppStrings.clearCart,
              onPressed: () async {
                final confirm = await AppDialog.showConfirmation(
                  context: context,
                  title: 'Kosongkan Keranjang',
                  message: 'Yakin ingin menghapus semua produk dari keranjang belanja?',
                  confirmText: 'Kosongkan',
                  isDestructive: true,
                );
                if (confirm == true) {
                  await cart.clearCart();
                }
              },
            ),
        ],
      ),
      body: cart.isEmpty
          ? _buildEmptyState(context)
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppDimens.paddingL),
                    itemCount: items.length,
                    itemBuilder: (ctx, index) {
                      final item = items[index];
                      return CartItemTile(
                        item: item,
                        onIncrement: () => cart.updateQuantity(
                          item.productId,
                          item.jumlah + 1,
                        ),
                        onDecrement: () => cart.updateQuantity(
                          item.productId,
                          item.jumlah - 1,
                        ),
                        onRemove: () => cart.removeFromCart(item.productId),
                      );
                    },
                  ),
                ),

                // Sticky Bottom Bar Ringkasan Checkout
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total (${cart.itemCount} item)',
                              style: const TextStyle(
                                fontSize: AppDimens.fontM,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(cart.totalHarga),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.brandDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimens.paddingL),
                        CustomButton(
                          text: AppStrings.checkout,
                          icon: Icons.shopping_cart_checkout_rounded,
                          onPressed: () => _handleProceedToCheckout(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.paddingXXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.remove_shopping_cart_outlined,
                size: 56,
                color: AppColors.brand,
              ),
            ),
            const SizedBox(height: AppDimens.paddingL),
            Text(
              AppStrings.cartEmpty,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.cartEmptySubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: AppDimens.paddingXXL),
            CustomButton(
              text: 'Jelajahi Katalog',
              icon: Icons.storefront_outlined,
              width: 220,
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.catalog);
              },
            ),
          ],
        ),
      ),
    );
  }
}
