import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';

/// Provider untuk mengelola keranjang belanja lokal menggunakan Hive
/// Sesuai aturan bisnis:
/// - Disimpan di local storage perangkat (Guest maupun Pelanggan)
/// - Saat Guest login/register di Checkout, isi keranjang tetap utuh
class CartProvider extends ChangeNotifier {
  static const String boxName = 'cart';
  Box? _box;
  final Map<String, CartItemModel> _items = {};

  CartProvider({Box? box}) {
    _box = box;
    _initCart();
  }

  // ─── Getters ───
  List<CartItemModel> get items => _items.values.toList();
  int get itemCount => _items.values.fold(0, (total, item) => total + item.jumlah);
  int get uniqueItemCount => _items.length;
  bool get isEmpty => _items.isEmpty;

  int get totalHarga =>
      _items.values.fold(0, (total, item) => total + item.subtotal);

  bool isInCart(String productId) => _items.containsKey(productId);

  int getItemQuantity(String productId) => _items[productId]?.jumlah ?? 0;

  /// Inisialisasi keranjang dari local storage Hive
  Future<void> _initCart() async {
    try {
      if (_box == null) {
        if (Hive.isBoxOpen(boxName)) {
          _box = Hive.box(boxName);
        } else {
          try {
            _box = await Hive.openBox(boxName);
          } catch (e) {
            debugPrint('Hive box open skipped/handled: $e');
          }
        }
      }

      if (_box != null) {
        _items.clear();
        for (final key in _box!.keys) {
          final val = _box!.get(key);
          if (val is Map) {
            final item = CartItemModel.fromMap(Map<String, dynamic>.from(val));
            _items[item.productId] = item;
          }
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading cart from Hive: $e');
    }
  }

  /// Tambah produk ke keranjang
  Future<void> addToCart(ProductModel product, {int quantity = 1}) async {
    if (quantity <= 0) return;

    if (_items.containsKey(product.id)) {
      final existing = _items[product.id]!;
      final newQty = existing.jumlah + quantity;
      // Jangan melebihi stok yang tersedia
      final safeQty = newQty > product.stok ? product.stok : newQty;
      _items[product.id] = existing.copyWith(jumlah: safeQty);
    } else {
      final safeQty = quantity > product.stok ? product.stok : quantity;
      _items[product.id] = CartItemModel(
        productId: product.id,
        namaProduk: product.nama,
        hargaSatuan: product.harga,
        jumlah: safeQty,
        gambarUrl: product.gambarUrl,
        kategori: product.kategori.value,
      );
    }

    await _saveToStorage();
    notifyListeners();
  }

  /// Update jumlah kuantitas produk tertentu
  Future<void> updateQuantity(String productId, int newQuantity, {int? maxStock}) async {
    if (!_items.containsKey(productId)) return;

    if (newQuantity <= 0) {
      await removeFromCart(productId);
      return;
    }

    final existing = _items[productId]!;
    int effectiveQty = newQuantity;
    if (maxStock != null && effectiveQty > maxStock) {
      effectiveQty = maxStock;
    }

    _items[productId] = existing.copyWith(jumlah: effectiveQty);
    await _saveToStorage();
    notifyListeners();
  }

  /// Hapus 1 item dari keranjang
  Future<void> removeFromCart(String productId) async {
    if (_items.containsKey(productId)) {
      _items.remove(productId);
      if (_box != null && _box!.isOpen) {
        await _box!.delete(productId);
      }
      notifyListeners();
    }
  }

  /// Kosongkan seluruh isi keranjang (setelah pesanan berhasil dibuat)
  Future<void> clearCart() async {
    _items.clear();
    if (_box != null && _box!.isOpen) {
      await _box!.clear();
    }
    notifyListeners();
  }

  /// Simpan seluruh data ke box Hive
  Future<void> _saveToStorage() async {
    if (_box == null || !_box!.isOpen) return;
    try {
      final Map<String, dynamic> dataToSave = {};
      for (final entry in _items.entries) {
        dataToSave[entry.key] = entry.value.toMap();
      }
      await _box!.putAll(dataToSave);
    } catch (e) {
      debugPrint('Error saving cart to Hive: $e');
    }
  }
}
