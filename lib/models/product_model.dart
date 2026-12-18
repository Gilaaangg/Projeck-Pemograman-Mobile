import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums.dart';

/// Model data produk di Firestore
/// Collection: products
///
/// Produk yang pernah dipesan tidak boleh dihapus permanen
/// → gunakan soft delete dengan field `aktif: false`
class ProductModel {
  final String id;
  final String nama;
  final String deskripsi;
  final int harga;
  final ProductCategory kategori;
  final String? gambarUrl;
  final int stok;
  final bool aktif; // soft delete: false = nonaktif/dihapus
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.nama,
    required this.deskripsi,
    required this.harga,
    required this.kategori,
    this.gambarUrl,
    required this.stok,
    this.aktif = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Buat dari Firestore document
  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      nama: data['nama'] ?? '',
      deskripsi: data['deskripsi'] ?? '',
      harga: (data['harga'] ?? 0) as int,
      kategori: ProductCategory.fromString(data['kategori'] ?? 'roti_basah'),
      gambarUrl: data['gambar_url'],
      stok: (data['stok'] ?? 0) as int,
      aktif: data['aktif'] ?? true,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Konversi ke Map untuk Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'nama': nama,
      'deskripsi': deskripsi,
      'harga': harga,
      'kategori': kategori.value,
      'gambar_url': gambarUrl,
      'stok': stok,
      'aktif': aktif,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  /// Copy with
  ProductModel copyWith({
    String? nama,
    String? deskripsi,
    int? harga,
    ProductCategory? kategori,
    String? gambarUrl,
    int? stok,
    bool? aktif,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id,
      nama: nama ?? this.nama,
      deskripsi: deskripsi ?? this.deskripsi,
      harga: harga ?? this.harga,
      kategori: kategori ?? this.kategori,
      gambarUrl: gambarUrl ?? this.gambarUrl,
      stok: stok ?? this.stok,
      aktif: aktif ?? this.aktif,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get tersedia => aktif && stok > 0;
}

