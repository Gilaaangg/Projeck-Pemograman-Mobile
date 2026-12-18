import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums.dart';

/// Model data pesanan di Firestore
/// Collection: orders
///
/// PENTING:
/// - status_pesanan dan status_pembayaran DIPISAH
/// - Semua harga disalin ke order_items saat pesanan dibuat
/// - Order ID format: DL-XXXX (auto increment)
/// - Midtrans Order ID: DL-XXXX-DP atau DL-XXXX-LUNAS
class OrderModel {
  final String id;
  final String userId;
  final String nomorPesanan;       // DL-0001, DL-0002, dst.
  final OrderType jenisPesanan;
  final DeliveryMethod metodePengambilan;
  final String? alamatPengiriman;
  final String? catatan;
  final int totalHarga;
  final int? jumlahDp;            // ceil(total * dp_persen / 100)
  final int? sisaPembayaran;       // total - jumlah_dp
  final int dpPersen;
  final OrderStatus statusPesanan;
  final PaymentStatus statusPembayaran;
  final String? midtransOrderIdDp;    // DL-XXXX-DP
  final String? midtransOrderIdLunas; // DL-XXXX-LUNAS
  final String? snapUrlDp;
  final String? snapUrlLunas;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? paidAt;
  final DateTime? dpPaidAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final DateTime? expiredAt;

  // Sub-collection items (loaded separately)
  final List<OrderItemModel>? items;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.nomorPesanan,
    required this.jenisPesanan,
    required this.metodePengambilan,
    this.alamatPengiriman,
    this.catatan,
    required this.totalHarga,
    this.jumlahDp,
    this.sisaPembayaran,
    this.dpPersen = 50,
    required this.statusPesanan,
    required this.statusPembayaran,
    this.midtransOrderIdDp,
    this.midtransOrderIdLunas,
    this.snapUrlDp,
    this.snapUrlLunas,
    required this.createdAt,
    required this.updatedAt,
    this.paidAt,
    this.dpPaidAt,
    this.completedAt,
    this.cancelledAt,
    this.expiredAt,
    this.items,
  });

  /// Buat dari Firestore document
  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      userId: data['user_id'] ?? '',
      nomorPesanan: data['nomor_pesanan'] ?? '',
      jenisPesanan: OrderType.fromString(data['jenis_pesanan'] ?? 'langsung'),
      metodePengambilan:
          DeliveryMethod.fromString(data['metode_pengambilan'] ?? 'ambil_di_toko'),
      alamatPengiriman: data['alamat_pengiriman'],
      catatan: data['catatan'],
      totalHarga: (data['total_harga'] ?? 0) as int,
      jumlahDp: data['jumlah_dp'] as int?,
      sisaPembayaran: data['sisa_pembayaran'] as int?,
      dpPersen: (data['dp_persen'] ?? 50) as int,
      statusPesanan:
          OrderStatus.fromString(data['status_pesanan'] ?? 'menunggu_pembayaran'),
      statusPembayaran:
          PaymentStatus.fromString(data['status_pembayaran'] ?? 'belum_bayar'),
      midtransOrderIdDp: data['midtrans_order_id_dp'],
      midtransOrderIdLunas: data['midtrans_order_id_lunas'],
      snapUrlDp: data['snap_url_dp'],
      snapUrlLunas: data['snap_url_lunas'],
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paidAt: (data['paid_at'] as Timestamp?)?.toDate(),
      dpPaidAt: (data['dp_paid_at'] as Timestamp?)?.toDate(),
      completedAt: (data['completed_at'] as Timestamp?)?.toDate(),
      cancelledAt: (data['cancelled_at'] as Timestamp?)?.toDate(),
      expiredAt: (data['expired_at'] as Timestamp?)?.toDate(),
    );
  }

  /// Konversi ke Map untuk Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'user_id': userId,
      'nomor_pesanan': nomorPesanan,
      'jenis_pesanan': jenisPesanan.value,
      'metode_pengambilan': metodePengambilan.value,
      'alamat_pengiriman': alamatPengiriman,
      'catatan': catatan,
      'total_harga': totalHarga,
      'jumlah_dp': jumlahDp,
      'sisa_pembayaran': sisaPembayaran,
      'dp_persen': dpPersen,
      'status_pesanan': statusPesanan.value,
      'status_pembayaran': statusPembayaran.value,
      'midtrans_order_id_dp': midtransOrderIdDp,
      'midtrans_order_id_lunas': midtransOrderIdLunas,
      'snap_url_dp': snapUrlDp,
      'snap_url_lunas': snapUrlLunas,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
      'paid_at': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      'dp_paid_at': dpPaidAt != null ? Timestamp.fromDate(dpPaidAt!) : null,
      'completed_at':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'cancelled_at':
          cancelledAt != null ? Timestamp.fromDate(cancelledAt!) : null,
      'expired_at': expiredAt != null ? Timestamp.fromDate(expiredAt!) : null,
    };
  }

  /// Copy with
  OrderModel copyWith({
    OrderStatus? statusPesanan,
    PaymentStatus? statusPembayaran,
    String? midtransOrderIdDp,
    String? midtransOrderIdLunas,
    String? snapUrlDp,
    String? snapUrlLunas,
    DateTime? updatedAt,
    DateTime? paidAt,
    DateTime? dpPaidAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    DateTime? expiredAt,
    List<OrderItemModel>? items,
  }) {
    return OrderModel(
      id: id,
      userId: userId,
      nomorPesanan: nomorPesanan,
      jenisPesanan: jenisPesanan,
      metodePengambilan: metodePengambilan,
      alamatPengiriman: alamatPengiriman,
      catatan: catatan,
      totalHarga: totalHarga,
      jumlahDp: jumlahDp,
      sisaPembayaran: sisaPembayaran,
      dpPersen: dpPersen,
      statusPesanan: statusPesanan ?? this.statusPesanan,
      statusPembayaran: statusPembayaran ?? this.statusPembayaran,
      midtransOrderIdDp: midtransOrderIdDp ?? this.midtransOrderIdDp,
      midtransOrderIdLunas:
          midtransOrderIdLunas ?? this.midtransOrderIdLunas,
      snapUrlDp: snapUrlDp ?? this.snapUrlDp,
      snapUrlLunas: snapUrlLunas ?? this.snapUrlLunas,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      paidAt: paidAt ?? this.paidAt,
      dpPaidAt: dpPaidAt ?? this.dpPaidAt,
      completedAt: completedAt ?? this.completedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      expiredAt: expiredAt ?? this.expiredAt,
      items: items ?? this.items,
    );
  }

  bool get isPreOrder => jenisPesanan == OrderType.preOrder;
  bool get isLangsung => jenisPesanan == OrderType.langsung;
  bool get isDiantar => metodePengambilan == DeliveryMethod.diantar;
  bool get perluLunasan =>
      isPreOrder && statusPembayaran == PaymentStatus.dpDibayar;
}

/// Model item pesanan (subcollection: orders/{orderId}/order_items)
///
/// PENTING: Harga produk DISALIN saat pesanan dibuat
/// agar tidak berubah jika harga produk diupdate
class OrderItemModel {
  final String id;
  final String productId;
  final String namaProduk;    // disalin dari produk
  final int hargaSatuan;      // disalin dari produk saat order dibuat
  final int jumlah;
  final int subtotal;         // harga_satuan * jumlah
  final String? gambarUrl;    // disalin dari produk

  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.namaProduk,
    required this.hargaSatuan,
    required this.jumlah,
    required this.subtotal,
    this.gambarUrl,
  });

  /// Buat dari Firestore document
  factory OrderItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderItemModel(
      id: doc.id,
      productId: data['product_id'] ?? '',
      namaProduk: data['nama_produk'] ?? '',
      hargaSatuan: (data['harga_satuan'] ?? 0) as int,
      jumlah: (data['jumlah'] ?? 0) as int,
      subtotal: (data['subtotal'] ?? 0) as int,
      gambarUrl: data['gambar_url'],
    );
  }

  /// Konversi ke Map untuk Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'product_id': productId,
      'nama_produk': namaProduk,
      'harga_satuan': hargaSatuan,
      'jumlah': jumlah,
      'subtotal': subtotal,
      'gambar_url': gambarUrl,
    };
  }
}

