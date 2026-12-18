import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_dimens.dart';
import '../../../config/app_routes.dart';
import '../../../models/enums.dart';
import '../../../models/product_model.dart';
import '../../../services/product_service.dart';
import '../../../utils/currency_formatter.dart';
import '../../../widgets/common/app_dialog.dart';

/// Halaman Pengelolaan Produk Panel Admin
/// Mendukung soft delete (aktif: false) sesuai aturan bisnis Dapur Luna
/// Fitur pencarian, filter kategori, filter status, dan ubah stok cepat
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final ProductService _productService = ProductService();
  final TextEditingController _searchController = TextEditingController();

  String _statusFilter = 'semua'; // 'semua', 'aktif', 'nonaktif'
  String _categoryFilter = 'semua'; // 'semua', 'roti_basah', 'roti_kering'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Toggle status aktif / soft delete produk
  Future<void> _toggleProductStatus(ProductModel product) async {
    final bool newActive = !product.aktif;
    if (!newActive) {
      final confirm = await AppDialog.showConfirmation(
        context: context,
        title: 'Nonaktifkan Produk',
        message:
            'Produk "${product.nama}" akan disembunyikan dari katalog pelanggan (soft delete). Data riwayat pesanan tetap tersimpan aman.',
        confirmText: 'Nonaktifkan',
        isDestructive: true,
      );
      if (confirm != true) return;
    }

    try {
      if (newActive) {
        await _productService.reactivateProduct(product.id);
      } else {
        await _productService.softDeleteProduct(product.id);
      }
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: newActive
              ? '${product.nama} berhasil diaktifkan kembali ke katalog.'
              : '${product.nama} dinonaktifkan dari katalog (soft delete).',
        );
      }
    } catch (e) {
      if (mounted) {
        AppDialog.showSnackBar(
          context,
          message: 'Gagal memperbarui status produk: $e',
          isError: true,
        );
      }
    }
  }

  /// Dialog Ubah Stok Cepat
  void _showQuickStockDialog(ProductModel product) {
    int currentStock = product.stok;
    final controller = TextEditingController(text: currentStock.toString());

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text('Atur Stok: ${product.nama}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Sesuaikan ketersediaan stok fisik di etalase Dapur Luna:',
                  style: TextStyle(fontSize: AppDimens.fontS),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      icon: const Icon(Icons.remove),
                      onPressed: currentStock > 0
                          ? () {
                              setDialogState(() {
                                currentStock--;
                                controller.text = currentStock.toString();
                              });
                            }
                          : null,
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: controller,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                        onChanged: (val) {
                          final parsed = int.tryParse(val.trim());
                          if (parsed != null && parsed >= 0) {
                            setDialogState(() => currentStock = parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        setDialogState(() {
                          currentStock++;
                          controller.text = currentStock.toString();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Satuan: pcs',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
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
                  final newStock = int.tryParse(controller.text.trim()) ?? currentStock;
                  if (newStock < 0) return;
                  Navigator.of(ctx).pop();
                  try {
                    await _productService.updateStock(product.id, newStock);
                    if (mounted) {
                      AppDialog.showSnackBar(
                        context,
                        message: 'Stok ${product.nama} diubah jadi $newStock pcs',
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      AppDialog.showSnackBar(
                        context,
                        message: 'Gagal mengubah stok: $e',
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
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola Produk & Stok'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).pushNamed(AppRoutes.adminProductForm);
        },
        backgroundColor: AppColors.brand,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Produk', style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          // ─── Search Bar ───
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.paddingL,
              AppDimens.paddingM,
              AppDimens.paddingL,
              AppDimens.paddingXS,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama produk...',
                prefixIcon: const Icon(Icons.search, color: AppColors.brand),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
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

          // ─── Filter Status & Kategori Chips ───
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL, vertical: 6),
            child: Row(
              children: [
                _buildFilterChip('Semua Status', 'semua', _statusFilter, (val) {
                  setState(() => _statusFilter = val);
                }),
                const SizedBox(width: 6),
                _buildFilterChip('Aktif', 'aktif', _statusFilter, (val) {
                  setState(() => _statusFilter = val);
                }),
                const SizedBox(width: 6),
                _buildFilterChip('Non-Aktif', 'nonaktif', _statusFilter, (val) {
                  setState(() => _statusFilter = val);
                }),
                const SizedBox(width: 12),
                Container(width: 1, height: 20, color: Colors.grey.shade300),
                const SizedBox(width: 12),
                _buildFilterChip('Semua Kategori', 'semua', _categoryFilter, (val) {
                  setState(() => _categoryFilter = val);
                }),
                const SizedBox(width: 6),
                _buildFilterChip('Roti Basah', 'roti_basah', _categoryFilter, (val) {
                  setState(() => _categoryFilter = val);
                }),
                const SizedBox(width: 6),
                _buildFilterChip('Roti Kering', 'roti_kering', _categoryFilter, (val) {
                  setState(() => _categoryFilter = val);
                }),
              ],
            ),
          ),

          // ─── Stream Daftar Produk dari Firebase ───
          Expanded(
            child: StreamBuilder<List<ProductModel>>(
              stream: _productService.getAllProductsStreamAdmin(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.brand));
                }

                var products = snapshot.data ?? [];

                // Filter Status
                if (_statusFilter == 'aktif') {
                  products = products.where((p) => p.aktif).toList();
                } else if (_statusFilter == 'nonaktif') {
                  products = products.where((p) => !p.aktif).toList();
                }

                // Filter Kategori
                if (_categoryFilter == 'roti_basah') {
                  products = products
                      .where((p) => p.kategori == ProductCategory.rotBasah)
                      .toList();
                } else if (_categoryFilter == 'roti_kering') {
                  products = products
                      .where((p) => p.kategori == ProductCategory.rotiKering)
                      .toList();
                }

                // Filter Query Pencarian
                if (_searchQuery.isNotEmpty) {
                  products = products.where((p) {
                    return p.nama.toLowerCase().contains(_searchQuery) ||
                        p.deskripsi.toLowerCase().contains(_searchQuery);
                  }).toList();
                }

                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off_rounded, size: 54, color: AppColors.textHint),
                        const SizedBox(height: 12),
                        const Text(
                          'Tidak ada produk yang cocok.',
                          style: TextStyle(
                            fontSize: AppDimens.fontM,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Coba gunakan kata kunci pencarian lain'
                              : 'Tambahkan produk baru dengan tombol di bawah',
                          style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.paddingL,
                    AppDimens.paddingM,
                    AppDimens.paddingL,
                    80, // Ruang untuk FAB
                  ),
                  itemCount: products.length,
                  itemBuilder: (ctx, index) {
                    final product = products[index];
                    final bool isLowStock = product.stok <= 5;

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
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: product.gambarUrl != null && product.gambarUrl!.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: product.gambarUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Container(
                                        color: AppColors.surfaceVariant,
                                        child: const Center(
                                          child: SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.brand,
                                            ),
                                          ),
                                        ),
                                      ),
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

                          // Rincian Produk
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        product.nama,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppDimens.fontM,
                                          color: product.aktif
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                          decoration: product.aktif
                                              ? null
                                              : TextDecoration.lineThrough,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: product.aktif
                                            ? Colors.green.shade50
                                            : Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: product.aktif
                                              ? Colors.green.shade300
                                              : Colors.red.shade300,
                                        ),
                                      ),
                                      child: Text(
                                        product.aktif ? 'Aktif' : 'Nonaktif',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: product.aktif
                                              ? Colors.green.shade800
                                              : Colors.red.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${product.kategori.label} • ${CurrencyFormatter.format(product.harga)}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),

                                // Stok Chip & Aksi Cepat Stok
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () => _showQuickStockDialog(product),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: product.stok == 0
                                              ? Colors.red.shade100
                                              : isLowStock
                                                  ? Colors.orange.shade100
                                                  : AppColors.surfaceVariant,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.inventory_2_outlined,
                                              size: 12,
                                              color: product.stok == 0
                                                  ? Colors.red.shade900
                                                  : isLowStock
                                                      ? Colors.orange.shade900
                                                      : AppColors.brandDark,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Stok: ${product.stok} pcs',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: product.stok == 0
                                                    ? Colors.red.shade900
                                                    : isLowStock
                                                        ? Colors.orange.shade900
                                                        : AppColors.brandDark,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.edit, size: 10, color: AppColors.textSecondary),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Tombol Edit
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, color: AppColors.brand),
                            tooltip: 'Ubah Data Produk',
                            onPressed: () {
                              Navigator.of(context).pushNamed(
                                AppRoutes.adminProductForm,
                                arguments: product.id,
                              );
                            },
                          ),

                          // Tombol Toggle Soft Delete
                          IconButton(
                            icon: Icon(
                              product.aktif ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: product.aktif ? AppColors.textSecondary : AppColors.error,
                            ),
                            tooltip: product.aktif ? 'Nonaktifkan Produk (Soft Delete)' : 'Aktifkan Produk',
                            onPressed: () => _toggleProductStatus(product),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String value,
    String selectedValue,
    ValueChanged<String> onSelected,
  ) {
    final bool isSelected = value == selectedValue;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.button,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 11,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.button : AppColors.border,
      ),
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onSelected(value),
    );
  }
}
