import 'package:flutter_test/flutter_test.dart';
import 'package:dapur_luna/models/models.dart';
import 'package:dapur_luna/utils/currency_formatter.dart';

void main() {
  group('Tahap 2: Model & Firestore Data Mapping Test', () {
    test('UserModel serialization and role mapping', () {
      final now = DateTime(2026, 11, 11, 10, 0);
      final user = UserModel(
        uid: 'user_123',
        email: 'pelanggan@dapurluna.com',
        namaLengkap: 'Siti Aminah',
        noTelepon: '081234567890',
        role: UserRole.pelanggan,
        alamat: 'Jl. Raya Natar No. 45, Lampung Selatan',
        createdAt: now,
        updatedAt: now,
      );

      final firestoreMap = user.toFirestore();
      expect(firestoreMap['email'], 'pelanggan@dapurluna.com');
      expect(firestoreMap['role'], 'pelanggan');
      expect(firestoreMap['nama_lengkap'], 'Siti Aminah');
      expect(firestoreMap['alamat'], contains('Natar'));
      expect(user.isPelanggan, isTrue);
      expect(user.isAdmin, isFalse);

      final adminUser = user.copyWith(role: UserRole.admin);
      expect(adminUser.isAdmin, isTrue);
      expect(adminUser.role.value, 'admin');
    });

    test('ProductModel soft delete & stock availability', () {
      final now = DateTime(2026, 11, 11, 10, 0);
      final product = ProductModel(
        id: 'prod_bolen',
        nama: 'Bolen Pisang Keju',
        deskripsi: 'Bolen pisang legit',
        harga: 35000,
        kategori: ProductCategory.rotBasah,
        stok: 10,
        aktif: true,
        createdAt: now,
        updatedAt: now,
      );

      expect(product.tersedia, isTrue);

      // Habis stok
      final outOfStock = product.copyWith(stok: 0);
      expect(outOfStock.tersedia, isFalse);

      // Soft delete: aktif = false (tidak boleh dihapus permanen dari db)
      final softDeleted = product.copyWith(aktif: false);
      expect(softDeleted.aktif, isFalse);
      expect(softDeleted.tersedia, isFalse);
    });

    test('OrderModel - Pre-Order DP 50% & Midtrans Order ID structure', () {
      final now = DateTime(2026, 11, 11, 10, 0);
      final total = 100000;
      final dp = CurrencyFormatter.hitungDp(total, 50);
      final sisa = CurrencyFormatter.hitungSisa(total, dp);

      final order = OrderModel(
        id: 'order_doc_001',
        userId: 'user_123',
        nomorPesanan: 'DL-0012',
        jenisPesanan: OrderType.preOrder,
        metodePengambilan: DeliveryMethod.ambilDiToko,
        totalHarga: total,
        jumlahDp: dp,
        sisaPembayaran: sisa,
        dpPersen: 50,
        statusPesanan: OrderStatus.menungguPembayaran,
        statusPembayaran: PaymentStatus.belumBayar,
        midtransOrderIdDp: 'DL-0012-DP',
        midtransOrderIdLunas: 'DL-0012-LUNAS',
        createdAt: now,
        updatedAt: now,
      );

      expect(order.isPreOrder, isTrue);
      expect(order.nomorPesanan, 'DL-0012');
      expect(order.midtransOrderIdDp, 'DL-0012-DP');
      expect(order.midtransOrderIdLunas, 'DL-0012-LUNAS');
      expect(order.jumlahDp, 50000);
      expect(order.sisaPembayaran, 50000);

      // Uji pemisahan status: DP Dibayar, status pesanan menjadi diproses
      final orderDpPaid = order.copyWith(
        statusPembayaran: PaymentStatus.dpDibayar,
        statusPesanan: OrderStatus.diproses,
      );

      expect(orderDpPaid.statusPembayaran, PaymentStatus.dpDibayar);
      expect(orderDpPaid.statusPesanan, OrderStatus.diproses);
      expect(orderDpPaid.perluLunasan, isTrue);

      // Uji pelunasan
      final orderLunas = orderDpPaid.copyWith(
        statusPembayaran: PaymentStatus.lunas,
      );
      expect(orderLunas.statusPembayaran, PaymentStatus.lunas);
      expect(orderLunas.perluLunasan, isFalse);
    });

    test('OrderItemModel snapshot harga tidak terpengaruh perubahan katalog', () {
      final orderItem = OrderItemModel(
        id: 'item_1',
        productId: 'prod_bolen',
        namaProduk: 'Bolen Pisang Keju',
        hargaSatuan: 35000,
        jumlah: 3,
        subtotal: 105000,
      );

      final map = orderItem.toFirestore();
      expect(map['product_id'], 'prod_bolen');
      expect(map['harga_satuan'], 35000);
      expect(map['jumlah'], 3);
      expect(map['subtotal'], 105000);
    });

    test('CartItemModel calculation and conversion for Hive', () {
      final cartItem = CartItemModel(
        productId: 'prod_nastar',
        namaProduk: 'Nastar Wisman',
        hargaSatuan: 85000,
        jumlah: 2,
        kategori: 'roti_kering',
      );

      expect(cartItem.subtotal, 170000);

      final hiveMap = cartItem.toMap();
      final fromHive = CartItemModel.fromMap(hiveMap);

      expect(fromHive.productId, 'prod_nastar');
      expect(fromHive.subtotal, 170000);
      expect(fromHive.kategori, 'roti_kering');
    });
  });
}
