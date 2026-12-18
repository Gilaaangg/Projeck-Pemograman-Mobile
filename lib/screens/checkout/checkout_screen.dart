import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../constants/app_strings.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/validators.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/app_dialog.dart';

/// Halaman Checkout Pemesanan Dapur Luna
/// Mengimplementasikan aturan bisnis:
/// 1. Jenis Pesanan: Langsung (100%) vs Pre-Order (DP 50%)
/// 2. Rumus DP: ceil(total * dp_persen / 100), sisa = total - dp
/// 3. Snapshot seluruh harga item keranjang
/// 4. Integrasi Midtrans Snap
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  OrderType _jenisPesanan = OrderType.langsung;
  DeliveryMethod _metodePengambilan = DeliveryMethod.ambilDiToko;
  final _alamatController = TextEditingController();
  final _catatanController = TextEditingController();
  final int _dpPersen = 50;

  @override
  void initState() {
    super.initState();
    // Isi otomatis alamat dari profil jika ada
    final auth = context.read<AuthProvider>();
    if (auth.userAddress != null && auth.userAddress!.isNotEmpty) {
      _alamatController.text = auth.userAddress!;
    }
  }

  @override
  void dispose() {
    _alamatController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _handleProcessOrder() async {
    if (_metodePengambilan == DeliveryMethod.diantar &&
        !_formKey.currentState!.validate()) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();
    final orderProv = context.read<OrderProvider>();

    if (!auth.isLoggedIn || auth.user == null) {
      AppDialog.showSnackBar(
        context,
        message: 'Kamu harus masuk terlebih dahulu untuk checkout.',
        isError: true,
      );
      Navigator.of(context).pushNamed(
        AppRoutes.login,
        arguments: {'fromCheckout': true},
      );
      return;
    }

    if (cart.isEmpty) {
      AppDialog.showSnackBar(
        context,
        message: 'Keranjang belanja masih kosong.',
        isError: true,
      );
      return;
    }

    // 1. Buat pesanan di Firestore
    final order = await orderProv.checkoutOrder(
      userId: auth.user!.uid,
      items: cart.items,
      jenisPesanan: _jenisPesanan,
      metodePengambilan: _metodePengambilan,
      alamatPengiriman: _metodePengambilan == DeliveryMethod.diantar
          ? _alamatController.text.trim()
          : null,
      catatan: _catatanController.text.trim().isNotEmpty
          ? _catatanController.text.trim()
          : null,
      dpPersen: _dpPersen,
    );

    if (!mounted) return;

    if (order != null) {
      // 2. Kosongkan keranjang belanja
      await cart.clearCart();

      // 3. Request pembayaran Midtrans
      final paymentType = order.isPreOrder ? 'DP' : 'LUNAS';
      final paymentResponse = await orderProv.requestMidtransPayment(
        order: order,
        paymentType: paymentType,
        customerName: auth.userDisplayName,
        customerEmail: auth.userEmail,
        customerPhone: auth.userPhone,
      );

      if (!mounted) return;

      AppDialog.showSnackBar(context, message: AppStrings.orderCreated);

      // 4. Buka halaman pembayaran Midtrans Snap
      if (paymentResponse != null && paymentResponse.snapUrl.isNotEmpty) {
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.payment,
          arguments: {
            'snapUrl': paymentResponse.snapUrl,
            'orderId': order.id,
            'midtransOrderId': paymentResponse.midtransOrderId,
          },
        );
      } else {
        // Fallback langsung ke detail pesanan jika URL tidak tersedia
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.orderDetail,
          arguments: order.id,
        );
      }
    } else if (orderProv.error != null) {
      AppDialog.showSnackBar(context, message: orderProv.error!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final orderProv = context.watch<OrderProvider>();

    final int total = cart.totalHarga;
    final int dp = CurrencyFormatter.hitungDp(total, _dpPersen);
    final int sisa = CurrencyFormatter.hitungSisa(total, dp);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Checkout Pesanan'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimens.paddingL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Pilihan Jenis Pesanan ───
              _buildSectionTitle('Jenis Pesanan'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildChoiceCard(
                      title: 'Pesanan Langsung',
                      subtitle: 'Bayar 100% lunas di awal',
                      icon: Icons.flash_on_rounded,
                      isSelected: _jenisPesanan == OrderType.langsung,
                      onTap: () => setState(() => _jenisPesanan = OrderType.langsung),
                    ),
                  ),
                  const SizedBox(width: AppDimens.paddingM),
                  Expanded(
                    child: _buildChoiceCard(
                      title: 'Pre-Order',
                      subtitle: 'DP 50% + Pelunasan sisa',
                      icon: Icons.calendar_month_rounded,
                      isSelected: _jenisPesanan == OrderType.preOrder,
                      onTap: () => setState(() => _jenisPesanan = OrderType.preOrder),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.paddingXXL),

              // ─── Pilihan Metode Pengambilan ───
              _buildSectionTitle('Metode Pengambilan'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildChoiceCard(
                      title: 'Ambil di Toko',
                      subtitle: 'Dapur Luna Natar',
                      icon: Icons.storefront_rounded,
                      isSelected: _metodePengambilan == DeliveryMethod.ambilDiToko,
                      onTap: () => setState(() => _metodePengambilan = DeliveryMethod.ambilDiToko),
                    ),
                  ),
                  const SizedBox(width: AppDimens.paddingM),
                  Expanded(
                    child: _buildChoiceCard(
                      title: 'Diantar',
                      subtitle: 'Kirim ke alamatmu',
                      icon: Icons.delivery_dining_rounded,
                      isSelected: _metodePengambilan == DeliveryMethod.diantar,
                      onTap: () => setState(() => _metodePengambilan = DeliveryMethod.diantar),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.paddingXXL),

              // ─── Input Alamat jika Diantar ───
              if (_metodePengambilan == DeliveryMethod.diantar) ...[
                _buildSectionTitle('Alamat Pengiriman'),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _alamatController,
                  hint: 'Masukkan alamat lengkap beserta patokan rumahmu...',
                  prefixIcon: Icons.location_on_outlined,
                  maxLines: 2,
                  validator: Validators.address,
                ),
                const SizedBox(height: AppDimens.paddingXXL),
              ],

              // ─── Catatan Pesanan ───
              _buildSectionTitle('Catatan Tambahan (Opsional)'),
              const SizedBox(height: 8),
              CustomTextField(
                controller: _catatanController,
                hint: 'Contoh: Jangan terlalu manis, ucapan ulang tahun...',
                prefixIcon: Icons.edit_note_rounded,
                maxLines: 2,
              ),
              const SizedBox(height: AppDimens.paddingXXL),

              // ─── Ringkasan Item Pesanan ───
              _buildSectionTitle('Daftar Produk (${cart.itemCount} pcs)'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(AppDimens.paddingL),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppDimens.radiusL),
                ),
                child: Column(
                  children: cart.items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.jumlah}x ${item.namaProduk}',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(item.subtotal),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: AppDimens.paddingXXL),

              // ─── Rincian Pembayaran Sesuai Aturan DP ───
              _buildSectionTitle('Rincian Pembayaran'),
              const SizedBox(height: 8),
              Container(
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
                  children: [
                    _buildPriceRow('Total Pesanan', CurrencyFormatter.format(total)),
                    if (_jenisPesanan == OrderType.preOrder) ...[
                      const Divider(height: 20),
                      _buildPriceRow(
                        'DP ($_dpPersen%) - Bayar Sekarang',
                        CurrencyFormatter.format(dp),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 8),
                      _buildPriceRow(
                        'Sisa Pembayaran (Pelunasan)',
                        CurrencyFormatter.format(sisa),
                        color: AppColors.textSecondary,
                      ),
                    ] else ...[
                      const Divider(height: 20),
                      _buildPriceRow(
                        'Total Bayar Sekarang',
                        CurrencyFormatter.format(total),
                        isHighlight: true,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.paddingXXL),

              // ─── Tombol Proses Pesanan & Bayar ───
              CustomButton(
                text: _jenisPesanan == OrderType.preOrder
                    ? 'Bayar DP Sekarang • ${CurrencyFormatter.format(dp)}'
                    : 'Bayar Sekarang • ${CurrencyFormatter.format(total)}',
                icon: Icons.payment_rounded,
                isLoading: orderProv.isLoading,
                onPressed: _handleProcessOrder,
              ),
              const SizedBox(height: AppDimens.paddingXXL),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: AppDimens.fontL,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildChoiceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
      child: Container(
        padding: const EdgeInsets.all(AppDimens.paddingL),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceVariant : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.button : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppDimens.radiusL),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.button : AppColors.textSecondary,
              size: 26,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: AppDimens.fontM,
                color: isSelected ? AppColors.button : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(
    String label,
    String value, {
    bool isHighlight = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isHighlight ? AppDimens.fontL : AppDimens.fontM,
            fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
            color: color ?? AppColors.textPrimary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isHighlight ? 18 : AppDimens.fontM,
            fontWeight: FontWeight.bold,
            color: isHighlight ? AppColors.button : (color ?? AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
