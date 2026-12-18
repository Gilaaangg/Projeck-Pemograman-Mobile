import 'dart:async';
import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../services/seed_service.dart';

/// Provider untuk katalog produk di sisi pelanggan & guest
class ProductProvider extends ChangeNotifier {
  final ProductService _productService;
  final SeedService _seedService;

  List<ProductModel> _allProducts = [];
  bool _isLoading = false;
  String? _error;
  ProductCategory? _selectedCategory;
  String _searchQuery = '';
  StreamSubscription<List<ProductModel>>? _subscription;

  ProductProvider({
    ProductService? productService,
    SeedService? seedService,
  })  : _productService = productService ?? ProductService(),
        _seedService = seedService ?? SeedService() {
    _subscribeToProducts();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  // ─── Getters ───
  bool get isLoading => _isLoading;
  String? get error => _error;
  ProductCategory? get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  /// Daftar produk yang sudah difilter kategori & kata kunci pencarian
  List<ProductModel> get filteredProducts {
    return _allProducts.where((p) {
      // 1. Filter status aktif
      if (!p.aktif) return false;

      // 2. Filter Kategori
      if (_selectedCategory != null && p.kategori != _selectedCategory) {
        return false;
      }

      // 3. Filter Pencarian Nama / Deskripsi
      if (_searchQuery.trim().isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchNama = p.nama.toLowerCase().contains(query);
        final matchDeskripsi = p.deskripsi.toLowerCase().contains(query);
        if (!matchNama && !matchDeskripsi) return false;
      }

      return true;
    }).toList();
  }

  /// Produk terlaris / unggulan untuk halaman beranda
  List<ProductModel> get featuredProducts {
    return _allProducts.where((p) => p.aktif && p.stok > 0).take(4).toList();
  }

  /// Subscribe ke stream produk aktif dari Firestore (realtime)
  void _subscribeToProducts() {
    _isLoading = true;
    _error = null;
    _subscription?.cancel();

    _subscription = _productService.getActiveProductsStream().listen(
      (products) async {
        // Jika data kosong, coba seed otomatis
        if (products.isEmpty && _allProducts.isEmpty) {
          try {
            await _seedService.seedInitialProducts();
          } catch (_) {}
        }
        _allProducts = products;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _error = 'Gagal memuat katalog produk.';
        notifyListeners();
      },
    );
  }

  /// Ambil data katalog produk dari Firestore (refresh manual)
  Future<void> loadProducts() async {
    _subscribeToProducts();
  }

  /// Ubah filter kategori
  void setCategory(ProductCategory? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  /// Ubah query pencarian
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Ambil 1 produk berdasarkan id
  ProductModel? getProductById(String id) {
    try {
      return _allProducts.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }
}

