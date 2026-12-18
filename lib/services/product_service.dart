import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../config/firebase_config.dart';
import '../models/enums.dart';
import '../models/product_model.dart';
import 'seed_service.dart';

/// Service untuk operasi koleksi Firestore: `products`
///
/// Aturan bisnis:
/// - Produk yang pernah dipesan TIDAK BOLEH dihapus permanen dari database
/// - Menggunakan soft delete via field `aktif: false`
/// - Pelanggan & Guest hanya melihat produk dengan `aktif == true`
/// - Admin dapat melihat semua produk (aktif maupun non-aktif)
class ProductService {
  final FirebaseFirestore? _firestore;

  ProductService({FirebaseFirestore? firestore})
      : _firestore = firestore ??
            (Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null);

  CollectionReference<Map<String, dynamic>>? get _productsRef =>
      _firestore?.collection(FirebaseConfig.productsCollection);

  // ═══════════════════════════════════════════════════════════
  // SISI PELANGGAN & GUEST (Katalog)
  // ═══════════════════════════════════════════════════════════

  /// Stream daftar produk aktif untuk katalog pelanggan
  Stream<List<ProductModel>> getActiveProductsStream({ProductCategory? category}) {
    if (_productsRef == null) {
      return Stream.value(_getFallbackProducts(category: category));
    }

    Query<Map<String, dynamic>> query = _productsRef!.where('aktif', isEqualTo: true);

    if (category != null) {
      query = query.where('kategori', isEqualTo: category.value);
    }

    // Urutkan di memori agar Firestore tidak memerlukan index komposit manual
    return query.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
      list.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
      return list;
    });
  }

  /// Ambil daftar produk aktif (sekali ambil / Future)
  Future<List<ProductModel>> getActiveProducts({ProductCategory? category}) async {
    if (_productsRef == null) {
      return _getFallbackProducts(category: category);
    }

    try {
      Query<Map<String, dynamic>> query = _productsRef!.where('aktif', isEqualTo: true);

      if (category != null) {
        query = query.where('kategori', isEqualTo: category.value);
      }

      final snapshot = await query.get();
      final list = snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
      list.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
      return list;
    } catch (e) {
      return _getFallbackProducts(category: category);
    }
  }

  /// Ambil detail 1 produk berdasarkan ID
  Future<ProductModel?> getProductById(String id) async {
    if (_productsRef == null) {
      final list = _getFallbackProducts();
      try {
        return list.firstWhere((p) => p.id == id);
      } catch (_) {
        return null;
      }
    }

    try {
      final doc = await _productsRef!.doc(id).get();
      if (!doc.exists) return null;
      return ProductModel.fromFirestore(doc);
    } catch (e) {
      rethrow;
    }
  }

  /// Stream detail 1 produk secara realtime
  Stream<ProductModel?> getProductStream(String id) {
    if (_productsRef == null) {
      return Stream.value(getProductById(id) as dynamic);
    }

    return _productsRef!.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ProductModel.fromFirestore(doc);
    });
  }

  // ═══════════════════════════════════════════════════════════
  // SISI ADMIN (Pengelolaan Produk)
  // ═══════════════════════════════════════════════════════════

  /// Stream semua produk untuk panel admin (termasuk yang non-aktif)
  Stream<List<ProductModel>> getAllProductsStreamAdmin() {
    if (_productsRef == null) {
      return Stream.value(_getFallbackProducts());
    }

    return _productsRef!
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
    });
  }

  /// Tambah produk baru
  Future<String> addProduct(ProductModel product) async {
    if (_productsRef == null) return 'local_id';

    try {
      final now = DateTime.now();
      final docRef = _productsRef!.doc();

      final newProduct = product.copyWith(
        aktif: true,
        updatedAt: now,
      );

      final map = newProduct.toFirestore();
      map['created_at'] = Timestamp.fromDate(now);

      await docRef.set(map);
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Perbarui data produk
  Future<void> updateProduct(ProductModel product) async {
    if (_productsRef == null) return;
    try {
      final map = product.toFirestore();
      map['updated_at'] = FieldValue.serverTimestamp();

      await _productsRef!.doc(product.id).update(map);
    } catch (e) {
      rethrow;
    }
  }

  /// Soft delete produk (menonaktifkan, BUKAN menghapus permanen)
  Future<void> softDeleteProduct(String id) async {
    if (_productsRef == null) return;
    try {
      await _productsRef!.doc(id).update({
        'aktif': false,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Mengaktifkan kembali produk yang dinonaktifkan
  Future<void> reactivateProduct(String id) async {
    if (_productsRef == null) return;
    try {
      await _productsRef!.doc(id).update({
        'aktif': true,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Perbarui stok produk secara langsung
  Future<void> updateStock(String id, int newStock) async {
    if (newStock < 0) {
      throw ArgumentError('Stok tidak boleh bernilai negatif');
    }
    if (_productsRef == null) return;
    try {
      await _productsRef!.doc(id).update({
        'stok': newStock,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Fallback produk saat Firebase belum diinisialisasi
  List<ProductModel> _getFallbackProducts({ProductCategory? category}) {
    final now = DateTime.now();
    var list = SeedService.defaultProducts.asMap().entries.map((entry) {
      final data = entry.value;
      return ProductModel(
        id: 'fallback_${entry.key}',
        nama: data['nama'] as String,
        deskripsi: data['deskripsi'] as String,
        harga: data['harga'] as int,
        kategori: ProductCategory.fromString(data['kategori'] as String),
        gambarUrl: data['gambar_url'] as String?,
        stok: data['stok'] as int,
        aktif: data['aktif'] as bool,
        createdAt: now,
        updatedAt: now,
      );
    }).toList();

    if (category != null) {
      list = list.where((p) => p.kategori == category).toList();
    }
    return list;
  }
}
