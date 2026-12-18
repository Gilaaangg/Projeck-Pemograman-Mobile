/// Enum untuk peran pengguna
/// Disimpan di Firestore (bukan hanya Firebase Auth custom claims)
enum UserRole {
  pelanggan('pelanggan'),
  admin('admin');

  const UserRole(this.value);
  final String value;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.value == value,
      orElse: () => UserRole.pelanggan,
    );
  }
}

/// Enum untuk kategori produk
enum ProductCategory {
  rotBasah('roti_basah', 'Roti Basah'),
  rotiKering('roti_kering', 'Roti Kering');

  const ProductCategory(this.value, this.label);
  final String value;
  final String label;

  static ProductCategory fromString(String value) {
    return ProductCategory.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProductCategory.rotBasah,
    );
  }
}

/// Enum untuk jenis pesanan
enum OrderType {
  langsung('langsung', 'Langsung'),
  preOrder('pre_order', 'Pre-Order');

  const OrderType(this.value, this.label);
  final String value;
  final String label;

  static OrderType fromString(String value) {
    return OrderType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => OrderType.langsung,
    );
  }
}

/// Enum untuk metode pengambilan
enum DeliveryMethod {
  ambilDiToko('ambil_di_toko', 'Ambil di Toko'),
  diantar('diantar', 'Diantar');

  const DeliveryMethod(this.value, this.label);
  final String value;
  final String label;

  static DeliveryMethod fromString(String value) {
    return DeliveryMethod.values.firstWhere(
      (e) => e.value == value,
      orElse: () => DeliveryMethod.ambilDiToko,
    );
  }
}

/// Enum untuk status pesanan (terpisah dari status pembayaran!)
enum OrderStatus {
  menungguPembayaran('menunggu_pembayaran', 'Menunggu Pembayaran'),
  diproses('diproses', 'Diproses'),
  siapDiambil('siap_diambil', 'Siap Diambil'),
  dikirim('dikirim', 'Dikirim'),
  selesai('selesai', 'Selesai'),
  dibatalkan('dibatalkan', 'Dibatalkan');

  const OrderStatus(this.value, this.label);
  final String value;
  final String label;

  static OrderStatus fromString(String value) {
    return OrderStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => OrderStatus.menungguPembayaran,
    );
  }
}

/// Enum untuk status pembayaran (terpisah dari status pesanan!)
enum PaymentStatus {
  belumBayar('belum_bayar', 'Belum Bayar'),
  dpDibayar('dp_dibayar', 'DP Dibayar'),
  lunas('lunas', 'Lunas'),
  gagal('gagal', 'Gagal'),
  kadaluarsa('kadaluarsa', 'Kadaluarsa');

  const PaymentStatus(this.value, this.label);
  final String value;
  final String label;

  static PaymentStatus fromString(String value) {
    return PaymentStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PaymentStatus.belumBayar,
    );
  }
}

