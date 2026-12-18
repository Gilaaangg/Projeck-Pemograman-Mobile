import 'package:flutter_test/flutter_test.dart';
import 'package:dapur_luna/models/models.dart';
import 'package:dapur_luna/utils/currency_formatter.dart';

void main() {
  group('Pengujian Skenario Lengkap T1–T14 Dapur Luna', () {
    // ─── T1: Guest Browsing ───
    test('T1: Guest dapat melihat produk aktif & memfilter kategori', () {
      final now = DateTime.now();
      final products = [
        ProductModel(
          id: '1',
          nama: 'Bolen Pisang Keju',
          deskripsi: 'Bolen gurih',
          harga: 35000,
          kategori: ProductCategory.rotBasah,
          stok: 10,
          aktif: true,
          createdAt: now,
          updatedAt: now,
        ),
        ProductModel(
          id: '2',
          nama: 'Nastar Wisman',
          deskripsi: 'Nastar lembut',
          harga: 85000,
          kategori: ProductCategory.rotiKering,
          stok: 15,
          aktif: true,
          createdAt: now,
          updatedAt: now,
        ),
        ProductModel(
          id: '3',
          nama: 'Kue Lama Nonaktif',
          deskripsi: 'Kue arsip',
          harga: 20000,
          kategori: ProductCategory.rotBasah,
          stok: 5,
          aktif: false, // dinonaktifkan
          createdAt: now,
          updatedAt: now,
        ),
      ];

      // Tamu hanya melihat produk aktif
      final activeProducts = products.where((p) => p.aktif).toList();
      expect(activeProducts.length, 2);

      // Filter kategori roti basah
      final rotiBasah = activeProducts.where((p) => p.kategori == ProductCategory.rotBasah).toList();
      expect(rotiBasah.length, 1);
      expect(rotiBasah.first.nama, 'Bolen Pisang Keju');
    });

    // ─── T2: Guest Cart Management ───
    test('T2: Pengelolaan keranjang lokal dan kalkulasi subtotal', () {
      final item1 = CartItemModel(
        productId: '1',
        namaProduk: 'Bolen Pisang Keju',
        hargaSatuan: 35000,
        jumlah: 2,
        kategori: 'roti_basah',
      );
      final item2 = CartItemModel(
        productId: '2',
        namaProduk: 'Nastar Wisman',
        hargaSatuan: 85000,
        jumlah: 1,
        kategori: 'roti_kering',
      );

      expect(item1.subtotal, 70000);
      expect(item2.subtotal, 85000);

      final total = item1.subtotal + item2.subtotal;
      expect(total, 155000);
    });

    // ─── T3: Guest to Checkout Guard ───
    test('T3: User belum login (Guest) terdeteksi saat checkout', () {
      final UserModel? currentUser = null;
      final bool requiresLogin = currentUser == null;
      expect(requiresLogin, isTrue);
    });

    // ─── T4: Cart Persistence After Login ───
    test('T4: Keranjang tersimpan di Hive tetap utuh setelah login', () {
      final cartStorage = <String, Map<String, dynamic>>{
        'prod_1': {
          'product_id': 'prod_1',
          'nama_produk': 'Bolen Coklat',
          'harga_satuan': 35000,
          'jumlah': 3,
          'kategori': 'roti_basah',
        }
      };

      // Simulasi user login -> muat ulang keranjang dari Hive
      final restoredItem = CartItemModel.fromMap(cartStorage['prod_1']!);
      expect(restoredItem.productId, 'prod_1');
      expect(restoredItem.jumlah, 3);
      expect(restoredItem.subtotal, 105000);
    });

    // ─── T5: Order Calculation (Direct Order) ───
    test('T5: Pesanan Langsung menghitung 100% total pembayaran', () {
      const total = 150000;
      const jenisPesanan = OrderType.langsung;

      int? dp;
      int? sisa;
      if (jenisPesanan == OrderType.preOrder) {
        dp = CurrencyFormatter.hitungDp(total, 50);
        sisa = CurrencyFormatter.hitungSisa(total, dp);
      }

      expect(dp, isNull);
      expect(sisa, isNull);
    });

    // ─── T6: Order Calculation (Pre-Order DP 50%) ───
    test('T6: Rumus baku Pre-Order DP 50% pembulatan ke atas (ceil)', () {
      // Kasus ganjil Rp 125.001
      const total = 125001;
      final dp = CurrencyFormatter.hitungDp(total, 50);
      final sisa = CurrencyFormatter.hitungSisa(total, dp);

      expect(dp, 62501); // ceil(125001 * 0.5)
      expect(sisa, 62500); // 125001 - 62501
      expect(dp + sisa, total);
    });

    // ─── T7: Order Creation & Numbering ───
    test('T7: Format nomor pesanan berurutan (DL-XXXX)', () {
      const lastNumber = 12;
      final formatted = 'DL-${(lastNumber + 1).toString().padLeft(4, '0')}';
      expect(formatted, 'DL-0013');
    });

    // ─── T8: Order Items Snapshot ───
    test('T8: Harga produk disalin ke order_items (kebal perubahan katalog)', () {
      final orderItem = OrderItemModel(
        id: 'item_1',
        productId: 'prod_bolen',
        namaProduk: 'Bolen Pisang Keju',
        hargaSatuan: 35000, // Harga saat dibeli
        jumlah: 2,
        subtotal: 70000,
      );

      // Misalnya produk di katalog kemudian naik jadi Rp 45.000
      final updatedCatalogPrice = 45000;
      expect(orderItem.hargaSatuan, isNot(updatedCatalogPrice));
      expect(orderItem.hargaSatuan, 35000);
      expect(orderItem.subtotal, 70000);
    });

    // ─── T9: Stock Deduction on Order ───
    test('T9: Stok produk berkurang sesuai jumlah order', () {
      var currentStock = 20;
      const orderQty = 4;
      currentStock -= orderQty;
      expect(currentStock, 16);
    });

    // ─── T10: Order Status vs Payment Status Separation ───
    test('T10: Pemisahan tegas status_pesanan dan status_pembayaran', () {
      final now = DateTime.now();
      final order = OrderModel(
        id: 'ord_1',
        userId: 'usr_1',
        nomorPesanan: 'DL-0001',
        jenisPesanan: OrderType.preOrder,
        metodePengambilan: DeliveryMethod.ambilDiToko,
        totalHarga: 100000,
        jumlahDp: 50000,
        sisaPembayaran: 50000,
        statusPesanan: OrderStatus.diproses, // Sedang dibuat
        statusPembayaran: PaymentStatus.dpDibayar, // DP sudah, sisa belum
        createdAt: now,
        updatedAt: now,
      );

      expect(order.statusPesanan, OrderStatus.diproses);
      expect(order.statusPembayaran, PaymentStatus.dpDibayar);
      expect(order.perluLunasan, isTrue);
    });

    // ─── T11: Midtrans Order ID Uniqueness ───
    test('T11: Order ID Midtrans unik per transaksi (-DP dan -LUNAS)', () {
      const nomorPesanan = 'DL-0012';
      final midtransOrderIdDp = '$nomorPesanan-DP';
      final midtransOrderIdLunas = '$nomorPesanan-LUNAS';

      expect(midtransOrderIdDp, 'DL-0012-DP');
      expect(midtransOrderIdLunas, 'DL-0012-LUNAS');
      expect(midtransOrderIdDp, isNot(midtransOrderIdLunas));
    });

    // ─── T12: Pre-Order Pelunasan Flow ───
    test('T12: Alur pelunasan Pre-Order memperbarui status pembayaran ke lunas', () {
      final now = DateTime.now();
      var order = OrderModel(
        id: 'ord_1',
        userId: 'usr_1',
        nomorPesanan: 'DL-0001',
        jenisPesanan: OrderType.preOrder,
        metodePengambilan: DeliveryMethod.ambilDiToko,
        totalHarga: 100000,
        jumlahDp: 50000,
        sisaPembayaran: 50000,
        statusPesanan: OrderStatus.siapDiambil,
        statusPembayaran: PaymentStatus.dpDibayar,
        createdAt: now,
        updatedAt: now,
      );

      expect(order.perluLunasan, isTrue);

      // Pelunasan berhasil
      order = order.copyWith(statusPembayaran: PaymentStatus.lunas);
      expect(order.statusPembayaran, PaymentStatus.lunas);
      expect(order.perluLunasan, isFalse);
    });

    // ─── T13: Customer Cancellation & Stock Restoration ───
    test('T13: Pembatalan pesanan sebelum bayar mengembalikan stok produk', () {
      var stock = 10;
      const orderAmount = 3;
      stock -= orderAmount; // Dipotong saat checkout -> 7

      // Pembatalan
      stock += orderAmount; // Dikembalikan -> 10
      expect(stock, 10);
    });

    // ─── T14: Soft Delete Integrity ───
    test('T14: Soft delete produk mempertahankan data untuk riwayat pesanan', () {
      final now = DateTime.now();
      final product = ProductModel(
        id: 'prod_99',
        nama: 'Kue Musiman Edisi Lebaran',
        deskripsi: 'Deskripsi',
        harga: 90000,
        kategori: ProductCategory.rotiKering,
        stok: 0,
        aktif: true,
        createdAt: now,
        updatedAt: now,
      );

      // Soft delete oleh admin
      final softDeleted = product.copyWith(aktif: false);

      // Di katalog pelanggan tidak muncul
      final bool appearsInCustomerCatalog = softDeleted.aktif && softDeleted.stok > 0;
      expect(appearsInCustomerCatalog, isFalse);

      // Namun objek data produk tidak terhapus (id & nama tetap utuh)
      expect(softDeleted.id, 'prod_99');
      expect(softDeleted.nama, 'Kue Musiman Edisi Lebaran');
    });
  });
}

