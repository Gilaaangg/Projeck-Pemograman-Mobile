/// Model item keranjang lokal
///
/// Disimpan di Hive (local storage) — bukan di Firestore
/// Bisa diisi oleh Guest maupun Pelanggan yang sudah login
/// Setelah login dari Checkout, keranjang tetap utuh
class CartItemModel {
  final String productId;
  final String namaProduk;
  final int hargaSatuan;
  final int jumlah;
  final String? gambarUrl;
  final String kategori;

  const CartItemModel({
    required this.productId,
    required this.namaProduk,
    required this.hargaSatuan,
    required this.jumlah,
    this.gambarUrl,
    required this.kategori,
  });

  int get subtotal => hargaSatuan * jumlah;

  /// Copy with updated quantity
  CartItemModel copyWith({int? jumlah}) {
    return CartItemModel(
      productId: productId,
      namaProduk: namaProduk,
      hargaSatuan: hargaSatuan,
      jumlah: jumlah ?? this.jumlah,
      gambarUrl: gambarUrl,
      kategori: kategori,
    );
  }

  /// Konversi ke Map untuk Hive storage
  Map<String, dynamic> toMap() {
    return {
      'product_id': productId,
      'nama_produk': namaProduk,
      'harga_satuan': hargaSatuan,
      'jumlah': jumlah,
      'gambar_url': gambarUrl,
      'kategori': kategori,
    };
  }

  /// Buat dari Map (Hive storage)
  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      productId: map['product_id'] ?? '',
      namaProduk: map['nama_produk'] ?? '',
      hargaSatuan: (map['harga_satuan'] ?? 0) as int,
      jumlah: (map['jumlah'] ?? 0) as int,
      gambarUrl: map['gambar_url'],
      kategori: map['kategori'] ?? 'roti_basah',
    );
  }
}

