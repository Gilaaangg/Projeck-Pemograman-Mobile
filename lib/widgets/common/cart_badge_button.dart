import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../config/app_routes.dart';
import '../../providers/cart_provider.dart';

/// Tombol ikon keranjang dengan badge jumlah barang
class CartBadgeButton extends StatelessWidget {
  final Color? color;

  const CartBadgeButton({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final count = cart.itemCount;

    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          icon: Icon(
            Icons.shopping_bag_outlined,
            color: color ?? AppColors.textPrimary,
          ),
          tooltip: 'Keranjang',
          onPressed: () {
            Navigator.of(context).pushNamed(AppRoutes.cart);
          },
        ),
        if (count > 0)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppColors.button,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                count > 99 ? '99+' : count.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

