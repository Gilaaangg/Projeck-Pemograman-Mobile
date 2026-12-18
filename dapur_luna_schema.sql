-- ============================================================
-- SKEMA DATABASE: DAPUR LUNA
-- UMKM Penjualan & Pemesanan Roti/Kue Natar
-- Engine: InnoDB (Mendukung Foreign Key untuk Relasi ERD phpMyAdmin)
-- ============================================================

CREATE DATABASE IF NOT EXISTS `dapur_luna` 
CHARACTER SET utf8mb4 
COLLATE utf8mb4_unicode_ci;

USE `dapur_luna`;

-- ------------------------------------------------------------
-- 1. TABEL: users
-- Menyimpan data pelanggan dan administrator
-- ------------------------------------------------------------
DROP TABLE IF EXISTS `order_items`;
DROP TABLE IF EXISTS `orders`;
DROP TABLE IF EXISTS `products`;
DROP TABLE IF EXISTS `counters`;
DROP TABLE IF EXISTS `users`;

CREATE TABLE `users` (
  `uid` VARCHAR(128) NOT NULL COMMENT 'UID unik dari Firebase Authentication',
  `email` VARCHAR(191) NOT NULL COMMENT 'Alamat email pengguna',
  `nama_lengkap` VARCHAR(255) NOT NULL COMMENT 'Nama lengkap pengguna',
  `no_telepon` VARCHAR(30) NOT NULL COMMENT 'Nomor telepon / WhatsApp aktif',
  `role` ENUM('pelanggan', 'admin') NOT NULL DEFAULT 'pelanggan' COMMENT 'Peran akses pengguna',
  `alamat` TEXT NULL COMMENT 'Alamat pengiriman tempat tinggal utama',
  `foto_url` TEXT NULL COMMENT 'Tautan foto profil pengguna',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu registrasi akun',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu update profil terakhir',
  PRIMARY KEY (`uid`),
  UNIQUE KEY `idx_users_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Tabel profil pengguna (Pelanggan & Admin)';

-- ------------------------------------------------------------
-- 2. TABEL: products
-- Menyimpan data katalog etalase roti dan kue
-- ------------------------------------------------------------
CREATE TABLE `products` (
  `id` VARCHAR(128) NOT NULL COMMENT 'ID unik dokumen produk',
  `nama` VARCHAR(255) NOT NULL COMMENT 'Nama roti/kue (misal: Bolen Pisang)',
  `deskripsi` TEXT NOT NULL COMMENT 'Deskripsi rasa, bahan, dan isi kemasan',
  `harga` INT NOT NULL COMMENT 'Harga satuan dalam Rupiah',
  `kategori` ENUM('roti_basah', 'roti_kering') NOT NULL COMMENT 'Kategori produk',
  `gambar_url` TEXT NULL COMMENT 'Tautan URL foto di Firebase Storage / CDN',
  `stok` INT NOT NULL DEFAULT 0 COMMENT 'Jumlah stok fisik yang siap dijual',
  `aktif` TINYINT(1) NOT NULL DEFAULT 1 COMMENT 'Soft delete: 1 = Aktif, 0 = Nonaktif / Disembunyikan',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu penambahan produk',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu pembaruan data/stok',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Katalog produk roti dan kue';

-- ------------------------------------------------------------
-- 3. TABEL: orders
-- Menyimpan transaksi utama pesanan langsung & pre-order
-- ------------------------------------------------------------
CREATE TABLE `orders` (
  `id` VARCHAR(128) NOT NULL COMMENT 'ID unik transaksi pesanan',
  `user_id` VARCHAR(128) NOT NULL COMMENT 'Relasi ke pemesan pada tabel users',
  `nomor_pesanan` VARCHAR(50) NOT NULL COMMENT 'Nomor nota unik (format: DL-0001, DL-0002, dst)',
  `jenis_pesanan` ENUM('langsung', 'pre_order') NOT NULL COMMENT 'Jenis: Langsung atau Pre-Order',
  `metode_pengambilan` ENUM('ambil_di_toko', 'diantar') NOT NULL COMMENT 'Metode: Ambil di Toko atau Diantar ke Alamat',
  `alamat_pengiriman` TEXT NULL COMMENT 'Alamat tujuan kirim (wajib jika metode diantar)',
  `catatan` TEXT NULL COMMENT 'Catatan khusus dari pelanggan',
  `total_harga` INT NOT NULL COMMENT 'Total nilai transaksi belanja',
  `jumlah_dp` INT NULL COMMENT 'Nominal DP 50% (khusus Pre-Order)',
  `sisa_pembayaran` INT NULL COMMENT 'Sisa tagihan yang harus dilunasi',
  `dp_persen` INT NOT NULL DEFAULT 50 COMMENT 'Persentase DP (default 50%)',
  `status_pesanan` ENUM(
    'menunggu_pembayaran',
    'diproses',
    'siap_diambil',
    'dikirim',
    'selesai',
    'dibatalkan'
  ) NOT NULL DEFAULT 'menunggu_pembayaran' COMMENT 'Status alur produksi/pengiriman toko',
  `status_pembayaran` ENUM(
    'belum_bayar',
    'dp_dibayar',
    'lunas',
    'gagal',
    'kadaluarsa'
  ) NOT NULL DEFAULT 'belum_bayar' COMMENT 'Status alur verifikasi transaksi keuangan',
  `midtrans_order_id_dp` VARCHAR(100) NULL COMMENT 'ID pesanan Midtrans tahap DP (DL-XXXX-DP)',
  `midtrans_order_id_lunas` VARCHAR(100) NULL COMMENT 'ID pesanan Midtrans tahap Pelunasan (DL-XXXX-LUNAS)',
  `snap_url_dp` TEXT NULL COMMENT 'URL gateway Snap Midtrans untuk DP',
  `snap_url_lunas` TEXT NULL COMMENT 'URL gateway Snap Midtrans untuk Pelunasan',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu checkout pesanan',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu update status',
  `paid_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Waktu pembayaran lunas dikonfirmasi',
  `dp_paid_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Waktu pembayaran DP dikonfirmasi',
  `completed_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Waktu pesanan selesai diserahkan',
  `cancelled_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Waktu pesanan dibatalkan',
  `expired_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Batas waktu pembayaran otomatis kedaluwarsa',
  PRIMARY KEY (`id`),
  UNIQUE KEY `idx_orders_nomor` (`nomor_pesanan`),
  KEY `idx_orders_user_id` (`user_id`),
  CONSTRAINT `fk_orders_user` 
    FOREIGN KEY (`user_id`) 
    REFERENCES `users` (`uid`) 
    ON UPDATE CASCADE 
    ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Header transaksi pesanan pelanggan';

-- ------------------------------------------------------------
-- 4. TABEL: order_items
-- Rincian produk yang dibeli per pesanan (Subcollection)
-- ------------------------------------------------------------
CREATE TABLE `order_items` (
  `id` VARCHAR(128) NOT NULL COMMENT 'ID unik item rincian pesanan',
  `order_id` VARCHAR(128) NOT NULL COMMENT 'Relasi ke tabel orders',
  `product_id` VARCHAR(128) NOT NULL COMMENT 'Relasi ke tabel products',
  `nama_produk` VARCHAR(255) NOT NULL COMMENT 'Snapshot nama produk saat transaksi terjadi',
  `harga_satuan` INT NOT NULL COMMENT 'Snapshot harga produk saat transaksi terjadi',
  `jumlah` INT NOT NULL COMMENT 'Kuantitas produk yang dipesan',
  `subtotal` INT NOT NULL COMMENT 'Hasil perkalian harga_satuan * jumlah',
  `gambar_url` TEXT NULL COMMENT 'Snapshot gambar produk saat transaksi',
  PRIMARY KEY (`id`),
  KEY `idx_items_order_id` (`order_id`),
  KEY `idx_items_product_id` (`product_id`),
  CONSTRAINT `fk_items_order` 
    FOREIGN KEY (`order_id`) 
    REFERENCES `orders` (`id`) 
    ON UPDATE CASCADE 
    ON DELETE CASCADE,
  CONSTRAINT `fk_items_product` 
    FOREIGN KEY (`product_id`) 
    REFERENCES `products` (`id`) 
    ON UPDATE CASCADE 
    ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Rincian item produk dalam setiap pesanan';

-- ------------------------------------------------------------
-- 5. TABEL: counters
-- Generator nomor urut pesanan otomatis atomik (DL-XXXX)
-- ------------------------------------------------------------
CREATE TABLE `counters` (
  `id` VARCHAR(50) NOT NULL COMMENT 'Nama counter (contoh: orders)',
  `last_number` INT NOT NULL DEFAULT 0 COMMENT 'Nomor urutan terakhir yang dihasilkan',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu inisialisasi counter',
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu increment terakhir',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Counter atomik penomoran transaksi';

-- ============================================================
-- DATA CONTOH (SEED DATA)
-- Agar tabel tidak kosong dan relasi ERD langsung tampil rapi
-- ============================================================

-- Data Pengguna Contoh (1 Admin, 1 Pelanggan)
INSERT INTO `users` (`uid`, `email`, `nama_lengkap`, `no_telepon`, `role`, `alamat`) VALUES
('usr_admin_001', 'admin@dapurluna.com', 'Admin Dapur Luna', '081234567890', 'admin', 'Jl. Lintas Sumatera No. 45, Natar, Lampung Selatan'),
('usr_cust_001', 'budi.santoso@gmail.com', 'Budi Santoso', '085712345678', 'pelanggan', 'Jl. Mawar No. 12, RT 02/01, Merak Batin, Natar');

-- Data Produk Contoh
INSERT INTO `products` (`id`, `nama`, `deskripsi`, `harga`, `kategori`, `gambar_url`, `stok`, `aktif`) VALUES
('prod_001', 'Bolen Pisang Keju Spesial', 'Pastry renyah isi pisang raja manis dan keju gurih. Isi 10 pcs.', 35000, 'roti_basah', 'https://images.unsplash.com/photo-1608198093002-ad4e005484ec?w=600', 25, 1),
('prod_002', 'Lapis Legit Original Wisman', 'Lapis legit harum spekuk dengan mentega wisman asli berkualitas.', 130000, 'roti_basah', 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=600', 10, 1),
('prod_003', 'Nastar Nanas Klasik (500g)', 'Kue kering mentega dengan selai nanas segar asam manis asli.', 85000, 'roti_kering', 'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?w=600', 30, 1),
('prod_004', 'Kastengel Keju Edam (500g)', 'Kue kering keju edam gurih renyah dengan taburan keju cheddar.', 90000, 'roti_kering', 'https://images.unsplash.com/photo-1499636136210-6f4ee915583e?w=600', 20, 1);

-- Data Counter Pesanan
INSERT INTO `counters` (`id`, `last_number`) VALUES
('orders', 1);

-- Data Pesanan Contoh (DL-0001)
INSERT INTO `orders` (
  `id`, `user_id`, `nomor_pesanan`, `jenis_pesanan`, `metode_pengambilan`,
  `alamat_pengiriman`, `catatan`, `total_harga`, `jumlah_dp`, `sisa_pembayaran`,
  `dp_persen`, `status_pesanan`, `status_pembayaran`
) VALUES (
  'ord_20261113_001', 'usr_cust_001', 'DL-0001', 'pre_order', 'diantar',
  'Jl. Mawar No. 12, RT 02/01, Merak Batin, Natar', 'Tolong jangan terlalu manis',
  165000, 82500, 82500, 50, 'diproses', 'dp_dibayar'
);

-- Data Rincian Item Pesanan DL-0001
INSERT INTO `order_items` (`id`, `order_id`, `product_id`, `nama_produk`, `harga_satuan`, `jumlah`, `subtotal`) VALUES
('item_001', 'ord_20261113_001', 'prod_001', 'Bolen Pisang Keju Spesial', 35000, 1, 35000),
('item_002', 'ord_20261113_001', 'prod_002', 'Lapis Legit Original Wisman', 130000, 1, 130000);

