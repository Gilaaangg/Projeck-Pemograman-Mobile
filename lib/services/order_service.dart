import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/enums.dart';
import '../models/order_model.dart';
import '../models/cart_item_model.dart';
import '../utils/currency_formatter.dart';
import 'counter_service.dart';

/// Service untuk transaksi Firestore pada koleksi: `orders` dan subkoleksi `order_items`
class OrderService {
  final FirebaseFirestore _firestore;
  final CounterService _counterService;

  OrderService({
    FirebaseFirestore? firestore,
    CounterService? counterService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _counterService = counterService ??
            CounterService(
              firestore: firestore ?? FirebaseFirestore.instance,
            );

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _firestore.collection(FirebaseConfig.ordersCollection);

  // ═══════════════════════════════════════════════════════════
  // PEMBUATAN PESANAN (Checkout)
  // ═══════════════════════════════════════════════════════════

  /// Buat pesanan baru lengkap beserta subkoleksi `order_items`
  Future<OrderModel> createOrder({
    required String userId,
    required List<CartItemModel> items,
    required OrderType jenisPesanan,
    required DeliveryMethod metodePengambilan,
    String? alamatPengiriman,
    String? catatan,
    int dpPersen = 50,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Keranjang tidak boleh kosong saat membuat pesanan');
    }

    if (metodePengambilan == DeliveryMethod.diantar &&
        (alamatPengiriman == null || alamatPengiriman.trim().isEmpty)) {
      throw ArgumentError('Alamat pengiriman wajib diisi untuk metode antar');
    }

    // 1. Hitung total harga dari items
    final int totalHarga = items.fold(0, (acc, item) => acc + item.subtotal);

    // 2. Hitung DP & Sisa jika Pre-Order sesuai rumus baku spesifikasi
    int? jumlahDp;
    int? sisaPembayaran;
    if (jenisPesanan == OrderType.preOrder) {
      jumlahDp = CurrencyFormatter.hitungDp(totalHarga, dpPersen);
      sisaPembayaran = CurrencyFormatter.hitungSisa(totalHarga, jumlahDp);
    }

    // 3. Generate nomor pesanan atomik (DL-XXXX)
    final nomorPesanan = await _counterService.getNextOrderNumber();

    // 4. Siapkan referensi dokumen pesanan utama
    final now = DateTime.now();
    final orderId = _ordersRef.doc().id;

    final order = OrderModel(
      id: orderId,
      userId: userId,
      nomorPesanan: nomorPesanan,
      jenisPesanan: jenisPesanan,
      metodePengambilan: metodePengambilan,
      alamatPengiriman: alamatPengiriman?.trim(),
      catatan: catatan?.trim(),
      totalHarga: totalHarga,
      jumlahDp: jumlahDp,
      sisaPembayaran: sisaPembayaran,
      dpPersen: dpPersen,
      statusPesanan: OrderStatus.menungguPembayaran,
      statusPembayaran: PaymentStatus.belumBayar,
      createdAt: now,
      updatedAt: now,
    );

    // 5. Eksekusi WriteBatch: Tulis dokumen Order + Subkoleksi order_items + Kurangi Stok
    final orderDocRef = _ordersRef.doc(orderId);
    final batch = _firestore.batch();

    // Set header pesanan
    batch.set(orderDocRef, order.toFirestore());

    // Set setiap item ke subcollection orders/{orderId}/order_items
    final List<OrderItemModel> orderItems = [];
    final itemsSubcollectionRef = orderDocRef.collection(FirebaseConfig.orderItemsSubcollection);

    for (final item in items) {
      final itemDocRef = itemsSubcollectionRef.doc();
      final orderItem = OrderItemModel(
        id: itemDocRef.id,
        productId: item.productId,
        namaProduk: item.namaProduk,
        hargaSatuan: item.hargaSatuan,
        jumlah: item.jumlah,
        subtotal: item.subtotal,
        gambarUrl: item.gambarUrl,
      );

      batch.set(itemDocRef, orderItem.toFirestore());
      orderItems.add(orderItem);

      // Kurangi stok produk secara otomatis
      final productRef = _firestore
          .collection(FirebaseConfig.productsCollection)
          .doc(item.productId);
      batch.update(productRef, {
        'stok': FieldValue.increment(-item.jumlah),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    return order.copyWith(items: orderItems);
  }

  // ═══════════════════════════════════════════════════════════
  // QUERY & DETAIL PESANAN
  // ═══════════════════════════════════════════════════════════

  /// Stream daftar pesanan untuk pelanggan tertentu (riwayat pesanan)
  Stream<List<OrderModel>> getCustomerOrdersStream(String userId) {
    return _ordersRef
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();
    });
  }

  /// Ambil detail 1 pesanan lengkap dengan daftar itemnya
  Future<OrderModel?> getOrderWithItems(String orderId) async {
    try {
      final doc = await _ordersRef.doc(orderId).get();
      if (!doc.exists) return null;

      final order = OrderModel.fromFirestore(doc);

      final itemsSnapshot = await _ordersRef
          .doc(orderId)
          .collection(FirebaseConfig.orderItemsSubcollection)
          .get();

      final items = itemsSnapshot.docs
          .map((itemDoc) => OrderItemModel.fromFirestore(itemDoc))
          .toList();

      return order.copyWith(items: items);
    } catch (e) {
      rethrow;
    }
  }

  /// Stream detail 1 pesanan secara realtime (header saja, tanpa fetch order_items)
  /// Digunakan oleh Admin agar tidak terkena permission issue subcollection
  Stream<OrderModel?> getOrderStreamSimple(String orderId) {
    return _ordersRef.doc(orderId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return OrderModel.fromFirestore(doc);
    });
  }

  /// Stream detail 1 pesanan secara realtime
  Stream<OrderModel?> getOrderStream(String orderId) {
    return _ordersRef.doc(orderId).snapshots().asyncMap((doc) async {
      if (!doc.exists) return null;
      final order = OrderModel.fromFirestore(doc);

      final itemsSnapshot = await _ordersRef
          .doc(orderId)
          .collection(FirebaseConfig.orderItemsSubcollection)
          .get();

      final items = itemsSnapshot.docs
          .map((itemDoc) => OrderItemModel.fromFirestore(itemDoc))
          .toList();

      return order.copyWith(items: items);
    });
  }

  // ═══════════════════════════════════════════════════════════
  // SISI ADMIN & STATUS MANAGEMENT
  // ═══════════════════════════════════════════════════════════

  /// Stream semua pesanan untuk panel admin
  Stream<List<OrderModel>> getAllOrdersStreamAdmin({
    OrderStatus? statusPesanan,
    PaymentStatus? statusPembayaran,
  }) {
    Query<Map<String, dynamic>> query = _ordersRef;

    if (statusPesanan != null) {
      query = query.where('status_pesanan', isEqualTo: statusPesanan.value);
    }

    if (statusPembayaran != null) {
      query = query.where('status_pembayaran', isEqualTo: statusPembayaran.value);
    }

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => OrderModel.fromFirestore(doc)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Perbarui status pesanan (oleh Admin)
  /// Jika pesanan dibatalkan, pulihkan stok produk secara atomik
  Future<void> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    try {
      final Map<String, dynamic> updateData = {
        'status_pesanan': newStatus.value,
        'updated_at': FieldValue.serverTimestamp(),
      };

      if (newStatus == OrderStatus.selesai) {
        updateData['completed_at'] = FieldValue.serverTimestamp();
      } else if (newStatus == OrderStatus.dibatalkan) {
        updateData['cancelled_at'] = FieldValue.serverTimestamp();
      }

      if (newStatus == OrderStatus.dibatalkan) {
        // Ambil data status sebelumnya dan item pesanan
        final orderDoc = await _ordersRef.doc(orderId).get();
        final prevStatus = orderDoc.data()?['status_pesanan'] as String?;

        if (prevStatus != OrderStatus.dibatalkan.value) {
          final itemsSnapshot = await _ordersRef
              .doc(orderId)
              .collection(FirebaseConfig.orderItemsSubcollection)
              .get();

          final batch = _firestore.batch();
          batch.update(_ordersRef.doc(orderId), updateData);

          // Pulihkan stok produk
          for (final itemDoc in itemsSnapshot.docs) {
            final data = itemDoc.data();
            final productId = data['product_id'] as String?;
            final jumlah = data['jumlah'] as int? ?? 0;
            if (productId != null && jumlah > 0) {
              final prodRef = _firestore
                  .collection(FirebaseConfig.productsCollection)
                  .doc(productId);
              batch.update(prodRef, {
                'stok': FieldValue.increment(jumlah),
                'updated_at': FieldValue.serverTimestamp(),
              });
            }
          }
          await batch.commit();
          return;
        }
      }

      await _ordersRef.doc(orderId).update(updateData);
    } catch (e) {
      rethrow;
    }
  }

  /// Perbarui status pembayaran
  Future<void> updatePaymentStatus({
    required String orderId,
    required PaymentStatus newStatus,
  }) async {
    try {
      final Map<String, dynamic> updateData = {
        'status_pembayaran': newStatus.value,
        'updated_at': FieldValue.serverTimestamp(),
      };

      if (newStatus == PaymentStatus.dpDibayar) {
        updateData['dp_paid_at'] = FieldValue.serverTimestamp();
      } else if (newStatus == PaymentStatus.lunas) {
        updateData['paid_at'] = FieldValue.serverTimestamp();
      } else if (newStatus == PaymentStatus.kadaluarsa) {
        updateData['expired_at'] = FieldValue.serverTimestamp();
      }

      await _ordersRef.doc(orderId).update(updateData);
    } catch (e) {
      rethrow;
    }
  }

  /// Batalkan pesanan oleh Pelanggan
  Future<void> cancelOrderByCustomer(String orderId) async {
    final order = await getOrderWithItems(orderId);
    if (order == null) {
      throw Exception('Pesanan tidak ditemukan');
    }

    if (order.statusPembayaran != PaymentStatus.belumBayar ||
        order.statusPesanan != OrderStatus.menungguPembayaran) {
      throw Exception('Pesanan yang sudah diproses atau dibayar tidak dapat dibatalkan');
    }

    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();

    batch.update(_ordersRef.doc(orderId), {
      'status_pesanan': OrderStatus.dibatalkan.value,
      'status_pembayaran': PaymentStatus.gagal.value,
      'cancelled_at': now,
      'updated_at': now,
    });

    if (order.items != null) {
      for (final item in order.items!) {
        final productRef = _firestore
            .collection(FirebaseConfig.productsCollection)
            .doc(item.productId);
        batch.update(productRef, {
          'stok': FieldValue.increment(item.jumlah),
          'updated_at': now,
        });
      }
    }

    await batch.commit();
  }
}
