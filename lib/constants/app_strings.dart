/// Konstanta teks UI Dapur Luna
/// Gaya bahasa: ramah, hangat, singkat, pakai "kamu"
class AppStrings {
  AppStrings._();

  // ─── Nama Aplikasi ───
  static const String appName = 'Dapur Luna';
  static const String appTagline = 'Roti & Kue Pilihan Terbaik';

  // ─── Auth ───
  static const String login = 'Masuk';
  static const String register = 'Daftar';
  static const String logout = 'Keluar';
  static const String email = 'Email';
  static const String password = 'Kata Sandi';
  static const String confirmPassword = 'Konfirmasi Kata Sandi';
  static const String fullName = 'Nama Lengkap';
  static const String phone = 'Nomor Telepon';
  static const String loginTitle = 'Selamat Datang Kembali!';
  static const String loginSubtitle = 'Masuk untuk melanjutkan pesananmu';
  static const String registerTitle = 'Buat Akun Baru';
  static const String registerSubtitle = 'Daftar untuk mulai memesan';
  static const String noAccount = 'Belum punya akun?';
  static const String hasAccount = 'Sudah punya akun?';
  static const String loginRequired = 'Kamu perlu masuk terlebih dahulu untuk melanjutkan';
  static const String forgotPassword = 'Lupa kata sandi?';

  // ─── Navigation ───
  static const String home = 'Beranda';
  static const String catalog = 'Katalog';
  static const String cart = 'Keranjang';
  static const String orders = 'Pesanan';
  static const String profile = 'Profil';

  // ─── Katalog ───
  static const String allProducts = 'Semua Produk';
  static const String rotBasah = 'Roti Basah';
  static const String rotiKering = 'Roti Kering';
  static const String searchProduct = 'Cari produk...';
  static const String productNotFound = 'Produk tidak ditemukan';
  static const String outOfStock = 'Stok Habis';
  static const String addToCart = 'Tambah ke Keranjang';
  static const String productDetail = 'Detail Produk';

  // ─── Keranjang ───
  static const String cartEmpty = 'Keranjangmu masih kosong';
  static const String cartEmptySubtitle = 'Yuk, jelajahi katalog dan pilih produk favoritmu!';
  static const String cartTotal = 'Total';
  static const String checkout = 'Checkout';
  static const String removeFromCart = 'Hapus dari Keranjang';
  static const String clearCart = 'Kosongkan Keranjang';

  // ─── Checkout & Order ───
  static const String orderSummary = 'Ringkasan Pesanan';
  static const String orderType = 'Jenis Pesanan';
  static const String orderDirect = 'Langsung';
  static const String orderPreOrder = 'Pre-Order';
  static const String deliveryMethod = 'Metode Pengambilan';
  static const String pickup = 'Ambil di Toko';
  static const String delivery = 'Diantar';
  static const String deliveryAddress = 'Alamat Pengiriman';
  static const String notes = 'Catatan';
  static const String placeOrder = 'Buat Pesanan';
  static const String payNow = 'Bayar Sekarang';
  static const String payDp = 'Bayar DP';
  static const String payRemaining = 'Lunasi Sisa';
  static const String dpAmount = 'Jumlah DP';
  static const String remainingAmount = 'Sisa Pembayaran';
  static const String totalPayment = 'Total Pembayaran';

  // ─── Status Pesanan ───
  static const String statusMenungguPembayaran = 'Menunggu Pembayaran';
  static const String statusDpDibayar = 'DP Dibayar';
  static const String statusDiproses = 'Diproses';
  static const String statusSiapDiambil = 'Siap Diambil';
  static const String statusDikirim = 'Dikirim';
  static const String statusSelesai = 'Selesai';
  static const String statusDibatalkan = 'Dibatalkan';

  // ─── Status Pembayaran ───
  static const String payBelumBayar = 'Belum Bayar';
  static const String payDpBayar = 'DP Dibayar';
  static const String payLunas = 'Lunas';
  static const String payGagal = 'Gagal';
  static const String payKadaluarsa = 'Kadaluarsa';

  // ─── Admin ───
  static const String adminPanel = 'Panel Admin';
  static const String manageProducts = 'Kelola Produk';
  static const String manageOrders = 'Kelola Pesanan';
  static const String addProduct = 'Tambah Produk';
  static const String editProduct = 'Ubah Produk';
  static const String deleteProduct = 'Nonaktifkan Produk';
  static const String productName = 'Nama Produk';
  static const String productPrice = 'Harga';
  static const String productDescription = 'Deskripsi';
  static const String productCategory = 'Kategori';
  static const String productStock = 'Stok';
  static const String productImage = 'Foto Produk';
  static const String updateStatus = 'Perbarui Status';

  // ─── Umum ───
  static const String save = 'Simpan';
  static const String cancel = 'Batal';
  static const String delete = 'Hapus';
  static const String edit = 'Ubah';
  static const String confirm = 'Konfirmasi';
  static const String yes = 'Ya';
  static const String no = 'Tidak';
  static const String ok = 'OK';
  static const String retry = 'Coba Lagi';
  static const String loading = 'Memuat...';
  static const String error = 'Terjadi kesalahan';
  static const String noInternet = 'Tidak ada koneksi internet';
  static const String success = 'Berhasil';

  // ─── Pesan ───
  static const String addedToCart = 'Produk ditambahkan ke keranjang';
  static const String removedFromCart = 'Produk dihapus dari keranjang';
  static const String orderCreated = 'Pesanan berhasil dibuat!';
  static const String paymentSuccess = 'Pembayaran berhasil!';
  static const String orderCancelled = 'Pesanan dibatalkan';
  static const String productSaved = 'Produk berhasil disimpan';
  static const String statusUpdated = 'Status berhasil diperbarui';
  static const String confirmCancel = 'Yakin ingin membatalkan pesanan ini?';
  static const String confirmLogout = 'Yakin ingin keluar?';
  static const String confirmDelete = 'Yakin ingin menonaktifkan produk ini?';

  // ─── Validasi ───
  static const String required = 'Wajib diisi';
  static const String invalidEmail = 'Email tidak valid';
  static const String passwordTooShort = 'Kata sandi minimal 6 karakter';
  static const String passwordMismatch = 'Kata sandi tidak cocok';
  static const String invalidPhone = 'Nomor telepon tidak valid';
}

